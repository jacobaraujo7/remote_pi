import 'dart:convert';
import 'dart:io';

import 'package:cockpit/app/cockpit/domain/services/process_tree_resolver.dart';
import 'package:cockpit/app/core/domain/entities/harness.dart';
import 'package:cockpit/app/cockpit/data/process/linux_process_tree_provider.dart';
import 'package:cockpit/app/cockpit/data/process/macos_process_tree_provider.dart';
import 'package:cockpit/app/cockpit/data/process/windows_process_tree_provider.dart';
import 'package:cockpit/app/cockpit/data/process/windows_native_process_snapshot.dart';
import 'package:cockpit/app/cockpit/data/process/wsl_process_tree_provider.dart';
import 'package:cockpit/app/cockpit/domain/entities/process_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProcessTreeProvider platform adapters', () {
    test('MacosProcessTreeProvider parses ps output correctly', () {
      const psOutput = '''
  PID  PPID STAT TPGID  PGID COMMAND
  100     1 S+    100   100 bash
  101   100 S+    101   101 /usr/local/bin/pi -c
  102   101 S     101   102 flutter test
''';

      final snapshots = MacosProcessTreeProvider.parsePsOutput(psOutput);

      expect(snapshots.length, equals(3));
      expect(snapshots[0].pid, equals(100));
      expect(snapshots[0].isForeground, isTrue);
      expect(snapshots[1].executable, equals('/usr/local/bin/pi'));
      expect(snapshots[1].argv, equals(['/usr/local/bin/pi', '-c']));
    });

    test(
      'WindowsProcessTreeProvider parses PowerShell JSON output correctly',
      () {
        const jsonStr = '''
[
  {
    "ProcessId": 1000,
    "ParentProcessId": 100,
    "ExecutablePath": "C:\\\\Program Files\\\\powershell.exe",
    "CommandLine": "powershell.exe -NoProfile"
  },
  {
    "ProcessId": 1001,
    "ParentProcessId": 1000,
    "ExecutablePath": "C:\\\\bin\\\\claude.exe",
    "CommandLine": "claude.exe -c"
  }
]
''';

        final snapshots = WindowsProcessTreeProvider.parsePowerShellJson(
          jsonStr,
        );

        expect(snapshots.length, equals(2));
        expect(snapshots[0].pid, equals(1000));
        expect(snapshots[1].pid, equals(1001));
        expect(snapshots[1].executable, equals('C:\\bin\\claude.exe'));
      },
    );

    test('Windows detail parser accepts empty, singleton and list responses', () {
      const detail =
          '{"ProcessId":101,"ParentProcessId":100,"ExecutablePath":"codex.exe","CommandLine":"codex.exe --help"}';
      for (final payload in ['', '  ', 'null', '[]']) {
        expect(
          WindowsProcessTreeProvider.parsePowerShellJson(payload),
          isEmpty,
        );
      }
      for (final payload in [detail, '[$detail]']) {
        final parsed = WindowsProcessTreeProvider.parsePowerShellJson(payload);
        expect(parsed, hasLength(1));
        expect(parsed.single.pid, 101);
        expect(parsed.single.ppid, 100);
        expect(parsed.single.argv, ['codex.exe', '--help']);
      }
      expect(
        WindowsProcessTreeProvider.parsePowerShellJson('not JSON'),
        isEmpty,
      );
    });

    for (final failure in [
      'empty',
      'invalid-json',
      'nonzero-exit',
      'exception',
    ]) {
      test(
        'Windows detail $failure retains rooted PIDs without inventing agent identity and retries after cache expiry',
        () async {
          var now = DateTime.utc(2026);
          var calls = 0;
          final provider = WindowsProcessTreeProvider(
            clock: () => now,
            snapshotter: () => const [
              ProcessSnapshot(
                pid: 100,
                ppid: 1,
                executable: 'pwsh.exe',
                argv: ['pwsh.exe'],
              ),
              ProcessSnapshot(
                pid: 101,
                ppid: 100,
                executable: 'codex.exe',
                argv: ['codex.exe'],
              ),
              ProcessSnapshot(
                pid: 102,
                ppid: 100,
                executable: 'git.exe',
                argv: ['git.exe'],
              ),
              ProcessSnapshot(
                pid: 999,
                ppid: 1,
                executable: 'codex.exe',
                argv: ['codex.exe'],
              ),
            ],
            runner: (executable, arguments) async {
              calls++;
              if (failure == 'exception') {
                throw const ProcessException('powershell.exe', []);
              }
              return ProcessResult(
                0,
                failure == 'nonzero-exit' ? 1 : 0,
                failure == 'invalid-json' ? 'invalid JSON' : '',
                '',
              );
            },
          );
          final snapshots = await provider.getProcessSnapshots(rootPids: [100]);
          expect(snapshots.map((s) => s.pid).toSet(), {100, 101, 102});
          expect(
            snapshots.firstWhere((s) => s.pid == 100).executable,
            'pwsh.exe',
          );
          expect(
            snapshots.firstWhere((s) => s.pid == 102).executable,
            'git.exe',
          );
          final candidate = snapshots.firstWhere((s) => s.pid == 101);
          expect(candidate.ppid, 100);
          expect(candidate.executable, isEmpty);
          expect(candidate.argv, isEmpty);
          now = now.add(const Duration(seconds: 29));
          await provider.getProcessSnapshots(rootPids: [100]);
          expect(calls, 1);
          now = now.add(const Duration(seconds: 1));
          await provider.getProcessSnapshots(rootPids: [100]);
          expect(calls, 2);
        },
      );
    }

    for (final available in ['all', 'partial', 'error']) {
      test(
        'Windows native details $available only fall back for unresolved PIDs',
        () async {
          const agent = ProcessSnapshot(
            pid: 101,
            ppid: 100,
            executable: 'claude.exe',
            argv: ['claude.exe', '--help'],
          );
          const wrapper = ProcessSnapshot(
            pid: 102,
            ppid: 100,
            executable: 'node.exe',
            argv: ['node.exe', 'codex.js'],
          );
          var nativeCalls = 0;
          final fallback = <Set<int>>[];
          final provider = WindowsProcessTreeProvider(
            snapshotter: () => const [
              ProcessSnapshot(
                pid: 100,
                ppid: 1,
                executable: 'pwsh.exe',
                argv: ['pwsh.exe'],
              ),
              ProcessSnapshot(
                pid: 101,
                ppid: 100,
                executable: 'claude.exe',
                argv: ['claude.exe'],
                creationTimeTicks: 1,
              ),
              ProcessSnapshot(
                pid: 102,
                ppid: 100,
                executable: 'node.exe',
                argv: ['node.exe'],
                creationTimeTicks: 2,
              ),
              ProcessSnapshot(
                pid: 999,
                ppid: 1,
                executable: 'node.exe',
                argv: ['node.exe'],
              ),
            ],
            nativeDetailsQuery: (targets) async {
              nativeCalls++;
              expect(targets.map((p) => p.pid).toSet(), {101, 102});
              if (available == 'error') throw StateError('query unavailable');
              return [agent, if (available == 'all') wrapper];
            },
            runner: (executable, arguments) async {
              final requested = {
                for (final p in [agent, wrapper])
                  if (arguments.last.contains('ProcessId=${p.pid}')) p.pid,
              };
              fallback.add(requested);
              return ProcessResult(
                0,
                0,
                jsonEncode([
                  for (final p in [agent, wrapper])
                    if (requested.contains(p.pid))
                      {
                        'ProcessId': p.pid,
                        'ParentProcessId': p.ppid,
                        'ExecutablePath': p.executable,
                        'CommandLine': p.argv.join(' '),
                      },
                ]),
                '',
              );
            },
          );

          for (var i = 0; i < 2; i++) {
            final results = await provider.getProcessSnapshots(rootPids: [100]);
            expect(results.firstWhere((p) => p.pid == 101).argv, agent.argv);
            expect(results.firstWhere((p) => p.pid == 102).argv, wrapper.argv);
          }
          expect(nativeCalls, 1);
          expect(fallback, switch (available) {
            'partial' => [
              {102},
            ],
            'error' => [
              {101, 102},
            ],
            _ => isEmpty,
          });
        },
      );
    }

    test('Windows native snapshot contains the current process', () {
      if (!Platform.isWindows) return;
      final snapshots = windowsNativeProcessSnapshot();
      final current = snapshots.where((snapshot) => snapshot.pid == pid);
      expect(current, hasLength(1));
      expect(current.single.executable, isNotEmpty);
    });

    test(
      'Windows native details read an owned child and preserve Unicode',
      () async {
        if (!Platform.isWindows) return;
        final shell =
            Platform.environment['ComSpec'] ?? r'C:\Windows\System32\cmd.exe';
        final child = await Process.start(shell, [
          '/D',
          '/Q',
          '/K',
          'rem native-query café',
        ]);
        addTearDown(() async {
          child.kill();
          await child.exitCode;
        });
        final candidates = windowsNativeProcessSnapshot();
        final root = candidates.singleWhere(
          (snapshot) => snapshot.pid == child.pid,
        );
        final results = windowsNativeProcessDetails([root]);
        expect(results, hasLength(1));
        expect(results.single.pid, child.pid);
        expect(results.single.executable.toLowerCase(), endsWith('cmd.exe'));
        expect(results.single.argv.join(' '), contains('native-query café'));
        final creation = windowsNativeProcessCreationTimes([child.pid]);
        expect(creation[child.pid], isNotNull);
        expect(results.single.creationTimeTicks, creation[child.pid]);
        final earlierInstance = ProcessSnapshot(
          pid: root.pid,
          ppid: root.ppid,
          executable: root.executable,
          argv: root.argv,
          creationTimeTicks: creation[child.pid]! - 1,
        );
        expect(windowsNativeProcessDetails([earlierInstance]), isEmpty);

        final stale = ProcessSnapshot(
          pid: child.pid,
          ppid: pid,
          executable: 'claude.exe',
          argv: const [],
        );
        expect(windowsNativeProcessDetails([stale]), isEmpty);
      },
    );

    test('Windows provider enumerates off the UI isolate', () async {
      if (!Platform.isWindows) return;
      final snapshots = await WindowsProcessTreeProvider().getProcessSnapshots(
        rootPids: [pid],
      );
      expect(snapshots.map((snapshot) => snapshot.pid), contains(pid));
    });

    test(
      'Windows provider keeps only rooted processes without invoking CIM for shells',
      () async {
        var calls = 0;
        final provider = WindowsProcessTreeProvider(
          snapshotter: () => const [
            ProcessSnapshot(
              pid: 100,
              ppid: 1,
              executable: 'pwsh.exe',
              argv: ['pwsh.exe'],
            ),
            ProcessSnapshot(
              pid: 101,
              ppid: 100,
              executable: 'git.exe',
              argv: ['git.exe'],
            ),
            ProcessSnapshot(
              pid: 999,
              ppid: 1,
              executable: 'codex.exe',
              argv: ['codex.exe'],
            ),
          ],
          runner: (executable, arguments) async {
            calls++;
            return ProcessResult(0, 0, '[]', '');
          },
        );
        final snapshots = await provider.getProcessSnapshots(rootPids: [100]);
        expect(
          snapshots.map((snapshot) => snapshot.pid),
          containsAll([100, 101]),
        );
        expect(snapshots, hasLength(2));
        expect(calls, 0);
      },
    );

    test(
      'Windows provider fetches a new harness command line only once',
      () async {
        var calls = 0;
        final provider = WindowsProcessTreeProvider(
          snapshotter: () => const [
            ProcessSnapshot(
              pid: 100,
              ppid: 1,
              executable: 'pwsh.exe',
              argv: ['pwsh.exe'],
            ),
            ProcessSnapshot(
              pid: 101,
              ppid: 100,
              executable: 'codex.exe',
              argv: ['codex.exe'],
              creationTimeTicks: 1,
            ),
          ],
          runner: (executable, arguments) async {
            calls++;
            expect(executable, 'powershell.exe');
            expect(arguments.last, contains('ProcessId=101'));
            return ProcessResult(0, 0, '''
{"ProcessId":101,"ParentProcessId":100,"ExecutablePath":"codex.exe","CommandLine":"codex.exe"}
''', '');
          },
        );
        final first = await provider.getProcessSnapshots(rootPids: [100]);
        final second = await provider.getProcessSnapshots(rootPids: [100]);
        expect(first.last.executable, 'codex.exe');
        expect(second.last.executable, 'codex.exe');
        expect(calls, 1);
      },
    );

    test(
      'Windows provider batches harnesses that appear during restore',
      () async {
        var now = DateTime.utc(2026);
        var includeSecond = false;
        final filters = <String>[];
        final provider = WindowsProcessTreeProvider(
          clock: () => now,
          snapshotter: () => [
            const ProcessSnapshot(
              pid: 100,
              ppid: 1,
              executable: 'pwsh.exe',
              argv: ['pwsh.exe'],
            ),
            const ProcessSnapshot(
              pid: 101,
              ppid: 100,
              executable: 'claude.exe',
              argv: ['claude.exe'],
              creationTimeTicks: 1,
            ),
            if (includeSecond)
              const ProcessSnapshot(
                pid: 102,
                ppid: 100,
                executable: 'claude.exe',
                argv: ['claude.exe'],
              ),
          ],
          runner: (executable, arguments) async {
            filters.add(arguments.last);
            return ProcessResult(0, 0, '''
[
  {"ProcessId":101,"ParentProcessId":100,"ExecutablePath":"claude.exe","CommandLine":"claude.exe"},
  {"ProcessId":102,"ParentProcessId":100,"ExecutablePath":"claude.exe","CommandLine":"claude.exe"}
]
''', '');
          },
        );

        await provider.getProcessSnapshots(rootPids: [100]);
        includeSecond = true;
        await provider.getProcessSnapshots(rootPids: [100]);
        expect(filters, hasLength(1));
        now = now.add(const Duration(seconds: 3));
        await provider.getProcessSnapshots(rootPids: [100]);
        expect(filters, hasLength(2));
        expect(filters.last, contains('ProcessId=102'));
      },
    );

    test(
      'Windows provider drops Pi details when the Node PID is reused',
      () async {
        var now = DateTime.utc(2026);
        const root = ProcessSnapshot(
          pid: 100,
          ppid: 1,
          executable: 'pwsh.exe',
          argv: [],
        );
        const codex = ProcessSnapshot(
          pid: 101,
          ppid: 100,
          executable: 'codex.exe',
          argv: ['codex.exe'],
          creationTimeTicks: 1,
        );
        var node = const ProcessSnapshot(
          pid: 102,
          ppid: 101,
          executable: 'node.exe',
          argv: ['node.exe', r'C:\fixture\pi-coding-agent\dist\cli.js'],
          creationTimeTicks: 2,
        );
        var current = [root, codex, node];
        var queries = 0;
        final provider = WindowsProcessTreeProvider(
          clock: () => now,
          snapshotter: () => current,
          nativeDetailsQuery: (targets) async {
            queries++;
            return current
                .where((process) => targets.contains(process))
                .toList();
          },
        );

        Future<HarnessKind?> detected() async => ProcessTreeResolver.resolve(
          rootPid: root.pid,
          snapshots: await provider.getProcessSnapshots(rootPids: [root.pid]),
        );

        expect(await detected(), HarnessKind.pi);
        node = const ProcessSnapshot(
          pid: 102,
          ppid: 101,
          executable: 'node.exe',
          argv: ['node.exe', 'helper.js'],
          creationTimeTicks: 3,
        );
        current = [root, codex, node];
        expect(await detected(), HarnessKind.codex);
        expect(queries, 1);
        now = now.add(const Duration(seconds: 3));
        expect(await detected(), HarnessKind.codex);
        expect(queries, 2);

        // An actual Pi launched in the shell after Codex exits still wins.
        current = [
          root,
          const ProcessSnapshot(
            pid: 102,
            ppid: 100,
            executable: 'node.exe',
            argv: ['node.exe', r'C:\fixture\pi-coding-agent\dist\cli.js'],
            creationTimeTicks: 4,
          ),
        ];
        now = now.add(const Duration(seconds: 3));
        expect(await detected(), HarnessKind.pi);
      },
    );

    test('WslProcessTreeProvider parses WSL ps output grouped by distro', () {
      const psOutput = '''
  PID  PPID STAT TPGID  PGID COMMAND
  200     1 S+    200   200 zsh
  201   200 S+    201   201 opencode
''';

      final snapshots = WslProcessTreeProvider.parsePsOutput(psOutput);

      expect(snapshots.length, equals(2));
      expect(snapshots[1].pid, equals(201));
      expect(snapshots[1].executable, equals('opencode'));
    });

    test(
      'LinuxProcessTreeProvider tolerates empty or missing proc directory',
      () async {
        final provider = LinuxProcessTreeProvider(
          procDir: Directory('/non_existent_proc_path_for_testing'),
        );

        final snapshots = await provider.getProcessSnapshots(rootPids: [100]);
        expect(snapshots, isEmpty);
      },
    );

    test(
      'LinuxProcessTreeProvider walks only the rooted tree via children',
      () async {
        final tmp = await Directory.systemTemp.createTemp('proc_tree_');
        addTearDown(() => tmp.delete(recursive: true));

        Future<void> writeProc({
          required int pid,
          required int ppid,
          required String comm,
          required List<int> children,
          String state = 'S',
          int pgrp = 0,
          int tpgid = 0,
        }) async {
          final dir = Directory('${tmp.path}/$pid');
          final task = Directory('${dir.path}/task/$pid');
          await task.create(recursive: true);
          final effectivePgrp = pgrp == 0 ? pid : pgrp;
          final effectiveTpgid = tpgid == 0 ? pid : tpgid;
          // pid (comm) state ppid pgrp session tty_nr tpgid ...
          await File('${dir.path}/stat').writeAsString(
            '$pid ($comm) $state $ppid $effectivePgrp $pid 0 $effectiveTpgid 0',
          );
          await File(
            '${dir.path}/cmdline',
          ).writeAsBytes([...comm.codeUnits, 0]);
          await File(
            '${task.path}/children',
          ).writeAsString(children.isEmpty ? '' : '${children.join(' ')}\n');
        }

        await writeProc(pid: 10, ppid: 1, comm: 'fish', children: [11]);
        await writeProc(pid: 11, ppid: 10, comm: 'claude', children: const []);
        // Sibling tree that must NOT be included when rooted at 10.
        await writeProc(pid: 20, ppid: 1, comm: 'other', children: [21]);
        await writeProc(pid: 21, ppid: 20, comm: 'codex', children: const []);

        final provider = LinuxProcessTreeProvider(procDir: tmp);
        final snapshots = await provider.getProcessSnapshots(rootPids: [10]);

        expect(snapshots.map((s) => s.pid).toSet(), equals({10, 11}));
        expect(
          snapshots.firstWhere((s) => s.pid == 11).executable,
          equals('claude'),
        );
      },
    );
  });
}
