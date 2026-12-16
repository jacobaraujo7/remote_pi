import 'dart:async';
import 'dart:collection';

import 'package:cockpit/app/cockpit/domain/contracts/process_tree_provider.dart';
import 'package:cockpit/app/cockpit/domain/entities/process_snapshot.dart';
import 'package:cockpit/app/core/domain/entities/harness.dart';
import 'package:cockpit/app/cockpit/domain/services/terminal_harness_monitor.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cockpit/app/cockpit/ui/session/terminal_session.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';
import '../support/attachment_terminal_gateway.dart';

class FakeProcessTreeProvider implements ProcessTreeProvider {
  List<ProcessSnapshot> snapshotsToReturn;
  int callCount = 0;
  bool shouldThrow = false;

  FakeProcessTreeProvider({this.snapshotsToReturn = const []});

  @override
  Future<List<ProcessSnapshot>> getProcessSnapshots({
    required List<int> rootPids,
  }) async {
    callCount++;
    if (shouldThrow) {
      throw Exception('Process inspection failed');
    }
    return snapshotsToReturn;
  }
}

void main() {
  group('TerminalHarnessMonitor', () {
    test(
      'hidden output leaves the safety scan in place when a different tab is visible',
      () {
        fakeAsync((time) {
          final provider = FakeProcessTreeProvider();
          final monitor = TerminalHarnessMonitor(
            provider: provider,
            windowIsActive: () => true,
            pollInterval: const Duration(seconds: 8),
            activityPollInterval: Duration.zero,
            urgentPollInterval: Duration.zero,
            pendingPollDelay: Duration.zero,
          );
          HarnessKind? backgroundHarness;
          monitor.registerSession(
            sessionId: 'visible',
            rootPid: () => 100,
            onHarnessChanged: (_) {},
          );
          monitor.registerSession(
            sessionId: 'hidden',
            rootPid: () => 200,
            onHarnessChanged: (value) => backgroundHarness = value,
          );
          time.flushMicrotasks();
          monitor.setSessionVisible('visible', true);
          final initialScans = provider.callCount;

          provider.snapshotsToReturn = const [
            ProcessSnapshot(
              pid: 200,
              ppid: 1,
              executable: 'cmd.exe',
              argv: ['cmd.exe'],
            ),
            ProcessSnapshot(
              pid: 201,
              ppid: 200,
              executable: 'claude.exe',
              argv: ['claude'],
            ),
          ];
          for (var i = 0; i < 7; i++) {
            monitor.requestPoll(sessionId: 'hidden');
            time.elapse(const Duration(seconds: 1));
          }
          expect(provider.callCount, initialScans);
          expect(backgroundHarness, isNull);
          time.elapse(const Duration(seconds: 1));
          expect(provider.callCount, initialScans + 1);
          expect(backgroundHarness, HarnessKind.claudeCode);

          monitor.requestPoll(sessionId: 'visible');
          time.flushMicrotasks();
          expect(provider.callCount, initialScans + 2);

          monitor.requestPoll(sessionId: 'hidden', urgent: true);
          time.flushMicrotasks();
          expect(provider.callCount, initialScans + 3);
          monitor.dispose();
        });
      },
    );

    test(
      'a submitted bridge command triggers discovery in a hidden tab',
      () async {
        final provider = FakeProcessTreeProvider();
        final monitor = TerminalHarnessMonitor(
          provider: provider,
          windowIsActive: () => true,
          pollInterval: const Duration(days: 1),
          idlePollInterval: const Duration(days: 1),
          urgentPollInterval: Duration.zero,
          pendingPollDelay: Duration.zero,
        );
        final gateway = AttachmentTerminalGateway();
        final terminal = TerminalSession(
          id: 'hidden',
          projectId: 'test',
          workingDirectory: '.',
          gateway: gateway,
          monitor: monitor,
          profile: const TerminalProfile(
            id: 'test',
            label: 'Test',
            executable: 'cmd',
          ),
        );
        addTearDown(monitor.dispose);
        addTearDown(terminal.dispose);
        await pumpEventQueue();
        final before = provider.callCount;

        terminal.insertText('claude');
        await pumpEventQueue();
        expect(provider.callCount, before);

        terminal.insertText('\r');
        await pumpEventQueue();
        expect(provider.callCount, greaterThan(before));
        expect(gateway.text, 'claude\r');
      },
    );

    test('background output keeps the inactive scan cadence', () async {
      final provider = FakeProcessTreeProvider();
      var foreground = false;
      final monitor = TerminalHarnessMonitor(
        provider: provider,
        inactivePollInterval: const Duration(milliseconds: 250),
        idlePollInterval: const Duration(days: 1),
        activityPollInterval: const Duration(milliseconds: 20),
        pendingPollDelay: const Duration(milliseconds: 2),
        windowIsActive: () => foreground,
      );
      addTearDown(monitor.dispose);
      monitor.registerSession(
        sessionId: 'shell',
        rootPid: () => 100,
        onHarnessChanged: (_) {},
      );
      await pumpEventQueue();
      expect(provider.callCount, 1);

      for (var i = 0; i < 4; i++) {
        monitor.requestPoll(sessionId: 'shell');
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
      expect(provider.callCount, 1);

      await Future<void>.delayed(const Duration(milliseconds: 160));
      expect(provider.callCount, 2);

      foreground = true;
      monitor.setSessionVisible('shell', true);
      monitor.requestPoll(sessionId: 'shell');
      await Future<void>.delayed(const Duration(milliseconds: 45));
      expect(provider.callCount, 3);
    });

    test(
      'starts monitor on first registration and executes immediate poll',
      () async {
        final fakeProvider = FakeProcessTreeProvider(
          snapshotsToReturn: [
            const ProcessSnapshot(
              pid: 100,
              ppid: 1,
              executable: 'bash',
              argv: ['bash'],
            ),
            const ProcessSnapshot(
              pid: 101,
              ppid: 100,
              executable: '/bin/pi',
              argv: ['pi'],
            ),
          ],
        );

        final monitor = TerminalHarnessMonitor(
          provider: fakeProvider,
          pollInterval: const Duration(milliseconds: 500),
        );

        HarnessKind? notifiedHarness;

        monitor.registerSession(
          sessionId: 'session-1',
          rootPid: () => 100,
          onHarnessChanged: (harness) {
            notifiedHarness = harness;
          },
        );

        expect(monitor.isRunning, isTrue);
        expect(monitor.registeredCount, equals(1));

        // Wait microtask for immediate poll completion
        await pumpEventQueue();

        expect(fakeProvider.callCount, equals(1));
        expect(notifiedHarness, equals(HarnessKind.pi));

        monitor.dispose();
      },
    );

    test('shares single snapshot query across multiple sessions', () async {
      final fakeProvider = FakeProcessTreeProvider(
        snapshotsToReturn: [
          const ProcessSnapshot(
            pid: 100,
            ppid: 1,
            executable: 'bash',
            argv: ['bash'],
          ),
          const ProcessSnapshot(
            pid: 101,
            ppid: 100,
            executable: '/bin/claude',
            argv: ['claude'],
          ),
          const ProcessSnapshot(
            pid: 200,
            ppid: 1,
            executable: 'bash',
            argv: ['bash'],
          ),
          const ProcessSnapshot(
            pid: 201,
            ppid: 200,
            executable: '/bin/codex',
            argv: ['codex'],
          ),
        ],
      );

      final monitor = TerminalHarnessMonitor(
        provider: fakeProvider,
        pollInterval: const Duration(milliseconds: 500),
      );

      HarnessKind? harness1;
      HarnessKind? harness2;

      monitor.registerSession(
        sessionId: 'session-1',
        rootPid: () => 100,
        onHarnessChanged: (h) => harness1 = h,
      );

      monitor.registerSession(
        sessionId: 'session-2',
        rootPid: () => 200,
        onHarnessChanged: (h) => harness2 = h,
      );

      await pumpEventQueue();
      await monitor.poll();

      expect(harness1, equals(HarnessKind.claudeCode));
      expect(harness2, equals(HarnessKind.codex));

      monitor.dispose();
    });

    test(
      'indexes unrelated processes once and preserves the harness tie order',
      () async {
        final provider = FakeProcessTreeProvider();
        final monitor = TerminalHarnessMonitor(
          provider: provider,
          urgentPollInterval: const Duration(hours: 1),
        );
        addTearDown(monitor.dispose);
        final results = <String, HarnessKind?>{};
        monitor.registerSession(
          sessionId: 'one',
          rootPid: () => 10,
          onHarnessChanged: (harness) => results['one'] = harness,
        );
        monitor.registerSession(
          sessionId: 'two',
          rootPid: () => 20,
          onHarnessChanged: (harness) => results['two'] = harness,
        );
        monitor.setSessionVisible('one', true);
        await pumpEventQueue();

        final frame = _CountingSnapshots([
          const ProcessSnapshot(
            pid: 10,
            ppid: 1,
            executable: 'bash',
            argv: ['bash'],
          ),
          const ProcessSnapshot(
            pid: 12,
            ppid: 11,
            executable: 'claude',
            argv: ['claude'],
          ),
          const ProcessSnapshot(
            pid: 20,
            ppid: 1,
            executable: 'bash',
            argv: ['bash'],
          ),
          const ProcessSnapshot(
            pid: 11,
            ppid: 10,
            executable: 'bash',
            argv: ['bash'],
          ),
          const ProcessSnapshot(
            pid: 13,
            ppid: 11,
            executable: 'codex',
            argv: ['codex'],
          ),
          const ProcessSnapshot(
            pid: 21,
            ppid: 20,
            executable: 'pi',
            argv: ['pi'],
          ),
          for (var i = 0; i < 75; i++)
            ProcessSnapshot(
              pid: 1000 + i,
              ppid: 1,
              executable: 'other',
              argv: const [],
            ),
        ]);
        provider.snapshotsToReturn = frame;

        await monitor.poll();

        expect(results, {'one': HarnessKind.claudeCode, 'two': HarnessKind.pi});
        expect(frame.unrelatedReads, 75);
      },
    );

    test('stops polling when all sessions are unregistered', () async {
      final fakeProvider = FakeProcessTreeProvider();
      final monitor = TerminalHarnessMonitor(
        provider: fakeProvider,
        pollInterval: const Duration(milliseconds: 100),
      );

      monitor.registerSession(
        sessionId: 'session-1',
        rootPid: () => 100,
        onHarnessChanged: (_) {},
      );

      expect(monitor.isRunning, isTrue);

      monitor.unregisterSession('session-1');

      expect(monitor.isRunning, isFalse);
      expect(monitor.registeredCount, equals(0));

      monitor.dispose();
    });

    test('handles inspection error gracefully without throwing', () async {
      final fakeProvider = FakeProcessTreeProvider()..shouldThrow = true;
      final monitor = TerminalHarnessMonitor(
        provider: fakeProvider,
        pollInterval: const Duration(milliseconds: 100),
      );

      HarnessKind? harness;

      monitor.registerSession(
        sessionId: 'session-1',
        rootPid: () => 100,
        onHarnessChanged: (h) => harness = h,
      );

      await pumpEventQueue();

      expect(harness, isNull);

      monitor.dispose();
    });

    test('requestPoll coalesces without an immediate pending scan', () async {
      final gate = Completer<void>();
      final fakeProvider = _GatedProcessTreeProvider(gate);
      final monitor = TerminalHarnessMonitor(
        provider: fakeProvider,
        pollInterval: const Duration(days: 1),
      );

      monitor.registerSession(
        sessionId: 'session-1',
        rootPid: () => 100,
        onHarnessChanged: (_) {},
      );

      await pumpEventQueue();
      expect(fakeProvider.callCount, equals(1));

      monitor.requestPoll();
      monitor.requestPoll();
      expect(fakeProvider.callCount, equals(1));

      gate.complete();
      await pumpEventQueue();
      expect(fakeProvider.callCount, 1);

      await Future<void>.delayed(const Duration(milliseconds: 1050));
      expect(fakeProvider.callCount, 2);

      monitor.dispose();
    });

    test(
      'activity from many terminals does not start scans continuously',
      () async {
        final fakeProvider = FakeProcessTreeProvider();
        final monitor = TerminalHarnessMonitor(
          provider: fakeProvider,
          pollInterval: const Duration(days: 1),
          activityPollCooldown: const Duration(milliseconds: 500),
        );
        for (var i = 0; i < 8; i++) {
          monitor.registerSession(
            sessionId: 'session-$i',
            rootPid: () => 100 + i,
            onHarnessChanged: (_) {},
          );
        }
        for (var i = 0; i < 8; i++) {
          monitor.setSessionVisible('session-$i', true);
        }
        // Let urgent registration requests coalesce before measuring output.
        await Future<void>.delayed(const Duration(milliseconds: 300));
        final beforeActivity = fakeProvider.callCount;
        for (var i = 0; i < 80; i++) {
          monitor.requestPoll(sessionId: 'session-${i % 8}');
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(fakeProvider.callCount, beforeActivity);
        await Future<void>.delayed(const Duration(milliseconds: 510));
        expect(fakeProvider.callCount, beforeActivity + 1);
        monitor.dispose();
      },
    );

    test(
      'output requests from all sessions share a one-second scan budget',
      () async {
        final fakeProvider = FakeProcessTreeProvider();
        final monitor = TerminalHarnessMonitor(
          provider: fakeProvider,
          pollInterval: const Duration(days: 1),
          idlePollInterval: const Duration(days: 1),
        );
        monitor.registerSession(
          sessionId: 'session-1',
          rootPid: () => 100,
          onHarnessChanged: (_) {},
        );
        monitor.registerSession(
          sessionId: 'session-2',
          rootPid: () => 200,
          onHarnessChanged: (_) {},
        );
        monitor.setSessionVisible('session-1', true);
        monitor.setSessionVisible('session-2', true);
        await Future<void>.delayed(const Duration(milliseconds: 200));
        await pumpEventQueue();
        final initialCount = fakeProvider.callCount;

        for (var i = 0; i < 10; i++) {
          monitor.requestPoll(sessionId: 'session-1');
          monitor.requestPoll(sessionId: 'session-2');
        }
        await Future<void>.delayed(const Duration(milliseconds: 150));
        expect(fakeProvider.callCount, initialCount);
        await Future<void>.delayed(const Duration(milliseconds: 950));
        expect(fakeProvider.callCount, initialCount + 1);

        monitor.dispose();
      },
    );

    test(
      'urgent submitted command scans promptly and coalesces retries',
      () async {
        final fakeProvider = FakeProcessTreeProvider();
        final monitor = TerminalHarnessMonitor(
          provider: fakeProvider,
          pollInterval: const Duration(days: 1),
        );
        monitor.registerSession(
          sessionId: 'session-1',
          rootPid: () => 100,
          onHarnessChanged: (_) {},
        );
        await pumpEventQueue();
        expect(fakeProvider.callCount, 1);

        monitor.requestPoll(sessionId: 'session-1', urgent: true);
        monitor.requestPoll(sessionId: 'session-1', urgent: true);
        await pumpEventQueue();
        expect(fakeProvider.callCount, 1);
        await Future<void>.delayed(const Duration(milliseconds: 200));
        expect(fakeProvider.callCount, 2);

        monitor.dispose();
      },
    );

    test('hidden stable sessions use the idle safety interval', () async {
      final fakeProvider = FakeProcessTreeProvider();
      final monitor = TerminalHarnessMonitor(
        provider: fakeProvider,
        pollInterval: const Duration(milliseconds: 20),
        idlePollInterval: const Duration(milliseconds: 80),
      );

      monitor.registerSession(
        sessionId: 'session-1',
        rootPid: () => 100,
        onHarnessChanged: (_) {},
      );
      await pumpEventQueue();
      final afterRegistration = fakeProvider.callCount;

      await Future<void>.delayed(const Duration(milliseconds: 110));
      expect(fakeProvider.callCount, greaterThan(afterRegistration));
      expect(
        fakeProvider.callCount,
        lessThan(5),
        reason: 'hidden sessions must not retain the old high-rate poll',
      );
      monitor.dispose();
    });

    test('visibility changes do not trigger a process scan', () async {
      final fakeProvider = FakeProcessTreeProvider();
      final monitor = TerminalHarnessMonitor(
        provider: fakeProvider,
        pollInterval: const Duration(days: 1),
        idlePollInterval: const Duration(days: 1),
      );
      monitor.registerSession(
        sessionId: 'session-1',
        rootPid: () => 100,
        onHarnessChanged: (_) {},
      );
      await pumpEventQueue();
      final beforeVisible = fakeProvider.callCount;

      monitor.setSessionVisible('session-1', true);
      await pumpEventQueue();
      expect(fakeProvider.callCount, beforeVisible);
      monitor.setSessionVisible('session-1', false);
      await pumpEventQueue();
      expect(fakeProvider.callCount, beforeVisible);
      monitor.dispose();
    });
  });
}

class _GatedProcessTreeProvider implements ProcessTreeProvider {
  _GatedProcessTreeProvider(this.gate);

  final Completer<void> gate;
  int callCount = 0;

  @override
  Future<List<ProcessSnapshot>> getProcessSnapshots({
    required List<int> rootPids,
  }) async {
    callCount++;
    await gate.future;
    return const [
      ProcessSnapshot(pid: 100, ppid: 1, executable: 'bash', argv: ['bash']),
    ];
  }
}

class _CountingSnapshots extends ListBase<ProcessSnapshot> {
  _CountingSnapshots(this._data);

  final List<ProcessSnapshot> _data;
  int unrelatedReads = 0;

  @override
  int get length => _data.length;

  @override
  set length(int length) => throw UnsupportedError('read-only snapshot');

  @override
  ProcessSnapshot operator [](int index) {
    final process = _data[index];
    if (process.pid >= 1000) unrelatedReads++;
    return process;
  }

  @override
  void operator []=(int index, ProcessSnapshot value) =>
      throw UnsupportedError('read-only snapshot');
}
