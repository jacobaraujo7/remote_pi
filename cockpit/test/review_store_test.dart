import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/review_store.dart';
import 'package:cockpit/app/cockpit/domain/contracts/terminal_status_server.dart';

void main() {
  test('reanchor writes once and skips unchanged notes', () async {
    final dir = Directory.systemTemp.createTempSync();
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = ReviewStore('a', directory: dir);
    await store.loaded;
    for (final snippet in ['one', 'two']) {
      store.put({
        'root': '/repo',
        'file': 'a',
        'startLine': 1,
        'side': 'new',
        'revision': 'HEAD',
        'snippet': snippet,
      });
    }
    var updates = 0;
    store.addListener(() => updates++);
    store.reanchor('/repo', 'a', 'zero\none\ntwo');
    expect(store.notes.map((n) => n['startLine']), [2, 3]);
    store.reanchor('/repo', 'a', 'zero\none\ntwo');
    expect(updates, 1);
  });

  test(
    'review CLI persists, resolves and reopens in the owning workspace',
    () async {
      final dir = Directory.systemTemp.createTempSync();
      addTearDown(() => dir.deleteSync(recursive: true));
      final store = ReviewStore('a', directory: dir);
      await store.loaded;
      store.put({'file': 'a.dart', 'snippet': 'foo', 'comment': 'rename'});
      final restored = ReviewStore('a', directory: dir);
      await restored.loaded;
      final id = restored.notes.single['id'];
      Future<CockpitCommandResult> request(String op) =>
          restored.handle(CockpitCommand(cmd: 'review-$op', args: {'id': id}));
      expect(((await request('show')).data as Map)['snippet'], 'foo');
      expect((await request('resolve')).ok, true);
      expect(((await request('list')).data as Map)['notes'], isEmpty);
      expect((await request('reopen')).ok, true);
      expect(((await request('list')).data as Map)['notes'], hasLength(1));
      final other = ReviewStore('b', directory: dir);
      await other.loaded;
      expect(other.notes, isEmpty);
    },
  );
}
