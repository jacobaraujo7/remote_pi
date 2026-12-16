import 'package:cockpit/app/cockpit/domain/entities/terminal_owner.dart';
import 'package:cockpit/app/cockpit/domain/services/managed_agent_launch_queue.dart';
import 'package:cockpit/app/cockpit/ui/session/terminal_session.dart';
import 'package:cockpit/app/core/domain/entities/app_settings.dart';
import 'package:cockpit/app/core/domain/entities/harness.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';
import 'package:cockpit/app/core/domain/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/attachment_terminal_gateway.dart';

TerminalSession ownedShell(
  String name,
  AttachmentTerminalGateway gateway,
  ManagedAgentLaunchQueue queue,
) => TerminalSession(
  id: name,
  projectId: 'fixture',
  owner: TerminalOwner.orchestration(name),
  workingDirectory: '.',
  gateway: gateway,
  launchQueue: queue,
  profile: const TerminalProfile(id: 'test', label: 'Test', executable: 'cmd'),
);

void main() {
  test(
    'workspace resume waits for memory without writing over user input',
    () async {
      var pressure = true;
      final queue = ManagedAgentLaunchQueue(
        underPressure: () => pressure,
        interval: const Duration(milliseconds: 5),
        maxWait: const Duration(milliseconds: 15),
      );
      final resumedGateway = AttachmentTerminalGateway();
      final typedGateway = AttachmentTerminalGateway();
      TerminalSession restore(String id, AttachmentTerminalGateway gateway) =>
          TerminalSession(
            id: id,
            projectId: 'fixture',
            workingDirectory: '.',
            gateway: gateway,
            launchQueue: queue,
            startupCommand: 'claude --resume saved',
            profile: const TerminalProfile(
              id: 'test',
              label: 'Test',
              executable: 'cmd',
            ),
          );

      final deferred = restore('deferred', resumedGateway);
      final typed = restore('typed', typedGateway);
      addTearDown(deferred.dispose);
      addTearDown(typed.dispose);
      typed.sendKeys([65]);
      expect(deferred.managedLaunchPending, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 750));
      expect(resumedGateway.text, isEmpty);
      expect(deferred.managedLaunchPending, isTrue);
      expect(typedGateway.text, 'A');
      expect(typed.managedLaunchPending, isFalse);

      pressure = false;
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(deferred.managedLaunchPending, isFalse);
      expect(resumedGateway.text, 'claude --resume saved\r');
      expect(typedGateway.text, 'A');
    },
  );

  for (final engine in TerminalEngine.values) {
    test('$engine shell protocol replies do not cancel resume', () async {
      final gateway = AttachmentTerminalGateway();
      final terminal = TerminalSession(
        id: 'restore',
        projectId: 'fixture',
        workingDirectory: '.',
        gateway: gateway,
        launchQueue: ManagedAgentLaunchQueue(underPressure: () => false),
        startupCommand: 'claude --resume saved',
        engine: engine,
        profile: const TerminalProfile(
          id: 'test',
          label: 'Test',
          executable: 'cmd',
        ),
      );
      addTearDown(terminal.dispose);
      terminal.terminal.write('\x1b[6n');
      expect(gateway.text, matches(r'\x1b\[\d+;\d+R'));
      await Future<void>.delayed(const Duration(milliseconds: 750));
      expect(gateway.text, endsWith('claude --resume saved\r'));
    });
  }

  test('inline and document launchers wait in the same queue', () async {
    var pressure = true;
    final queue = ManagedAgentLaunchQueue(
      underPressure: () => pressure,
      interval: const Duration(milliseconds: 10),
    );
    final a = AttachmentTerminalGateway();
    final b = AttachmentTerminalGateway();
    final document = ownedShell('document', a, queue);
    final inline = ownedShell('inline', b, queue);
    addTearDown(document.dispose);
    addTearDown(inline.dispose);

    final fromDocument = document.queueCliLaunch(
      launch: () => document.insertText('claude --model test\r'),
    );
    final fromInline = inline.startCli(
      HarnessCatalog.specs[HarnessKind.claudeCode]!,
    );
    await Future<void>.delayed(Duration.zero);
    expect(document.managedLaunchPending, isTrue);
    expect(inline.managedLaunchPending, isTrue);
    expect(a.text, isEmpty);
    expect(b.text, isEmpty);

    pressure = false;
    expect(await fromDocument, isA<Success<String, String>>());
    expect(a.text, 'claude --model test\r');
    expect(b.text, isEmpty);
    expect(await fromInline, isA<Success<String, String>>());
    expect(b.text, 'claude\r');
    expect(inline.managedLaunchPending, isFalse);
  });

  test('inline launch is cancelled when keyboard input changes', () async {
    final queue = ManagedAgentLaunchQueue(
      underPressure: () => true,
      interval: const Duration(milliseconds: 5),
    );
    final gateway = AttachmentTerminalGateway();
    final terminal = ownedShell('changed', gateway, queue);
    addTearDown(terminal.dispose);

    final result = terminal.startCli(
      HarnessCatalog.specs[HarnessKind.claudeCode]!,
    );
    terminal.sendKeys([65]);
    expect(
      await result,
      isA<Failure<String, String>>().having(
        (r) => r.error,
        'error',
        ManagedAgentLaunchError.changed,
      ),
    );
    expect(gateway.text, 'A');
    expect(terminal.managedLaunchPending, isFalse);
  });
}
