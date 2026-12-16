import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:cockpit/app/cockpit/domain/contracts/process_tree_provider.dart';
import 'package:cockpit/app/cockpit/data/process/windows_native_process_snapshot.dart';
import 'package:cockpit/app/core/data/diagnostics/diagnostics_log.dart';
import 'package:cockpit/app/cockpit/domain/entities/process_snapshot.dart';
import 'package:cockpit/app/core/domain/entities/harness.dart';
import 'package:path/path.dart' as path;

typedef ProcessRunner =
    Future<ProcessResult> Function(String executable, List<String> arguments);
typedef ProcessSnapshotter = List<ProcessSnapshot> Function();
typedef NativeProcessDetailsQuery =
    Future<List<ProcessSnapshot>> Function(List<ProcessSnapshot> candidates);

class WindowsProcessTreeProvider implements ProcessTreeProvider {
  final ProcessRunner _runner;
  final NativeProcessDetailsQuery? _nativeDetailsQuery;
  final ProcessSnapshotter? snapshotter;
  final DateTime Function() _clock;
  final _details =
      <
        int,
        ({
          ProcessSnapshot process,
          ProcessSnapshot? snapshot,
          DateTime expiresAt,
        })
      >{};
  DateTime? _lastDetailQueryAt;

  // Restoring several agent tabs launches their children in a short burst.
  // Batch newly seen PIDs instead of starting one costly CIM query per tab.
  static const _detailQueryCooldown = Duration(seconds: 3);

  static final Set<String> _candidateNames = {
    for (final spec in HarnessCatalog.specs.values)
      ...spec.allEntryPoints.map((name) => name.toLowerCase()),
    'node',
    'bun',
    'deno',
    'python',
    'python3',
    'npx',
    'uvx',
  };

  WindowsProcessTreeProvider({
    ProcessRunner? runner,
    this.snapshotter,
    NativeProcessDetailsQuery? nativeDetailsQuery,
    DateTime Function()? clock,
  }) : _runner = runner ?? Process.run,
       _nativeDetailsQuery =
           nativeDetailsQuery ?? (runner == null ? _readNativeDetails : null),
       _clock = clock ?? DateTime.now;

  static Future<List<ProcessSnapshot>> _readNativeDetails(
    List<ProcessSnapshot> candidates,
  ) => Isolate.run(() => windowsNativeProcessDetails(candidates));

  @override
  Future<List<ProcessSnapshot>> getProcessSnapshots({
    required List<int> rootPids,
  }) async {
    if (rootPids.isEmpty) return const [];

    try {
      // Toolhelp is quick but synchronous. Enumerate off the UI isolate so a
      // busy Windows process table cannot consume a Flutter frame.
      final rooted = snapshotter != null
          ? _rootedSnapshots(snapshotter!(), rootPids)
          : await Isolate.run(() => _readRootedProcesses(rootPids));
      if (rooted.isEmpty) return const [];

      final candidates = {
        for (final process in rooted.where(_isCandidate)) process.pid: process,
      };
      _details.removeWhere((pid, cached) {
        final current = candidates[pid];
        if (current == null || !_sameImageAndParent(current, cached.process)) {
          return true;
        }
        // A failed lookup can be throttled. Successful details require a
        // verified identity before being carried over to a later poll.
        return current.creationTimeTicks != cached.process.creationTimeTicks ||
            (current.creationTimeTicks == null && cached.snapshot != null);
      });

      final now = _clock();
      final unknown = candidates.values.where((candidate) {
        final cached = _details[candidate.pid];
        return cached == null || !cached.expiresAt.isAfter(now);
      }).toList();
      if (unknown.isNotEmpty &&
          (_lastDetailQueryAt == null ||
              now.difference(_lastDetailQueryAt!) >= _detailQueryCooldown)) {
        await _loadDetails(unknown);
        _lastDetailQueryAt = _clock();
      }

      return [
        for (final snapshot in rooted)
          if (_details[snapshot.pid]?.snapshot case final detail?)
            ProcessSnapshot(
              pid: snapshot.pid,
              ppid: snapshot.ppid,
              executable: detail.executable,
              argv: detail.argv,
            )
          else if (candidates.containsKey(snapshot.pid))
            ProcessSnapshot(
              pid: snapshot.pid,
              ppid: snapshot.ppid,
              executable: '',
              argv: const [],
            )
          else
            snapshot,
      ];
    } on Object catch (e) {
      DiagnosticsLog.instance.warn(
        'process-tree',
        'native scan failed',
        error: e,
      );
      return const [];
    }
  }

  static bool _isCandidate(ProcessSnapshot process) {
    final name = process.executable.toLowerCase().replaceFirst(
      RegExp(r'\.(exe|cmd|bat)$'),
      '',
    );
    return _candidateNames.contains(name);
  }

  static bool _sameImageAndParent(ProcessSnapshot a, ProcessSnapshot b) =>
      a.ppid == b.ppid &&
      path.windows.basename(a.executable).toLowerCase() ==
          path.windows.basename(b.executable).toLowerCase();

  static List<ProcessSnapshot> _readRootedProcesses(List<int> rootPids) {
    final rooted = _rootedSnapshots(windowsNativeProcessSnapshot(), rootPids);
    final created = windowsNativeProcessCreationTimes([
      for (final process in rooted.where(_isCandidate)) process.pid,
    ]);
    return [
      for (final process in rooted)
        if (created[process.pid] case final ticks?)
          ProcessSnapshot(
            pid: process.pid,
            ppid: process.ppid,
            executable: process.executable,
            argv: process.argv,
            creationTimeTicks: ticks,
          )
        else
          process,
    ];
  }

  Future<void> _loadDetails(List<ProcessSnapshot> candidates) async {
    final found = <int, ProcessSnapshot>{};
    final query = _nativeDetailsQuery;
    if (query != null) {
      try {
        for (final detail in await query(candidates)) {
          found[detail.pid] = detail;
        }
      } on Object catch (error) {
        DiagnosticsLog.instance.warn(
          'process-tree',
          'native detail lookup failed',
          error: error,
        );
      }
    }
    final unresolved = candidates
        .where((candidate) => !found.containsKey(candidate.pid))
        .toList();
    if (unresolved.isNotEmpty) {
      final cim = await _loadCimDetails(unresolved);
      if (snapshotter == null && cim.isNotEmpty) {
        // CIM does not return the identity sampled from the native process.
        // Recheck it before attaching its command line to that sample.
        final pids = cim.keys.toList();
        final created = await Isolate.run(
          () => windowsNativeProcessCreationTimes(pids),
        );
        for (final candidate in unresolved) {
          if (candidate.creationTimeTicks != null &&
              candidate.creationTimeTicks != created[candidate.pid]) {
            cim.remove(candidate.pid);
          }
        }
      }
      found.addAll(cim);
    }
    final now = _clock();
    for (final candidate in candidates) {
      final result = found[candidate.pid];
      final detail =
          result != null &&
              _sameImageAndParent(candidate, result) &&
              (result.creationTimeTicks == null ||
                  result.creationTimeTicks == candidate.creationTimeTicks)
          ? result
          : null;
      _details[candidate.pid] = (
        process: candidate,
        snapshot: detail,
        expiresAt: now.add(
          detail == null
              ? const Duration(seconds: 30)
              : const Duration(minutes: 5),
        ),
      );
    }
  }

  Future<Map<int, ProcessSnapshot>> _loadCimDetails(
    List<ProcessSnapshot> candidates,
  ) async {
    final filter = candidates
        .map((candidate) => 'ProcessId=${candidate.pid}')
        .join(' OR ');
    try {
      final result = await _runner('powershell.exe', [
        '-NoProfile',
        '-Command',
        'Get-CimInstance Win32_Process -Filter "$filter" | '
            'Select-Object ProcessId, ParentProcessId, ExecutablePath, CommandLine | '
            'ConvertTo-Json -Compress',
      ]);
      if (result.exitCode == 0) {
        return {
          for (final detail in parsePowerShellJson(result.stdout.toString()))
            detail.pid: detail,
        };
      }
    } on Object catch (e) {
      DiagnosticsLog.instance.warn(
        'process-tree',
        'detail scan failed',
        error: e,
      );
    }
    return const {};
  }

  static List<ProcessSnapshot> _rootedSnapshots(
    List<ProcessSnapshot> snapshots,
    List<int> rootPids,
  ) {
    final byPid = {for (final snapshot in snapshots) snapshot.pid: snapshot};
    final children = <int, List<int>>{};
    for (final snapshot in snapshots) {
      children.putIfAbsent(snapshot.ppid, () => []).add(snapshot.pid);
    }
    final found = <ProcessSnapshot>[];
    final seen = <int>{};
    final pending = [...rootPids];
    while (pending.isNotEmpty) {
      final current = pending.removeLast();
      if (!seen.add(current)) continue;
      final snapshot = byPid[current];
      if (snapshot == null) continue;
      found.add(snapshot);
      pending.addAll(children[current] ?? const []);
    }
    return found;
  }

  static List<ProcessSnapshot> parsePowerShellJson(String jsonStr) {
    final snapshots = <ProcessSnapshot>[];
    if (jsonStr.trim().isEmpty) return snapshots;

    try {
      final decoded = jsonDecode(jsonStr);
      final list = decoded is List ? decoded : [decoded];

      for (final item in list) {
        if (item is! Map) continue;
        final pid = item['ProcessId'] as int?;
        final ppid = item['ParentProcessId'] as int?;
        if (pid == null || ppid == null) continue;

        final exec = (item['ExecutablePath'] as String?) ?? '';
        final cmdLine = item['CommandLine'] as String?;

        List<String> argv = [];
        if (cmdLine != null && cmdLine.isNotEmpty) {
          argv = cmdLine.split(RegExp(r'\s+'));
        } else if (exec.isNotEmpty) {
          argv = [exec];
        }

        snapshots.add(
          ProcessSnapshot(
            pid: pid,
            ppid: ppid,
            executable: exec.isNotEmpty
                ? exec
                : (argv.isNotEmpty ? argv.first : ''),
            argv: argv,
            isForeground: true,
          ),
        );
      }
    } on Object catch (e) {
      DiagnosticsLog.instance.warn('process-tree', 'scan failed', error: e);
    }

    return snapshots;
  }
}
