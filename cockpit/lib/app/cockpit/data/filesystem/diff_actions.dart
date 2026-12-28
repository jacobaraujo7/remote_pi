import 'dart:io';
import 'package:cockpit_remote/cockpit_remote.dart';
import 'dart:convert';
import '../../domain/entities/file_diff.dart';
import 'unified_diff_parser.dart';

class DiffActions {
  DiffActions(this.root, this.file, {this.remote});
  final Future<RemoteGitService> Function()? remote;
  final String root, file;
  Future<String> read(bool cached) async {
    final args = <String>[
      '--literal-pathspecs',
      'diff',
      '--no-color',
      '--no-ext-diff',
      '--no-textconv',
      '--no-renames',
      '--src-prefix=a/',
      '--dst-prefix=b/',
      if (cached) '--cached',
      '--',
      file,
    ];
    if (remote != null) {
      final result = await (await remote!()).run(root, args);
      if (result.code != 0) throw Exception(result.stderr);
      return result.stdout;
    }
    final r = await Process.run('git', args, workingDirectory: root);
    if (r.exitCode != 0) throw Exception(r.stderr);
    return r.stdout as String;
  }

  Future<void> apply(
    String snapshot,
    String action,
    DiffLine selected,
    int end, {
    bool block = false,
  }) async {
    final cached = action == 'unstage';
    if (snapshot.isEmpty || await read(cached) != snapshot) {
      throw StateError('Diff changed. Refresh first.');
    }
    final patch = partialPatch(
      snapshot,
      selected,
      end,
      reverse: action != 'stage',
      block: block,
    );
    if (remote != null) {
      return (await remote!()).applyPatch(root, patch, action);
    }
    for (final check in [true, false]) {
      final p = await Process.start('git', [
        'apply',
        '--whitespace=nowarn',
        if (check) '--check',
        if (action != 'revert') '--cached',
        if (action != 'stage') '-R',
        '-',
      ], workingDirectory: root);
      final err = p.stderr.transform(utf8.decoder).join();
      p.stdout.drain<void>();
      p.stdin.add(utf8.encode(patch));
      await p.stdin.close();
      if (await p.exitCode != 0) throw Exception(await err);
    }
  }
}

String partialPatch(
  String raw,
  DiffLine selected,
  int end, {
  required bool reverse,
  required bool block,
}) {
  final old = selected.kind == DiffLineKind.removed;
  final start = (old ? selected.oldLine : selected.newLine)!;
  final hunks = parseUnifiedDiff(raw).$1;
  final chunks = raw.split(RegExp(r'(?=^@@ -)', multiLine: true));
  if (chunks.length != hunks.length + 1 ||
      chunks.first.contains('/dev/null') ||
      raw.contains('\n\\ ')) {
    throw StateError('Use whole-file actions for this file.');
  }
  final out = StringBuffer(chunks.first);
  var delta = 0;
  for (var i = 0; i < hunks.length; i++) {
    final lines = hunks[i].lines;
    bool matches(DiffLine l) {
      final n = old ? l.oldLine : l.newLine;
      return n != null &&
          n >= start &&
          n <= end &&
          l.kind != DiffLineKind.context;
    }

    final body = StringBuffer();
    int before = 0, after = 0;
    bool changed = false;
    for (int j = 0; j < lines.length;) {
      if (lines[j].kind == DiffLineKind.context) {
        body.write(' ${lines[j++].text}\n');
        before++;
        after++;
        continue;
      }
      final first = j;
      while (j < lines.length && lines[j].kind != DiffLineKind.context) {
        j++;
      }
      final group = lines.sublist(first, j);
      final take = block && group.any(matches);
      for (final l in group) {
        final removed = l.kind == DiffLineKind.removed;
        if (take || matches(l)) {
          body.write('${removed ? "-" : "+"}${l.text}\n');
          if (removed) {
            before++;
          } else {
            after++;
          }
          changed = true;
        } else if (removed != reverse) {
          body.write(' ${l.text}\n');
          before++;
          after++;
        }
      }
    }
    if (!changed) continue;
    final m = RegExp(
      r'^@@ -(\d+)(?:,\d+)? \+(\d+)',
    ).firstMatch(hunks[i].header)!;
    final base = int.parse(m[reverse ? 2 : 1]!);
    out.write(
      '@@ -${reverse ? base - delta : base},$before +${reverse ? base : base + delta},$after @@\n$body',
    );
    delta += after - before;
  }
  if (out.toString() == chunks.first) throw StateError('No selected changes');
  return out.toString();
}
