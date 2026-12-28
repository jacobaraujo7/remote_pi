import 'dart:ui' show PointerDeviceKind;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:cockpit/app/cockpit/data/filesystem/diff_actions.dart';
import 'package:cockpit/app/cockpit/ui/widgets/diff_document.dart';
import 'package:cockpit/app/cockpit/ui/widgets/code_editor.dart';
import 'dart:io';
import 'package:cockpit/app/cockpit/ui/widgets/diff_tools.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/review_store.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/cockpit_viewmodel.dart';
import 'package:cockpit/app/cockpit/domain/entities/file_diff.dart';
import 'package:cockpit/app/cockpit/ui/session/diff_viewer_session.dart';
import 'package:cockpit/app/cockpit/ui/widgets/diff_viewer.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

class _Actions extends Fake implements DiffActions {
  _Actions([this.patch = '']);
  String patch;
  @override
  Future<String> read(bool cached) async => patch;
}

class _DiffVm extends Fake implements CockpitViewModel {
  String? saved;
  @override
  Future<void> saveDiffText(
    DiffViewerSession s,
    String original,
    String next,
  ) async {
    saved = next;
  }

  @override
  Future<String> loadModifiedDiffContent(DiffViewerSession s) async => s
      .diff
      .hunks
      .first
      .lines
      .where((l) => l.kind != DiffLineKind.removed)
      .map((l) => l.text)
      .join('\n');
  @override
  String rootContaining(String projectId, String absolutePath) => '/repo';
  @override
  Future<FileDiff> reloadDiff(DiffViewerSession s, String root) async =>
      saved != null ? s.diff : throw StateError('failure\n' * 600);
}

void main() {
  DiffViewerSession sessionWith(FileDiff diff) => DiffViewerSession(
    id: 'd1',
    projectId: 'p1',
    path: '/repo/a.txt',
    diff: diff,
  );

  Widget hostSession(
    DiffViewerSession session, {
    Future<String> Function(DiffViewerSession)? loadContent,
    double textScale = 1,
    ReviewStore? store,
    String patch = "",
  }) => TranslationProvider(
    child: ShadcnApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      theme: buildTheme(
        brightness: Brightness.dark,
      ).copyWith(platform: () => TargetPlatform.windows),
      home: Scaffold(
        // Box limitado (como um pane) — pega regressão de largura infinita.
        child: Center(
          child: SizedBox(
            width: 400,
            height: 300,
            child: store != null
                ? DiffTools(
                    vm: _DiffVm(),
                    actions: _Actions(patch),
                    reviewStore: store,
                    session: session,
                    child: DiffViewer(
                      session: session,
                      loadModifiedContent: (_) async => '',
                    ),
                  )
                : DiffViewer(
                    session: session,
                    loadModifiedContent:
                        loadContent ?? (_) async => 'line1\nCHANGED\nline3\n',
                  ),
          ),
        ),
      ),
    ),
  );

  Widget host(FileDiff diff) => hostSession(sessionWith(diff));

  testWidgets(
    'split shows only one action pair per block and inline edits immediately',
    (tester) async {
      final dir = Directory.systemTemp.createTempSync();
      addTearDown(() => dir.deleteSync(recursive: true));
      final store = ReviewStore('p2', directory: dir);
      await tester.runAsync(() async => await store.loaded);
      final session = sessionWith(
        const FileDiff(
          path: '/repo/a.txt',
          kind: FileDiffKind.modified,
          hunks: [
            DiffHunk(
              header: '@@',
              lines: [
                DiffLine(kind: DiffLineKind.context, text: 'a'),
                DiffLine(kind: DiffLineKind.added, text: 'new'),
                DiffLine(kind: DiffLineKind.context, text: 'z'),
              ],
            ),
          ],
        ),
      );
      addTearDown(session.dispose);
      const patch =
          '--- a/a.txt\n+++ b/a.txt\n@@ -1,4 +1,3 @@\n a\n-old\n-extra\n+new\n z\n';
      await tester.pumpWidget(hostSession(session, store: store, patch: patch));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('Stage Changes'), findsOneWidget);
      expect(find.byTooltip('Revert Changes'), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is Draggable), findsNothing);
      final tools = tester.state<DiffToolsState>(find.byType(DiffTools));
      final doc = tools.document!;
      expect(doc.left, 'a\nold\nextra\nz');
      expect(doc.text, 'a\nnew\n\nz');
      expect(
        tester
            .widgetList<CodeEditor>(find.byType(CodeEditor))
            .map((e) => e.readOnly),
        [true, false],
      );
      tools.selectMode(DiffViewMode.inline);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Stage Changes'), findsNothing);
      expect(find.byTooltip('Revert Changes'), findsNothing);
      expect(find.text('Staged'), findsNothing);
      expect(doc.text, 'a\nold\nextra\nnew\nz');
      await tester.showKeyboard(find.byType(EditableText));
      doc.selection = const TextSelection.collapsed(offset: 15);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'a\nold\nextra\nnew!\nz',
          selection: TextSelection.collapsed(offset: 16),
        ),
      );
      await tester.pumpAndSettle();
      expect(doc.source, 'a\nnew!\nz');
      expect(session.dirty, true);
      tools.selectMode(DiffViewMode.sideBySide);
      await tester.pumpAndSettle();
      expect(doc.text, 'a\nnew!\n\nz');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(doc.source, 'a\nnew\nz');
      doc.undo(true);
      await tester.pumpAndSettle();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      (tools.widget.actions as _Actions).patch = patch.replaceFirst(
        '+new',
        '+new!',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(tools.error, isNull);
      expect((tools.widget.vm as _DiffVm).saved, 'a\nnew!\nz');
      expect(session.dirty, false);
      await tester.runAsync(() async => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(tools.busy, false);
      await tester.tap(find.text('Staged'));
      await tester.pumpAndSettle();
      expect(tools.document, isNull);
      await tester.tap(find.byKey(const Key('diff-view-mode-select')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.widgetWithText(MenuButton, 'Inline'));
      await tester.pumpAndSettle();
      expect(tools.error, isNull);
      expect(tools.document?.mode, DiffViewMode.inline);
      expect(tools.document?.text, 'a\nold\nextra\nnew!\nz');
      expect(
        tester.widget<CodeEditor>(find.byType(CodeEditor)).readOnly,
        false,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'large diff virtualizes controls and bounds multiline Git errors',
    (tester) async {
      final dir = Directory.systemTemp.createTempSync();
      addTearDown(() => dir.deleteSync(recursive: true));
      final store = ReviewStore('p1', directory: dir);
      await tester.runAsync(() async => await store.loaded);
      final session = sessionWith(
        FileDiff(
          path: '/repo/a.txt',
          kind: FileDiffKind.modified,
          hunks: [
            DiffHunk(
              header: '@@ -0,0 +1,10000 @@',
              lines: List.generate(
                10000,
                (i) => DiffLine(
                  kind: DiffLineKind.added,
                  text: 'row $i',
                  newLine: i + 1,
                ),
              ),
            ),
          ],
        ),
      );
      addTearDown(session.dispose);
      await tester.pumpWidget(hostSession(session, store: store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All changes'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(DiffErrorBar)).height, 30);
      expect(find.byType(CodeEditor), findsNWidgets(2));
      expect(find.byWidgetPredicate((w) => w is Draggable), findsNothing);
      tester
          .state<DiffToolsState>(find.byType(DiffTools))
          .selectMode(DiffViewMode.inline);
      await tester.pumpAndSettle();
      expect(find.byType(CodeEditor), findsOneWidget);
      expect(find.byTooltip('Stage Changes'), findsNothing);
      expect(find.byTooltip('Revert Changes'), findsNothing);
      final scroll = tester
          .state<DiffToolsState>(find.byType(DiffTools))
          .rightScroll;
      scroll.jumpTo(500);
      await tester.pumpAndSettle();
      final count = find
          .byWidgetPredicate((w) => w is Draggable)
          .evaluate()
          .length;
      debugPrint('10k lines, mounted drag controls after scrolling: $count');
      expect(count, inInclusiveRange(1, 100));
      await tester.tap(find.byWidgetPredicate((w) => w is Draggable).at(4));
      await tester.pumpAndSettle();
      final input = find.byKey(const Key('diff-review-input'));
      final box = find.byKey(const Key('diff-review-box'));
      expect(find.text('Add comment'), findsOneWidget);
      expect(
        find.ancestor(of: box, matching: find.byType(DiffTools)),
        findsOneWidget,
      );
      await tester.enterText(input, 'Check the boundary');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add comment'));
      await tester.tap(find.text('Add comment'));
      await tester.runAsync(() async => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(store.notes.single['comment'], 'Check the boundary');
      expect(find.text('Edit'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      await tester.tap(find.byWidgetPredicate((w) => w is Draggable).at(4));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Edit'));
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(input, 'Revised');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.runAsync(() async => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(store.notes.single['comment'], 'Revised');
      scroll.jumpTo(1500);
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      scroll.jumpTo(500);
      await tester.pumpAndSettle();
      expect(box, findsOneWidget);
      await tester.ensureVisible(find.text('Edit'));
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(store.notes.single['comment'], 'Revised');
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      final controls = find.byWidgetPredicate((w) => w is Draggable);
      final start = tester.getCenter(controls.at(1)) + const Offset(80, 0);
      final end = tester.getCenter(controls.at(3)) + const Offset(90, 0);
      final gesture = await tester.startGesture(
        start,
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveTo(end);
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(input, findsOneWidget);
      final tools = tester.state<DiffToolsState>(find.byType(DiffTools));
      expect(tools.current!['endLine'] - tools.current!['startLine'], 2);
      expect(tools.current!['snippet'].split('\n'), hasLength(3));
      expect(tools.focus.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'inline removals never enter the working file when editing or switching modes',
    () {
      final doc = DiffDocument(
        content: 'a\nnew\nz',
        diff: const FileDiff(
          path: 'a',
          kind: FileDiffKind.modified,
          hunks: [
            DiffHunk(
              header: '@@ -1,3 +1,3 @@',
              lines: [
                DiffLine(kind: DiffLineKind.removed, oldLine: 2, text: 'old'),
                DiffLine(kind: DiffLineKind.added, newLine: 2, text: 'new'),
              ],
            ),
          ],
        ),
        mode: DiffViewMode.inline,
        language: null,
        changed: () {},
      );
      expect(doc.text, 'a\nold\nnew\nz');
      doc.selection = const TextSelection(baseOffset: 6, extentOffset: 9);
      doc.value = const TextEditingValue(
        text: 'a\nold\nchanged\nz',
        selection: TextSelection.collapsed(offset: 13),
      );
      expect(doc.source, 'a\nchanged\nz');
      doc.switchMode(DiffViewMode.sideBySide);
      expect(doc.left, 'a\nold\nz');
      expect(doc.text, doc.source);
      doc.undo(false);
      expect(doc.source, 'a\nnew\nz');
      doc.switchMode(DiffViewMode.inline);
      doc.selection = TextSelection(
        baseOffset: 0,
        extentOffset: doc.text.length,
      );
      doc.value = TextEditingValue.empty;
      expect(doc.source, '');
      doc.dispose();
    },
  );
  test('completion after session disposal is ignored', () async {
    final diff = FileDiff(
      path: '/repo/a.txt',
      kind: FileDiffKind.modified,
      hunks: const [],
    );
    final session = sessionWith(diff);
    session.dispose();
    expect(
      () => session.completeModifiedContentLoad(diff, 'late'),
      returnsNormally,
    );
    expect(
      () => session.failModifiedContentLoad(diff, StateError('late')),
      returnsNormally,
    );
  });

  testWidgets('side-by-side rows grow with text scaling without clipping', (
    tester,
  ) async {
    final session = sessionWith(
      const FileDiff(
        path: '/repo/a.txt',
        kind: FileDiffKind.modified,
        hunks: [
          DiffHunk(
            header: '@@ -1 +1 @@',
            lines: [
              DiffLine(kind: DiffLineKind.removed, text: 'before', oldLine: 1),
              DiffLine(kind: DiffLineKind.added, text: 'after', newLine: 1),
            ],
          ),
        ],
      ),
    );
    addTearDown(session.dispose);
    double rowHeight() => tester
        .widgetList<SizedBox>(
          find.ancestor(
            of: find.text('before'),
            matching: find.byType(SizedBox),
          ),
        )
        .map((box) => box.height)
        .whereType<double>()
        .reduce((a, b) => a < b ? a : b);
    await tester.pumpWidget(hostSession(session));
    await tester.pumpAndSettle();
    final normal = rowHeight();
    await tester.pumpWidget(hostSession(session, textScale: 2));
    await tester.pumpAndSettle();
    final scaled = rowHeight();
    expect(scaled, greaterThan(normal));
    expect(
      scaled,
      greaterThanOrEqualTo(tester.getSize(find.text('before')).height + 2),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('modified diff renderiza sem exceção de layout', (tester) async {
    final diff = FileDiff(
      path: '/repo/a.txt',
      kind: FileDiffKind.modified,
      beforeRevision: '1111111111111111',
      afterRevision: '2222222222222222',
      hunks: const [
        DiffHunk(
          header: '@@ -1,3 +1,3 @@',
          lines: [
            DiffLine(
              kind: DiffLineKind.context,
              text: 'line1',
              oldLine: 1,
              newLine: 1,
            ),
            DiffLine(kind: DiffLineKind.removed, text: 'line2', oldLine: 2),
            DiffLine(kind: DiffLineKind.added, text: 'CHANGED', newLine: 2),
            DiffLine(
              kind: DiffLineKind.context,
              text: 'line3',
              oldLine: 3,
              newLine: 3,
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(host(diff));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('CHANGED'), findsOneWidget);
    expect(find.text('line2'), findsOneWidget);
    expect(find.text('Original 11111111'), findsOneWidget);
    expect(find.text('Modified 22222222'), findsOneWidget);
    expect(find.text('repo'), findsOneWidget);
    expect(find.text('a.txt'), findsOneWidget);
  });

  testWidgets('binário mostra mensagem', (tester) async {
    await tester.pumpWidget(host(const FileDiff.binary('/repo/bin.dat')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Binary file'), findsOneWidget);
  });

  testWidgets('binário histórico mantém as refs da comparação', (tester) async {
    await tester.pumpWidget(
      host(
        const FileDiff(
          path: '/repo/bin.dat',
          kind: FileDiffKind.binary,
          beforeRevision: '1111111111111111',
          afterRevision: '2222222222222222',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Original 11111111'), findsOneWidget);
    expect(find.text('Modified 22222222'), findsOneWidget);
  });

  testWidgets('unchanged mostra No changes', (tester) async {
    await tester.pumpWidget(host(const FileDiff.unchanged('/repo/a.txt')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('No changes.'), findsOneWidget);
  });

  testWidgets('select alterna Inline e Modified content completo', (
    tester,
  ) async {
    final diff = FileDiff(
      path: '/repo/a.txt',
      kind: FileDiffKind.modified,
      hunks: const [
        DiffHunk(
          header: '@@ -1,2 +1,2 @@',
          lines: [
            DiffLine(
              kind: DiffLineKind.context,
              text: 'SAME',
              oldLine: 1,
              newLine: 1,
            ),
            DiffLine(kind: DiffLineKind.removed, text: 'OLD', oldLine: 2),
            DiffLine(kind: DiffLineKind.added, text: 'NEW', newLine: 2),
          ],
        ),
      ],
    );
    final session = sessionWith(diff);
    await tester.pumpWidget(
      hostSession(
        session,
        loadContent: (_) async => 'outside hunk\nNEW\nlast line\n',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('diff-view-mode-select')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.widgetWithText(MenuButton, 'Inline'));
    await tester.pumpAndSettle();
    expect(session.viewMode, DiffViewMode.inline);
    expect(find.byKey(const Key('diff-inline-old-1')), findsOneWidget);
    expect(find.byKey(const Key('diff-inline-new-1')), findsOneWidget);
    expect(find.byKey(const Key('diff-inline-old-2')), findsOneWidget);
    expect(find.byKey(const Key('diff-inline-new-2')), findsOneWidget);
    expect(find.text('-'), findsOneWidget);
    expect(find.text('+'), findsOneWidget);
    expect(find.text('OLD'), findsOneWidget);
    expect(find.text('NEW'), findsOneWidget);

    await tester.tap(find.byKey(const Key('diff-view-mode-select')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.widgetWithText(MenuButton, 'Modified content'));
    await tester.pump();
    await tester.pump();
    expect(session.viewMode, DiffViewMode.modifiedContent);
    expect(find.text('outside hunk'), findsOneWidget);
    expect(find.text('last line'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);
  });

  testWidgets('linha longa pode ser alcançada no scroll horizontal', (
    tester,
  ) async {
    final longLine = 'wide line ${List.filled(300, 'x').join()}';
    await tester.pumpWidget(
      host(
        FileDiff(
          path: '/repo/a.txt',
          kind: FileDiffKind.modified,
          hunks: [
            DiffHunk(
              header: '@@ -1 +1 @@',
              lines: [
                DiffLine(
                  kind: DiffLineKind.removed,
                  text: longLine,
                  oldLine: 1,
                ),
                DiffLine(kind: DiffLineKind.added, text: longLine, newLine: 1),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final horizontal = tester
        .widgetList<Scrollbar>(find.byType(Scrollbar))
        .where((bar) => bar.scrollbarOrientation == ScrollbarOrientation.bottom)
        .toList();
    expect(horizontal, hasLength(2));
    final left = horizontal[0].controller!;
    final right = horizontal[1].controller!;
    final halfWidth = (tester.getSize(find.byType(DiffViewer)).width - 1) / 2;
    expect(left.position.viewportDimension, closeTo(halfWidth, 1));
    expect(right.position.viewportDimension, closeTo(halfWidth, 1));
    expect(left.position.maxScrollExtent, greaterThan(0));
    left.jumpTo(120);
    await tester.pump();
    expect(right.offset, closeTo(120, 0.5));
    right.jumpTo(40);
    await tester.pump();
    expect(left.offset, closeTo(40, 0.5));
  });

  testWidgets('lado a lado mantém a rolagem vertical alinhada', (tester) async {
    await tester.pumpWidget(
      host(
        FileDiff(
          path: '/repo/a.txt',
          kind: FileDiffKind.modified,
          hunks: [
            DiffHunk(
              header: '@@ -1,60 +1,60 @@',
              lines: [
                for (var i = 1; i <= 60; i++)
                  DiffLine(
                    kind: DiffLineKind.context,
                    text: 'line $i',
                    oldLine: i,
                    newLine: i,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final panes = tester.widgetList<ListView>(find.byType(ListView)).toList();
    expect(panes, hasLength(2));
    final left = panes[0].controller!;
    final right = panes[1].controller!;
    left.jumpTo(180);
    await tester.pump();
    expect(right.offset, closeTo(180, 0.5));
  });

  testWidgets('arquivo removido não tenta ler conteúdo modificado', (
    tester,
  ) async {
    final session = sessionWith(
      const FileDiff(
        path: '/repo/a.txt',
        kind: FileDiffKind.deleted,
        hunks: [
          DiffHunk(
            header: '@@ -1 +0,0 @@',
            lines: [
              DiffLine(kind: DiffLineKind.removed, text: 'OLD', oldLine: 1),
            ],
          ),
        ],
      ),
    );
    session.setViewMode(DiffViewMode.modifiedContent);
    await tester.pumpWidget(
      hostSession(
        session,
        loadContent: (_) => throw StateError('should not read'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('deleted'), findsOneWidget);
  });

  test('preview mantém modo e ignora leitura antiga', () {
    const oldDiff = FileDiff(
      path: '/repo/old.txt',
      kind: FileDiffKind.modified,
    );
    const newDiff = FileDiff(
      path: '/repo/new.txt',
      kind: FileDiffKind.modified,
    );
    final session = sessionWith(oldDiff);
    session.setViewMode(DiffViewMode.modifiedContent);
    session.startModifiedContentLoad();
    session.replaceDiff(newDiff, '/repo/new.txt');
    session.completeModifiedContentLoad(oldDiff, 'stale');
    expect(session.viewMode, DiffViewMode.modifiedContent);
    expect(session.modifiedContent, isNull);
    session.startModifiedContentLoad();
    session.completeModifiedContentLoad(newDiff, 'fresh');
    expect(session.modifiedContent, 'fresh');
  });
}
