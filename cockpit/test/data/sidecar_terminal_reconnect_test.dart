import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cockpit/app/cockpit/data/terminal/sidecar/sidecar_terminal_connector.dart';
import 'package:cockpit/app/cockpit/data/terminal/sidecar/sidecar_terminal_gateway.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';
import 'package:cockpit_core/cockpit_core.dart';
import 'package:cockpit_remote/cockpit_remote.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'resumes the same PTY after several transient connection failures',
    () async {
      final original = _Service();
      final resumed = _Service();
      final connector = _Connector(original, resumed)..failuresRemaining = 3;
      final gateway = SidecarTerminalGateway(connector);
      final output = <int>[];
      var closed = false;
      final subscription = gateway.output.listen(
        output.addAll,
        onDone: () => closed = true,
      );
      addTearDown(() async {
        await gateway.kill();
        await subscription.cancel();
        await resumed.events.close();
      });

      gateway.start(
        workingDirectory: Directory.systemTemp.path,
        profile: const TerminalProfile(
          id: 'test',
          label: 'Test',
          executable: 'shell',
        ),
      );
      await original.attached.future.timeout(const Duration(seconds: 3));
      original.emit(0, [1, 2, 3]);
      await Future<void>.delayed(Duration.zero);
      await original.events.close();
      await Future<void>.delayed(Duration.zero);

      expect(closed, isFalse, reason: 'a lost connection is not process exit');
      await resumed.attached.future.timeout(const Duration(seconds: 5));
      expect(connector.reconnectAttempts, 4);
      expect(resumed.offsets, [3]);
      expect(resumed.openCount, 0);
      expect(gateway.rootProcessId, 42);
      resumed.emit(3, [4, 5]);
      await Future<void>.delayed(Duration.zero);
      expect(output, [1, 2, 3, 4, 5]);
      resumed.events.add(const PtyExitEvent(37));
      await Future<void>.delayed(Duration.zero);
      expect(closed, isTrue, reason: 'the server confirmed process exit');
    },
  );

  test('keeps a disconnected PTY retryable until close is confirmed', () async {
    final original = _Service();
    final resumed = _Service();
    final connector = _Connector(original, resumed)..unavailable = true;
    final gateway = SidecarTerminalGateway(connector);
    final disconnected = gateway.disconnectionChanges.first;
    final outputClosed = Completer<void>();
    final subscription = gateway.output.listen(
      (_) {},
      onDone: outputClosed.complete,
    );
    addTearDown(() async {
      await subscription.cancel();
      await resumed.events.close();
    });

    gateway.start(
      workingDirectory: Directory.systemTemp.path,
      profile: const TerminalProfile(
        id: 'test',
        label: 'Test',
        executable: 'shell',
      ),
    );
    await original.attached.future.timeout(const Duration(seconds: 3));
    await original.events.close();
    expect(await disconnected, isTrue);
    await expectLater(gateway.kill(), throwsA(isA<TerminalException>()));
    expect(outputClosed.isCompleted, isFalse);

    connector.unavailable = false;
    resumed.ignoreKill = true;
    await expectLater(gateway.kill(), throwsA(isA<TerminalException>()));
    expect(outputClosed.isCompleted, isFalse);

    resumed.ignoreKill = false;
    await gateway.kill();
    await outputClosed.future.timeout(const Duration(seconds: 3));
    expect(resumed.killCount, 2);
    expect(await resumed.sessions(), isEmpty);
  });
}

class _Connector extends SidecarTerminalConnector {
  _Connector(this.original, this.resumed);

  final _Service original;
  final _Service resumed;
  int failuresRemaining = 0;
  int reconnectAttempts = 0;
  bool unavailable = false;

  @override
  Future<RemoteTerminalService?> ensure() async => original;

  @override
  Future<RemoteTerminalService?> reconnect(
    RemoteTerminalService previous,
  ) async {
    reconnectAttempts++;
    if (unavailable) return null;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      return null;
    }
    return resumed;
  }
}

class _Service implements RemoteTerminalService {
  static const session = PtySessionInfo(
    id: 'session',
    pid: 42,
    executable: 'shell',
    rows: 25,
    columns: 80,
    scrollbackLength: 0,
  );

  final events = StreamController<PtyEvent>.broadcast();
  final attached = Completer<void>();
  final offsets = <int>[];
  int openCount = 0;
  int killCount = 0;
  bool ignoreKill = false;
  bool _alive = true;

  void emit(int offset, List<int> bytes) => events.add(
    PtyOutputEvent(
      PtyOutputChunk(offset: offset, bytes: Uint8List.fromList(bytes)),
    ),
  );

  @override
  Future<PtySessionInfo> open(PtySpawnSpec spec) async {
    openCount++;
    return session;
  }

  @override
  Future<List<PtySessionInfo>> sessions() async => _alive ? [session] : [];

  @override
  Stream<PtyEvent> attach(String sessionId, {int fromOffset = 0}) {
    expect(sessionId, session.id);
    offsets.add(fromOffset);
    attached.complete();
    return events.stream;
  }

  @override
  Future<void> kill(String sessionId) async {
    expect(sessionId, session.id);
    killCount++;
    if (!ignoreKill) _alive = false;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
