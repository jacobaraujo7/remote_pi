import 'dart:io';

import 'package:cockpit/app/cockpit/domain/worktree_sync.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('publish, push and pull sync the clicked checkout only', () async {
    final dir = await Directory.systemTemp.createTemp('cockpit worktree ');
    addTearDown(() => dir.delete(recursive: true));
    final parent = '${dir.path}/parent';
    final fork = '${dir.path}/feature checkout';
    final remote = '${dir.path}/origin.git';
    final other = '${dir.path}/other';

    Future<String> git(String path, List<String> args) async {
      final result = await Process.run(
        'git',
        ['-C', path, ...args],
        environment: {
          'GIT_AUTHOR_NAME': 'Test',
          'GIT_COMMITTER_NAME': 'Test',
          'GIT_AUTHOR_EMAIL': 'test@example.org',
          'GIT_COMMITTER_EMAIL': 'test@example.org',
          'GIT_CONFIG_GLOBAL': Platform.isWindows ? 'NUL' : '/dev/null',
        },
      );
      expect(result.exitCode, 0, reason: '$args: ${result.stderr}');
      return result.stdout as String;
    }

    Future<WorktreeSyncTarget?> read() =>
        WorktreeSyncTarget.read('feat/test', (args) => git(fork, args));
    await git(dir.path, ['init', '--bare', remote]);
    await git(dir.path, ['init', '-b', 'main', parent]);
    await git(parent, ['commit', '--allow-empty', '-m', 'initial']);
    await git(parent, ['remote', 'add', 'origin', remote]);
    await git(parent, ['worktree', 'add', '-b', 'feat/test', fork]);
    final initial = await git(parent, ['rev-parse', 'HEAD']);
    expect((await read())!.remote, isNull);
    await git(fork, ['branch', '--set-upstream-to=main']);
    final first = (await read())!;
    expect(first.remote, isNull);
    await git(fork, first.push(publishTo: 'origin'));
    final tracked = (await read())!;
    expect(tracked.remote, 'origin');
    expect(tracked.remoteRef, 'refs/heads/feat/test');
    await git(fork, ['commit', '--allow-empty', '-m', 'pushed']);
    await git(fork, tracked.push());
    await git(dir.path, ['clone', '-b', 'feat/test', remote, other]);
    await git(other, ['commit', '--allow-empty', '-m', 'pulled']);
    await git(other, ['push']);
    await git(fork, tracked.pull());
    expect(
      await git(fork, ['rev-parse', 'HEAD']),
      await git(other, ['rev-parse', 'HEAD']),
    );
    expect(await git(parent, ['rev-parse', 'HEAD']), initial);
    expect(
      await WorktreeSyncTarget.read('main', (args) => git(fork, args)),
      isNull,
    );
  });
}
