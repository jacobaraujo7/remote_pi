import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:cockpit/app/cockpit/data/filesystem/diff_actions.dart';
import 'package:cockpit/app/cockpit/data/filesystem/unified_diff_parser.dart';

void main() {
  test('partial stage, unstage and revert preserve adjacent change', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    String git(List<String> args) {
      final result = Process.runSync('git', args, workingDirectory: dir.path);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      return result.stdout as String;
    }

    git(['init']);
    final f = File('${dir.path}/a.txt')..writeAsStringSync('a\nb\nc\nd\n');
    git(['add', '.']);
    git([
      '-c',
      'user.name=Test',
      '-c',
      'user.email=test@example.org',
      'commit',
      '-m',
      'base',
    ]);
    f.writeAsStringSync('A\nb\nc\nD\n');
    final actions = DiffActions(dir.path, 'a.txt');
    for (final op in ['stage', 'unstage', 'revert']) {
      final patch = await actions.read(op == 'unstage');
      final line = parseUnifiedDiff(
        patch,
      ).$1.first.lines.firstWhere((l) => l.text == 'A');
      await actions.apply(patch, op, line, 1, block: true);
      expect(
        git(['show', ':a.txt']),
        op == 'stage' ? 'A\nb\nc\nd\n' : 'a\nb\nc\nd\n',
      );
    }
    expect(f.readAsStringSync(), 'a\nb\nc\nD\n');
  });
}
