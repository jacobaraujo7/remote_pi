import 'dart:async';

enum ManagedAgentLaunchResult { started, changed, memoryPressure }

// WorkspaceGraphContext still uses Result<String, String>. These codes
// cross that boundary; its widgets supply the localized copy.
abstract final class ManagedAgentLaunchError {
  static const alreadyQueued = 'orc.cliLaunchAlreadyQueued';
  static const changed = 'orc.cliLaunchChanged';
  static const memoryPressure = 'orc.cliLaunchMemoryPressure';
}

/// Paces app-managed launches so the next admission sees the previous process
/// settle. Commands are injected only while their original shell is available.
final class ManagedAgentLaunchQueue {
  ManagedAgentLaunchQueue({
    required this.underPressure,
    this.interval = const Duration(seconds: 1),
    this.maxWait = const Duration(seconds: 20),
  });

  final bool Function() underPressure;
  final Duration interval;
  final Duration maxWait;
  final _pending = <String, Future<ManagedAgentLaunchResult>>{};
  Future<void> _tail = Future.value();

  Future<ManagedAgentLaunchResult> enqueue({
    required String id,
    required bool Function() isCurrent,
    required void Function() launch,
  }) {
    return _pending.putIfAbsent(id, () {
      final elapsed = Stopwatch()..start();
      final result = _tail
          .then((_) async {
            while (isCurrent()) {
              if (!underPressure()) {
                launch();
                return ManagedAgentLaunchResult.started;
              }
              if (elapsed.elapsed >= maxWait) {
                return ManagedAgentLaunchResult.memoryPressure;
              }
              await Future<void>.delayed(interval);
            }
            return ManagedAgentLaunchResult.changed;
          })
          .whenComplete(() {
            _pending.remove(id);
          });
      _tail = result.then((outcome) async {
        if (outcome == ManagedAgentLaunchResult.started) {
          await Future<void>.delayed(interval);
        }
      }, onError: (Object _, StackTrace _) {});
      return result;
    });
  }
}
