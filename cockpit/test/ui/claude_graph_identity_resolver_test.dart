import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cockpit/app/cockpit/ui/services/claude_graph_identity_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('different workspaces share one local transcript reader', () async {
    final parent = Directory.systemTemp.absolute;
    final root = await parent.createTemp('cockpit-transcript-read-budget-');
    expect(root.parent.path, parent.path);
    addTearDown(() => root.delete(recursive: true));
    final files = [
      await File('${root.path}/first.jsonl').writeAsString('{}'),
      await File('${root.path}/second.jsonl').writeAsString('{}'),
    ];
    final firstStarted = Completer<void>();
    final secondStarted = Completer<void>();
    final releaseFirst = Completer<void>();
    final reads = <String>[];
    final first = ClaudeGraphIdentityResolver.withLocalReaderForTesting((
      path,
      size,
    ) async {
      reads.add(path);
      firstStarted.complete();
      await releaseFirst.future;
      return {'first'};
    });
    final second = ClaudeGraphIdentityResolver.withLocalReaderForTesting((
      path,
      size,
    ) async {
      reads.add(path);
      secondStarted.complete();
      return {'second'};
    });

    final firstRead = first.readAliases(files.first.path);
    await firstStarted.future;
    final duplicate = second.readAliases(files.first.path);
    final nextRead = second.readAliases(files.last.path);
    final pending = Future.wait([firstRead, duplicate, nextRead]);
    try {
      await Future.any([
        secondStarted.future,
        Future<void>.delayed(const Duration(milliseconds: 350)),
      ]);
      expect(reads, [files.first.path]);
    } finally {
      releaseFirst.complete();
      await pending;
    }
    expect(await pending, [
      {'first'},
      {'first'},
      {'second'},
    ]);
    expect(reads, files.map((file) => file.path).toList());
  });

  test('reuses unchanged local transcripts and rescans after append', () async {
    final dir = await Directory.systemTemp.createTemp('graph-identity-cache-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/session.jsonl');
    const resolver = ClaudeGraphIdentityResolver();
    String use(String id) => jsonEncode({
      'message': {
        'content': [
          {'type': 'tool_use', 'name': 'ListAgents', 'id': id},
        ],
      },
    });
    String reply(String id, String alias) => jsonEncode({
      'message': {
        'content': [
          {
            'type': 'tool_result',
            'tool_use_id': id,
            'content': 'This session is $alias',
          },
        ],
      },
    });
    await file.writeAsString(
      '${use('first')}\n${reply('first', 'agent-1')}\n${use('later')}\n',
    );
    final reads = await Future.wait([
      resolver.readAliases(file.path),
      resolver.readAliases(file.path),
    ]);
    expect(reads.first, {'agent-1'});
    expect(reads.last, same(reads.first));
    expect(await resolver.readAliases(file.path), same(reads.first));

    // The appended response can refer to a call in the earlier transcript.
    await file.writeAsString(
      '${reply('later', 'agent-2')}\n',
      mode: FileMode.append,
    );
    expect(await resolver.readAliases(file.path), {'agent-1', 'agent-2'});
  });

  test(
    'recovers only the current session from a historical ListAgents result',
    () async {
      final dir = await Directory.systemTemp.createTemp('graph-identity-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}${Platform.pathSeparator}session.jsonl');
      await file.writeAsString(
        [
          jsonEncode({
            'message': {
              'content': [
                {'type': 'tool_use', 'name': 'ListAgents', 'id': 'tool-1'},
              ],
            },
          }),
          jsonEncode({
            'message': {
              'content': [
                {
                  'type': 'tool_result',
                  'tool_use_id': 'tool-1',
                  'content':
                      'This session is massivo-42 [active]\nOther sessions: massivo-99',
                },
              ],
            },
          }),
          jsonEncode({
            'message': {
              'content': [
                {
                  'type': 'tool_result',
                  'tool_use_id': 'unrelated',
                  'content': 'This session is forged-1 [active]',
                },
              ],
            },
          }),
          'not json',
        ].join('\n'),
      );

      final aliases = await const ClaudeGraphIdentityResolver().readAliases(
        file.path,
      );
      expect(aliases, {'massivo-42'});
      final remoteAliases = await const ClaudeGraphIdentityResolver()
          .readAliasesBytes(await file.readAsBytes());
      expect(remoteAliases, aliases);
    },
  );
}
