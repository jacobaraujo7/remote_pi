import 'dart:io';

import 'package:cockpit/app/cockpit/data/repositories/json_workspace_layout_store.dart';
import 'package:cockpit/app/cockpit/domain/entities/file_diff.dart';
import 'package:cockpit/app/cockpit/ui/session/diff_viewer_session.dart';
import 'package:cockpit/app/core/data/setup/json_state_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('missing and unsupported modes default to side-by-side', () {
    for (final layout in <Map<String, dynamic>?>[
      null,
      {},
      {kDiffViewModeKey: 'modifiedContent'},
      {kDiffViewModeKey: 'unknown'},
      {kDiffViewModeKey: 3},
    ]) {
      expect(diffViewModeOf(layout), DiffViewMode.sideBySide);
    }
  });

  test(
    'diff choices are independent by workspace and survive reopening the store',
    () async {
      final dir = await Directory.systemTemp.createTemp('diff-layouts-');
      addTearDown(() async {
        JsonStateStore.resetCacheForTesting();
        await dir.delete(recursive: true);
      });
      var state = await JsonStateStore.open(dir.path, 'layouts');
      var layouts = JsonWorkspaceLayoutStore(state);
      final writes = <Future<void>>[];
      Future<DiffViewerSession> open(String project) async {
        const path = '/repo/file.dart';
        final session = DiffViewerSession(
          id: 'diff',
          projectId: project,
          path: path,
          diff: FileDiff.unchanged(path),
          viewMode: diffViewModeOf(await layouts.load(project)),
          onViewModeSelected: (id, mode) {
            writes.add(layouts.save(id, {kDiffViewModeKey: mode.name}));
          },
        );
        addTearDown(session.dispose);
        return session;
      }

      final a = await open('a');
      final b = await open('b');
      a.setViewMode(DiffViewMode.inline);
      a.setViewMode(DiffViewMode.sideBySide, remember: false);
      a.setViewMode(DiffViewMode.modifiedContent);
      expect(writes, hasLength(1));
      await Future.wait(writes);
      expect((await open('a')).viewMode, DiffViewMode.inline);
      expect(b.viewMode, DiffViewMode.sideBySide);
      b.setViewMode(DiffViewMode.inline);
      b.setViewMode(DiffViewMode.sideBySide);
      await Future.wait(writes);
      await state.flush();
      JsonStateStore.resetCacheForTesting();
      state = await JsonStateStore.open(dir.path, 'layouts');
      layouts = JsonWorkspaceLayoutStore(state);
      expect((await open('a')).viewMode, DiffViewMode.inline);
      expect((await open('b')).viewMode, DiffViewMode.sideBySide);
      expect((await open('new')).viewMode, DiffViewMode.sideBySide);
    },
  );
}
