import 'package:flutter/foundation.dart' show compute;
import '../../../core/ui/themes/themes.dart';
import '../../../core/ui/widgets/hover_tap.dart';
import 'diff_viewer.dart';
import 'diff_document.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import '../../../core/ui/widgets/code_editing_controller.dart';
import '../../data/filesystem/diff_actions.dart';
import '../../data/filesystem/unified_diff_parser.dart';
import '../../domain/entities/file_diff.dart';
import '../session/diff_viewer_session.dart';
import '../viewmodels/cockpit_viewmodel.dart';
import '../viewmodels/review_store.dart';
import 'code_editor.dart';

part 'diff_review_box.dart';

FileDiff _parsePatch((String, String) request) {
  final (path, patch) = request;
  if (patch.isEmpty) return FileDiff.unchanged(path);
  if (unifiedDiffLooksBinary(patch)) return FileDiff.binary(path);
  final (hunks, kind) = parseUnifiedDiff(patch);
  return FileDiff(path: path, hunks: hunks, kind: kind);
}

class DiffTools extends StatefulWidget {
  const DiffTools({
    super.key,
    required this.vm,
    this.reviewStore,
    this.actions,
    required this.session,
    required this.child,
  });
  final ReviewStore? reviewStore;
  final DiffActions? actions;
  final CockpitViewModel vm;
  final DiffViewerSession session;
  final Widget child;
  @override
  State<DiffTools> createState() => DiffToolsState();
}

class DiffToolsState extends State<DiffTools> {
  static DiffToolsState? of(BuildContext context) =>
      context.findAncestorStateOfType<DiffToolsState>();
  DiffViewerSession get s => widget.session;
  late final root =
      s.repoRoot ??
      widget.vm.rootContaining(s.projectId, s.path) ??
      p.dirname(s.path);
  late final file = p.relative(s.path, from: root);
  late final git =
      widget.actions ??
      DiffActions(
        root,
        file,
        remote: local ? null : () => widget.vm.diffGit(s.projectId),
      );
  late final store = widget.reviewStore ?? ReviewStore.of(s.projectId);
  String mode = 'HEAD', raw = '';
  String? error;
  bool busy = false;
  DiffDocument? document;
  final focus = FocusNode(), originalFocus = FocusNode();
  final leftScroll = ScrollController(), rightScroll = ScrollController();
  late final left = CodeEditingController(
    language: p.extension(file).replaceFirst('.', ''),
  );
  bool syncing = false;
  void sync(ScrollController from, ScrollController to) {
    if (syncing ||
        !from.hasClients ||
        !to.hasClients ||
        !to.position.hasContentDimensions) {
      return;
    }
    final target = from.offset.clamp(0.0, to.position.maxScrollExtent);
    if ((to.offset - target).abs() < .5) return;
    syncing = true;
    try {
      to.jumpTo(target);
    } finally {
      syncing = false;
    }
  }

  @override
  void dispose() {
    if (s.saveDraft == save) s.saveDraft = null;
    store.removeListener(indexNotes);
    drag.dispose();
    anchor.dispose();
    draft.dispose();
    position.dispose();
    focus.dispose();
    originalFocus.dispose();
    document?.dispose();
    left.dispose();
    leftScroll.dispose();
    rightScroll.dispose();
    super.dispose();
  }

  void changed() {
    final doc = document!;
    if (editing && draft.text.isEmpty && !autoFocus) dismissReview();
    if (left.text != doc.left) left.text = doc.left;
    s.markDirty(doc.dirty);
    setState(() {});
  }

  Future<bool> save() async {
    if (busy) return false;
    final doc = document;
    if (doc == null || !doc.dirty) return true;
    await run(() async {
      final text = doc.source;
      await widget.vm.saveDiffText(s, doc.saved, text);
      if (!mounted) return;
      doc.saved = text;
      s.markDirty(doc.dirty);
      if (doc.dirty) return;
      await refresh('Changes', afterSave: true);
      await store.loaded;
      if (mounted) store.reanchor(root, file, text);
    });
    return mounted && error == null && !s.dirty;
  }

  KeyEventResult shortcuts(KeyEvent e) {
    final kb = HardwareKeyboard.instance;
    if (e is KeyUpEvent || !(kb.isControlPressed || kb.isMetaPressed)) {
      return KeyEventResult.ignored;
    }
    if (e.logicalKey == LogicalKeyboardKey.keyS) {
      save();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.keyZ ||
        e.logicalKey == LogicalKeyboardKey.keyY) {
      if (!busy) {
        document?.undo(
          kb.isShiftPressed || e.logicalKey == LogicalKeyboardKey.keyY,
        );
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  int? revealRow;
  int revealTick = 0;
  void openNote(ReviewNote note, {bool edit = false}) {
    final path = p.join(note['root'] as String, note['file'] as String);
    final doc = document;
    if (path != s.path) {
      dismissReview();
      widget.vm.openDiff(path, isPreview: false);
      return;
    }
    if (!belongs(note)) {
      setState(() => error = 'This comment refers to an earlier revision.');
      return;
    }
    if (doc == null) {
      showReview(note, edit: edit);
      return;
    }
    if (s.viewMode != DiffViewMode.inline) selectMode(DiffViewMode.inline);
    final index = doc.rows.indexWhere(
      (r) => (note['side'] == 'old' ? r.old : r.current) == note['startLine'],
    );
    if (index < 0) {
      setState(() => error = 'This comment refers to an earlier revision.');
      return;
    }
    setState(() {
      revealRow = index + 1;
      revealTick++;
    });
    showReview(note, edit: edit);
  }

  void selectMode(DiffViewMode next) {
    if (busy) return;
    if (next != DiffViewMode.inline) dismissReview();
    document?.switchMode(next);
    s.setViewMode(next);
    changed();
  }

  Future<void> applyBlock(EditBlock b, String op) async {
    if (busy ||
        s.dirty ||
        s.viewMode != DiffViewMode.sideBySide ||
        mode != 'Changes') {
      return;
    }
    await run(() async {
      if (op == 'revert' &&
          await dialog<bool>(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Revert this change in ${p.basename(file)}?'),
                    Wrap(
                      children: [
                        action('Cancel', () => close()),
                        action('Revert Changes', () => close(true)),
                      ],
                    ),
                  ],
                ),
              ) !=
              true) {
        return;
      }
      if (!mounted) return;
      final line = b.added > 0
          ? DiffLine(
              kind: DiffLineKind.added,
              text: '',
              newLine: b.newStart + 1,
            )
          : DiffLine(
              kind: DiffLineKind.removed,
              text: '',
              oldLine: b.oldStart + 1,
            );
      await git.apply(
        raw,
        op,
        line,
        line.newLine ?? line.oldLine!,
        block: true,
      );
      if (!mounted) return;
      await refresh('Changes');
      if (mounted) await widget.vm.refreshGitProject(s.projectId);
    });
  }

  final stagedStarts = <DiffLine>{};
  Widget unstageControl(DiffLine line) => Tooltip(
    message: 'Unstage Changes',
    child: HoverTap(
      onTap: () => run(() async {
        if (mode != 'Staged' || s.viewMode != DiffViewMode.sideBySide) return;
        await git.apply(
          raw,
          'unstage',
          line,
          (line.oldLine ?? line.newLine)!,
          block: true,
        );
        if (!mounted) return;
        await refresh('Staged');
        if (mounted) await widget.vm.refreshGitProject(s.projectId);
      }),
      child: Icon(Icons.remove, size: 15, color: context.colors.text2),
    ),
  );
  Widget blockActions(EditBlock b) {
    final c = context.colors;
    Widget control(String label, String op, IconData icon) => Tooltip(
      message: label,
      child: HoverTap(
        onTap: busy ? null : () => applyBlock(b, op),
        child: Icon(icon, size: 15, color: c.text2),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        control('Revert Changes', 'revert', Icons.arrow_forward),
        const SizedBox(width: 4),
        control('Stage Changes', 'stage', Icons.add),
      ],
    );
  }

  Widget editorSide(DiffDocument doc, bool original) {
    final c = context.colors;
    final inline = s.viewMode == DiffViewMode.inline;
    final split = s.viewMode == DiffViewMode.sideBySide;
    final numberStyle = context.typo.mono.copyWith(
      color: c.text4,
      fontSize: 11,
    );
    final actions =
        split &&
        !original &&
        mode == 'Changes' &&
        !s.dirty &&
        raw.isNotEmpty &&
        s.diff.kind == FileDiffKind.modified;
    Widget number(int? value) => SizedBox(
      width: 38,
      child: Text(
        value?.toString() ?? '',
        textAlign: TextAlign.end,
        maxLines: 1,
        style: numberStyle,
      ),
    );
    return CodeEditor(
      key: ValueKey(original),
      controller: original ? left : doc,
      focusNode: original ? originalFocus : focus,
      filePath: s.path,
      readOnly: original || busy,
      revealLine: original ? null : revealRow,
      revealTick: revealTick,
      revealSelect: false,
      diffScroll: original ? leftScroll : rightScroll,
      diffInitialLine: original ? null : doc.savedBlocks.firstOrNull?.newStart,
      diffKey: original ? null : shortcuts,
      diffGutterWidth: inline
          ? 112
          : original
          ? 48
          : split
          ? 88
          : 48,
      diffTint: (i) {
        if (i >= doc.rows.length) return null;
        final row = doc.rows[i];
        if (row.block == null) return null;
        if (split && (original ? row.old : row.current) == null) {
          return c.panel3.withValues(alpha: .55);
        }
        return (original || row.current == null ? c.gitDeleted : c.gitStaged)
            .withValues(alpha: .14);
      },
      diffGutter: (i) {
        if (i >= doc.rows.length) return const SizedBox.shrink();
        final row = doc.rows[i];
        final block = row.block;
        final old = row.current == null;
        final first =
            block != null && (i == 0 || doc.rows[i - 1].block != block);
        final numbers = Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (split && !original && first && actions) blockActions(block),
            if (inline) number(row.old),
            number(original ? row.old : row.current),
            SizedBox(
              width: inline ? 14 : 6,
              child: inline && block != null
                  ? Text(
                      old ? '−' : '+',
                      textAlign: TextAlign.center,
                      style: numberStyle.copyWith(
                        color: old ? c.gitDeleted : c.gitStaged,
                      ),
                    )
                  : null,
            ),
          ],
        );
        if (!inline) return numbers;
        final line = DiffLine(
          kind: old
              ? DiffLineKind.removed
              : block == null
              ? DiffLineKind.context
              : DiffLineKind.added,
          text: old ? doc.baseline[row.old! - 1] : doc.lines[row.current! - 1],
          oldLine: row.old,
          newLine: row.current,
        );
        return button(line, old, numbers: numbers);
      },
    );
  }

  Widget editor(DiffDocument doc) {
    final split = s.viewMode == DiffViewMode.sideBySide;
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              if (split) ...[
                Expanded(
                  key: const ValueKey('original'),
                  child: editorSide(doc, true),
                ),
                Container(width: 1, color: context.colors.border),
              ],
              Expanded(
                key: const ValueKey('working'),
                child: editorSide(doc, false),
              ),
            ],
          ),
        ),
        DiffFooter(
          path: file,
          fileName: p.basename(file),
          mode: s.viewMode,
          onSelect: selectMode,
        ),
      ],
    );
  }

  final reviewed = <(String, int)>{};
  final marked = <(String, int)>{};
  int pending = 0;
  bool belongs(ReviewNote n) =>
      n['root'] == root &&
      n['file'] == file &&
      n['outdated'] != true &&
      (s.commitHash == null
          ? const ['HEAD', 'Changes', 'Staged'].contains(n['revision'])
          : n['revision'] == s.commitHash);
  void indexNotes() {
    marked.clear();
    reviewed.clear();
    pending = 0;
    for (final n in store.notes) {
      if (n['status'] != 'open') continue;
      pending++;
      if (belongs(n)) {
        final side = n['side'] as String;
        final first = n['startLine'] as int;
        marked.add((side, first));
        for (int line = first; line <= (n['endLine'] as int); line++) {
          reviewed.add((side, line));
        }
      }
    }
  }

  bool get local => !widget.vm.diffRemote(s.projectId);
  @override
  void initState() {
    super.initState();
    leftScroll.addListener(() => sync(leftScroll, rightScroll));
    rightScroll.addListener(() => sync(rightScroll, leftScroll));
    s.saveDraft = save;
    if (s.commitHash == null &&
        s.diff.kind != FileDiffKind.binary &&
        s.diff.kind != FileDiffKind.error) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) run(() => refresh('Changes', initial: true));
      });
    }
    indexNotes();
    store.addListener(indexNotes);
    store.loaded.catchError((Object e) {
      if (mounted) setState(() => error = '$e');
    });
  }

  Future<void> run(Future<void> Function() fn) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> refresh(
    String target, {
    bool initial = false,
    bool afterSave = false,
  }) async {
    final path = s.path;
    if (s.dirty) return;
    final patch = target == 'HEAD' ? '' : await git.read(target == 'Staged');
    if (!mounted || s.path != path) return;
    if (initial && patch.isEmpty) target = 'HEAD';
    final diff = target == 'HEAD'
        ? (initial ? s.diff : await widget.vm.reloadDiff(s, root))
        : patch.length > 65536
        ? await compute(_parsePatch, (path, patch))
        : _parsePatch((path, patch));
    if (!mounted || s.path != path) return;
    final previous = document;
    DiffDocument? next;
    if (target != 'Staged' &&
        diff.kind != FileDiffKind.deleted &&
        diff.kind != FileDiffKind.binary &&
        diff.kind != FileDiffKind.error) {
      final content = afterSave
          ? previous!.source
          : await widget.vm.loadModifiedDiffContent(s);
      if (!mounted || s.path != path) return;
      final sel = previous?.realSelection;
      next = DiffDocument(
        content: content,
        diff: diff,
        mode: s.viewMode,
        language: left.language,
        changed: changed,
      );
      if (sel != null && sel.end <= content.length) {
        next.inheritHistory(previous!);
        next.project(sel);
      }
      left.text = next.left;
    }
    document = next;
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        previous.dispose();
      });
    }
    mode = target;
    raw = patch;
    s.replaceDiff(diff, path);
    stagedStarts.clear();
    if (target == 'Staged') {
      for (final h in diff.hunks) {
        bool first = true;
        for (final line in h.lines) {
          if (first && line.kind != DiffLineKind.context) {
            stagedStarts.add(line);
          }
          first = line.kind == DiffLineKind.context;
        }
      }
      s.setViewMode(DiffViewMode.sideBySide, remember: false);
    }
  }

  Widget chip(
    String label,
    VoidCallback? tap, {
    bool active = false,
    IconData? icon,
  }) {
    final c = context.colors;
    final ink = active ? c.accentText : c.text2;
    return HoverTap(
      onTap: tap,
      color: active ? c.accentSoft : null,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      borderRadius: BorderRadius.circular(5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: ink),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            maxLines: 1,
            style: context.typo.label.copyWith(fontSize: 12, color: ink),
          ),
        ],
      ),
    );
  }

  Widget toolbar() {
    final c = context.colors;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: c.panel,
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (s.viewMode == DiffViewMode.inline)
                    Text(
                      mode == 'Changes'
                          ? 'Index → Working Tree'
                          : mode == 'Staged'
                          ? 'HEAD → Index'
                          : s.commitHash ?? 'HEAD → Working Tree',
                      style: context.typo.label.copyWith(color: c.text3),
                    )
                  else if (s.commitHash == null)
                    for (final name in ['HEAD', 'Changes', 'Staged'])
                      chip(
                        name == 'HEAD'
                            ? 'All changes'
                            : name == 'Changes'
                            ? 'Unstaged'
                            : name,
                        busy || s.dirty ? null : () => run(() => refresh(name)),
                        active: mode == name,
                      ),
                  if (busy)
                    const SizedBox.square(
                      dimension: 12,
                      child: Icon(Icons.hourglass_empty, size: 12),
                    ),
                ],
              ),
            ),
          ),
          if (s.dirty)
            chip(
              'Save',
              busy ? null : save,
              icon: Icons.save_outlined,
              active: true,
            ),
          if (s.viewMode == DiffViewMode.inline)
            ListenableBuilder(
              listenable: store,
              builder: (_, _) => chip(
                'Review · $pending',
                reviews,
                icon: Icons.chat_bubble_outline,
                active: pending > 0,
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: s,
    builder: (_, _) => Column(
      children: [
        toolbar(),
        if (error case final String message)
          DiffErrorBar(
            message: message,
            onDismiss: () => setState(() => error = null),
          ),
        Expanded(
          child: reviewSurface(
            document == null ? widget.child : editor(document!),
          ),
        ),
      ],
    ),
  );
  Future<T?> dialog<T>(Widget body, {bool scroll = true}) => showDialog<T>(
    context: context,
    barrierDismissible: false,
    builder: (_) => Theme(
      data: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: context.colors.accent,
          brightness: context.colors.panel.computeLuminance() < 0.4
              ? Brightness.dark
              : Brightness.light,
        ),
      ),
      child: Dialog(
        backgroundColor: context.colors.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: context.colors.border),
        ),
        insetPadding: const EdgeInsets.all(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: scroll ? SingleChildScrollView(child: body) : body,
        ),
      ),
    ),
  );
  void close([Object? result]) =>
      Navigator.of(context, rootNavigator: true).pop(result);
  Widget action(String label, VoidCallback fn) =>
      TextButton(onPressed: fn, child: Text(label));

  final drag = ValueNotifier<(bool, int, int)?>(null);
  Widget button(DiffLine l, bool old, {Widget? numbers}) {
    final line = (old ? l.oldLine : l.newLine)!;
    final child = _button(l, old, numbers);

    return DragTarget<(DiffToolsState, bool, int, DiffLine)>(
      onWillAcceptWithDetails: (d) => d.data.$1 == this && d.data.$2 == old,
      onMove: (d) {
        if (d.data.$1 == this && d.data.$2 == old) {
          drag.value = (old, d.data.$3, line);
        }
      },
      onAcceptWithDetails: (d) {
        final start = d.data.$3;
        drag.value = null;
        options(
          old,
          start <= line ? start : line,
          start <= line ? line : start,
        );
      },
      builder: (_, _, _) => Draggable<(DiffToolsState, bool, int, DiffLine)>(
        axis: Axis.vertical,
        data: (this, old, line, l),
        onDragEnd: (_) {
          if (mounted) drag.value = null;
        },
        feedback: const Icon(Icons.add, color: Colors.blue, size: 14),
        child: ValueListenableBuilder(
          valueListenable: drag,
          builder: (_, r, _) => ColoredBox(
            color:
                r != null && r.$1 == old && (line - r.$2) * (line - r.$3) <= 0
                ? context.colors.accentSoft
                : Colors.transparent,
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _button(DiffLine l, bool old, Widget? numbers) {
    final line = (old ? l.oldLine : l.newLine)!;
    final side = old ? 'old' : 'new';
    return ListenableBuilder(
      listenable: Listenable.merge([store, anchor]),
      builder: (_, _) {
        final range = anchor.value;
        final active =
            range != null &&
            range.$1 == side &&
            line >= range.$2 &&
            line <= range.$3;
        final hasNote = marked.contains((side, line));
        return KeyedSubtree(
          key: !active
              ? null
              : line == range.$3
              ? lineKey
              : line == range.$2
              ? startKey
              : null,
          child: _LineButton(
            numbers: numbers,
            reviewed: active || reviewed.contains((side, line)),
            hasNote: hasNote,
            onNote: () {
              if (hasNote) {
                final n = store.notes.lastWhere(
                  (n) =>
                      belongs(n) &&
                      n['status'] == 'open' &&
                      n['side'] == side &&
                      n['startLine'] == line,
                );
                showReview(n);
              } else {
                options(old, line, line);
              }
            },
          ),
        );
      },
    );
  }

  void options(bool old, int line, int last, {bool autofocus = true}) {
    if (s.viewMode != DiffViewMode.inline) return;
    s.pin();

    final doc = document;
    final source = old ? doc?.baseline : doc?.lines;
    final snippet = source != null
        ? source.sublist(line - 1, last)
        : [
            for (final h in s.diff.hunks)
              for (final row in h.lines)
                if ((old ? row.oldLine : row.newLine) case final int n
                    when n >= line && n <= last)
                  row.text,
          ];
    if (snippet.length != last - line + 1) {
      setState(() => error = 'Select a continuous visible range');
      return;
    }
    showReview(
      {
        'file': file,
        'root': root,
        'startLine': line,
        'endLine': last,
        'side': old ? 'old' : 'new',
        'revision': s.commitHash ?? mode,
        'snippet': snippet.join('\n'),
        'outdated': false,
        if (source != null) ...{
          'before': source
              .sublist((line - 4).clamp(0, line - 1), line - 1)
              .join('\n'),
          'after': source.skip(last).take(3).join('\n'),
          'unsaved': s.dirty,
        },
      },
      edit: true,
      autofocus: autofocus,
    );
  }

  final surfaceKey = GlobalKey(), lineKey = GlobalKey(), startKey = GlobalKey();
  final anchor = ValueNotifier<(String, int, int)?>(null);
  final position = ValueNotifier<Rect?>(null);
  final draft = TextEditingController();
  ReviewNote? current;
  bool editing = false, listing = false, autoFocus = false;
  bool measuring = false;

  void measure() {
    if (measuring || anchor.value == null) return;
    measuring = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      measuring = false;
      if (!mounted || anchor.value == null) return;
      final area = surfaceKey.currentContext?.findRenderObject() as RenderBox?;
      Rect? bounds(GlobalKey key) {
        final line = key.currentContext?.findRenderObject() as RenderBox?;
        if (area == null || line == null || !line.attached || !line.hasSize) {
          return null;
        }
        return line.localToGlobal(Offset.zero, ancestor: area) & line.size;
      }

      final first = bounds(startKey), last = bounds(lineKey);
      position.value = first != null && last != null
          ? first.expandToInclude(last)
          : last ?? first;
    });
  }

  void dismissReview() {
    anchor.value = null;
    position.value = null;
    setState(() {
      current = null;
      listing = editing = false;
    });
  }

  void reviews() {
    if (listing) {
      dismissReview();
      return;
    }
    dismissReview();
    setState(() => listing = true);
  }

  void showReview(ReviewNote n, {bool edit = false, bool autofocus = true}) {
    s.pin();
    if (editing &&
        draft.text.isNotEmpty &&
        edit &&
        current?['id'] == n['id'] &&
        anchor.value == (n['side'], n['startLine'], n['endLine'])) {
      return;
    }
    if (edit) draft.text = n['comment'] as String? ?? '';
    setState(() {
      current = n;
      listing = false;
      editing = edit;
      autoFocus = autofocus;
    });
    anchor.value = (
      n['side'] as String,
      n['startLine'] as int,
      n['endLine'] as int,
    );
    measure();
  }

  Future<void> submitReview() async {
    final n = current;
    final body = draft.text.trim();
    if (n == null || body.isEmpty) return;
    try {
      await store.loaded;
      if (!mounted || current != n || !editing) return;
      final latest = n['id'] == null
          ? n
          : store.notes.where((item) => item['id'] == n['id']).firstOrNull;
      if (latest == null) {
        dismissReview();
        return;
      }
      store.put({...latest, 'comment': body});
      showReview(store.notes.last);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  void selectedCode() {
    final doc = document;
    if (doc == null ||
        s.viewMode != DiffViewMode.inline ||
        editing && draft.text.isNotEmpty) {
      return;
    }
    final sel = doc.selection;
    if (!sel.isValid || sel.isCollapsed) {
      if (current != null) dismissReview();
      return;
    }
    final first = doc.rowAt(sel.start), last = doc.rowAt(sel.end - 1);
    final old = doc.rows[first].current == null;
    int? number(EditorRow r) => old ? r.old : r.current;
    final start = number(doc.rows[first])!;
    final end = number(doc.rows[last]);
    if (end == null || (old && end - start != last - first)) return;
    options(old, start, end, autofocus: false);
  }

  Widget reviewSurface(Widget child) {
    final inline = s.viewMode == DiffViewMode.inline;
    if (inline) measure();
    return NotificationListener<ScrollNotification>(
      onNotification: (event) {
        measure();
        return false;
      },
      child: Stack(
        key: surfaceKey,
        fit: StackFit.expand,
        children: [
          Listener(
            onPointerUp: (event) {
              final height = surfaceKey.currentContext?.size?.height;
              if (height == null || event.localPosition.dy >= height - 34) {
                return;
              }
              if (!inline || event.localPosition.dx < 112 || document == null) {
                return;
              }
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) selectedCode();
              });
              WidgetsBinding.instance.scheduleFrame();
            },
            child: child,
          ),
          if (inline && (listing || current != null))
            Positioned.fill(
              bottom: 34,
              child: ValueListenableBuilder(
                valueListenable: position,
                child: _ReviewBox(tools: this),
                builder: (_, rect, box) => LayoutBuilder(
                  builder: (_, bounds) {
                    final hidden =
                        !listing &&
                        (rect == null ||
                            rect.bottom < 0 ||
                            rect.top > bounds.maxHeight);
                    return Offstage(
                      offstage: hidden,
                      child: CustomSingleChildLayout(
                        delegate: _ReviewPosition(listing ? null : rect),
                        child: ExcludeFocus(
                          excluding: hidden && rect != null,
                          child: box!,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class DiffErrorBar extends StatelessWidget {
  const DiffErrorBar({
    super.key,
    required this.message,
    required this.onDismiss,
  });
  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final summary = message
        .substring(0, message.length.clamp(0, 240))
        .replaceAll(RegExp(r'\s+'), ' ');
    return Container(
      height: 30,
      color: c.error.withValues(alpha: .09),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 15, color: c.error),
          const SizedBox(width: 6),
          Expanded(
            child: HoverTap(
              onTap: () => showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Diff details'),
                  content: SizedBox(
                    width: 520,
                    child: SingleChildScrollView(
                      child: SelectableText(message),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              ),
              child: Text(
                summary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typo.label.copyWith(color: c.error),
              ),
            ),
          ),
          HoverTap(
            onTap: onDismiss,
            child: Icon(Icons.close, size: 16, color: c.text2),
          ),
        ],
      ),
    );
  }
}

class _LineButton extends StatefulWidget {
  const _LineButton({
    required this.hasNote,
    required this.reviewed,
    this.numbers,
    required this.onNote,
  });
  final bool hasNote, reviewed;
  final Widget? numbers;
  final VoidCallback onNote;
  @override
  State<_LineButton> createState() => _LineButtonState();
}

class _LineButtonState extends State<_LineButton> {
  bool hover = false;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onNote,
        child: Container(
          width: widget.numbers == null ? 18 : null,
          decoration: BoxDecoration(
            color: widget.reviewed ? c.accentSoft : null,
            border: widget.reviewed
                ? Border(left: BorderSide(width: 2, color: c.accent))
                : null,
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              if (widget.numbers != null) widget.numbers!,
              if (hover || widget.hasNote)
                Icon(
                  widget.hasNote ? Icons.chat_bubble : Icons.add_box,
                  size: 16,
                  color: c.accent,
                )
              else
                const SizedBox.square(dimension: 16),
            ],
          ),
        ),
      ),
    );
  }
}
