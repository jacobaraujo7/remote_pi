import 'dart:async';
import 'dart:convert';

import 'package:cockpit/app/cockpit/domain/contracts/terminal_gateway.dart';
import 'package:cockpit/app/cockpit/domain/contracts/terminal_status_server.dart';
import 'package:cockpit/app/core/utils/spawn_directory.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';
import 'package:cockpit/app/cockpit/ui/session/terminal_session.dart';
import 'package:flutter_test/flutter_test.dart';

/// [TerminalGateway] inerte — não sobe PTY nenhum; só satisfaz o construtor da
/// [TerminalSession] pra testar a máquina de status de turno isoladamente.
class _NoopGateway implements TerminalGateway {
  // `implements` não herda o corpo default do contrato: precisa declarar.
  @override
  SpawnDirectory? get spawnDirectory => null;

  @override
  int? get rootProcessId => null;

  @override
  int? get wslProcessId => null;

  final _out = StreamController<List<int>>();
  int acknowledgements = 0;
  void emit(List<int> data) => _out.add(data);

  @override
  Stream<List<int>> get output => _out.stream;
  @override
  void start({
    required String workingDirectory,
    required TerminalProfile profile,
    int rows = 25,
    int columns = 80,
    Map<String, String> extraEnv = const <String, String>{},
  }) {}
  @override
  void write(List<int> data) {}
  @override
  void resize(int rows, int columns) {}
  @override
  void acknowledgeOutput() => acknowledgements++;
  @override
  Future<void> kill() async {
    await _out.close();
  }
}

TerminalSession _session({
  _NoopGateway? gateway,
  Iterable<String> redactSecrets = const [],
}) => TerminalSession(
  id: 't1',
  projectId: 'p1',
  workingDirectory: '/tmp',
  gateway: gateway ?? _NoopGateway(),
  redactSecrets: redactSecrets,
  profile: const TerminalProfile(
    id: 'login-shell',
    label: 'sh (login)',
    executable: '/bin/sh',
    args: ['-l'],
  ),
);

void main() {
  test(
    'Codex role delivery requires a session start from the running CLI',
    () async {
      final session = _session()..claudeSessionId = 'saved-conversation';
      addTearDown(session.dispose);
      expect(session.hasLiveCodexSession, isFalse);
      session.applyClaudeStatus(
        status: TerminalStatus.idle,
        event: 'SessionStart',
        sessionId: 'saved-conversation',
        harness: AgentHarness.codex,
      );
      expect(session.hasLiveCodexSession, isTrue);
      session.applyClaudeStatus(
        status: TerminalStatus.idle,
        event: 'SessionEnd',
        sessionId: 'saved-conversation',
        harness: AgentHarness.codex,
      );
      expect(session.hasLiveCodexSession, isFalse);
    },
  );

  group('TerminalSession — output acknowledgements', () {
    for (final fixture in [
      (
        name: 'incomplete UTF-8',
        prefix: [0xe2],
        suffix: [0x82, 0xac],
        secrets: const <String>[],
        expected: '€',
      ),
      (
        name: 'withheld redaction prefix',
        prefix: utf8.encode('synthetic'),
        suffix: utf8.encode('_value'),
        secrets: const ['synthetic_value'],
        expected: '***',
      ),
    ]) {
      test('acknowledges a chunk with ${fixture.name}', () async {
        final gateway = _NoopGateway();
        final session = _session(
          gateway: gateway,
          redactSecrets: fixture.secrets,
        );
        try {
          gateway.emit(fixture.prefix);
          await Future<void>.delayed(Duration.zero);

          // The native gateway can deliver the second chunk only after this ack.
          expect(gateway.acknowledgements, 1);
          expect(session.terminal.plainText(), isEmpty);

          gateway.emit(fixture.suffix);
          for (
            var attempt = 0;
            attempt < 20 && session.terminal.plainText().isEmpty;
            attempt++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          expect(gateway.acknowledgements, 2);
          expect(session.terminal.plainText(), fixture.expected);
        } finally {
          await session.dispose();
        }
      });
    }
  });

  group('TerminalSession — status de turno (spinner)', () {
    test('working → idle: spinner liga e desliga', () async {
      final s = _session();
      expect(s.isWorking, isFalse);

      s.applyClaudeStatus(
        status: TerminalStatus.working,
        isTurnStart: true,
      ); // UserPromptSubmit
      expect(s.isWorking, isTrue);

      s.applyClaudeStatus(status: TerminalStatus.idle); // Stop
      expect(s.isWorking, isFalse);
      await s.dispose();
    });

    test(
      'FIX: working mid-turn reordenado que chega DEPOIS do idle é descartado',
      () async {
        final s = _session();
        s.applyClaudeStatus(status: TerminalStatus.working, isTurnStart: true);
        s.applyClaudeStatus(status: TerminalStatus.idle); // Stop → idle
        expect(s.isWorking, isFalse);

        // PostToolUse('working') do MESMO turno, entregue fora de ordem depois do
        // Stop (processos/sockets separados). Sem o guard, o spinner voltaria e
        // ficaria girando pra sempre.
        s.applyClaudeStatus(status: TerminalStatus.working, isTurnStart: false);
        expect(
          s.isWorking,
          isFalse,
          reason: 'working mid-turn órfão pós-idle deve ser ignorado',
        );
        await s.dispose();
      },
    );

    test(
      'follow-up enfileirado (UserPromptSubmit) logo após idle LIGA o spinner',
      () async {
        final s = _session();
        s.applyClaudeStatus(status: TerminalStatus.working, isTurnStart: true);
        s.applyClaudeStatus(status: TerminalStatus.idle);
        expect(s.isWorking, isFalse);

        // Turno novo (não é reordenação): isTurnStart pula o guard.
        s.applyClaudeStatus(status: TerminalStatus.working, isTurnStart: true);
        expect(s.isWorking, isTrue);
        await s.dispose();
      },
    );

    test('working mid-turn DENTRO de um turno ativo é aceito', () async {
      final s = _session();
      s.applyClaudeStatus(status: TerminalStatus.working, isTurnStart: true);
      // PreToolUse volta a idle? não — segue working. Simula waiting→working:
      s.applyClaudeStatus(status: TerminalStatus.waiting); // Notification
      expect(s.isWorking, isFalse);
      // Aprovou → PreToolUse('working') com turno ainda ativo → volta a working.
      s.applyClaudeStatus(status: TerminalStatus.working, isTurnStart: false);
      expect(s.isWorking, isTrue);
      await s.dispose();
    });
  });
}
