import 'package:cockpit/app/cockpit/data/process/windows_memory_pressure.dart';
import 'package:cockpit/app/cockpit/domain/services/managed_agent_launch_queue.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Windows pressure considers RAM and machine-wide commit independently',
    () {
      const gib = 1024 * 1024 * 1024;
      bool pressure(int available, int committed) => memoryUnderPressure(
        physicalBytes: 32 * gib,
        availableBytes: available * gib,
        committed: committed,
        commitLimit: 100,
      );
      expect(pressure(1, 80), isTrue);
      expect(pressure(4, 91), isTrue);
      expect(pressure(4, 85), isFalse);
      expect(windowsMemoryUnderPressure(), isA<bool>());
    },
  );

  test('recovers from pressure and paces admissions across documents', () {
    fakeAsync((async) {
      var lowMemory = true;
      final launched = <String>[];
      final queue = ManagedAgentLaunchQueue(underPressure: () => lowMemory);
      for (final terminal in ['a', 'b']) {
        queue.enqueue(
          id: terminal,
          isCurrent: () => true,
          launch: () => launched.add(terminal),
        );
      }
      async.elapse(const Duration(seconds: 2));
      expect(launched, isEmpty);

      lowMemory = false;
      async.elapse(const Duration(seconds: 1));
      expect(launched, ['a']);
      async.elapse(const Duration(seconds: 1));
      expect(launched, ['a', 'b']);
    });
  });

  test('a changed or closed terminal never receives a queued command', () {
    fakeAsync((async) {
      var current = true;
      var launched = false;
      ManagedAgentLaunchResult? result;
      final queue = ManagedAgentLaunchQueue(underPressure: () => true);
      queue
          .enqueue(
            id: 'a',
            isCurrent: () => current,
            launch: () => launched = true,
          )
          .then((value) => result = value);
      async.flushMicrotasks();
      current = false;
      async.elapse(const Duration(seconds: 1));
      expect(launched, isFalse);
      expect(result, ManagedAgentLaunchResult.changed);
    });
  });

  test('times out explicitly when pressure persists', () async {
    final queue = ManagedAgentLaunchQueue(
      underPressure: () => true,
      maxWait: Duration.zero,
    );
    final result = await queue.enqueue(
      id: 'a',
      isCurrent: () => true,
      launch: () => fail('launched under pressure'),
    );
    expect(result, ManagedAgentLaunchResult.memoryPressure);
  });
}
