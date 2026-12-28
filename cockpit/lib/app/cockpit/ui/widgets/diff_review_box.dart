part of 'diff_tools.dart';

/// Keep the selected row visible even near the bottom of a small pane.
class _ReviewPosition extends SingleChildLayoutDelegate {
  const _ReviewPosition(this.line);
  final Rect? line;

  Rect? target(double height) {
    final rect = line;
    if (rect == null) return null;
    if (rect.top >= 138 || height - rect.bottom >= 138) return rect;
    // Long selections may fill the viewport. Keep their last line visible.
    return Rect.fromLTRB(rect.left, rect.bottom - 20, rect.right, rect.bottom);
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final width = (constraints.maxWidth - 16).clamp(0.0, 440.0);
    final height = constraints.maxHeight;
    final rect = target(height);
    final available = rect == null
        ? height - 16
        : (height - rect.bottom - 12).clamp(0.0, height) > rect.top - 12
        ? height - rect.bottom - 12
        : rect.top - 12;
    return BoxConstraints.tightFor(
      width: width,
    ).copyWith(maxHeight: available.clamp(0.0, height));
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final right = (size.width - childSize.width - 8).clamp(0.0, size.width);
    final rect = target(size.height);
    if (rect == null) return Offset(right, 8);
    final top = rect.bottom + childSize.height + 12 <= size.height
        ? rect.bottom + 4
        : rect.top - childSize.height - 4;
    return Offset(
      rect.right.clamp(0.0, right),
      top.clamp(0.0, size.height - childSize.height),
    );
  }

  @override
  bool shouldRelayout(_ReviewPosition oldDelegate) => line != oldDelegate.line;
}

class _ReviewBox extends StatelessWidget {
  const _ReviewBox({required this.tools});
  final DiffToolsState tools;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final n = tools.current;
    void cancel() {
      if (tools.editing && n?['id'] != null) {
        tools.showReview(n!);
      } else {
        tools.dismissReview();
      }
    }

    final title = n == null
        ? 'Review'
        : "${p.basename(n['file'] as String)}  ·  ${range(n)}";
    return Theme(
      data: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: c.accent,
          brightness: context.colors.panel.computeLuminance() < .4
              ? Brightness.dark
              : Brightness.light,
        ),
        visualDensity: VisualDensity.compact,
      ),
      child: Material(
        key: const Key('diff-review-box'),
        color: c.panel,
        elevation: 5,
        shadowColor: Colors.black54,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: c.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): cancel,
            if (tools.editing) ...{
              const SingleActivator(LogicalKeyboardKey.enter, control: true):
                  tools.submitReview,
              const SingleActivator(LogicalKeyboardKey.enter, meta: true):
                  tools.submitReview,
            },
          },
          child: SingleChildScrollView(
            key: ValueKey((tools.editing, n?['id'], n?['startLine'])),
            primary: false,
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.chat_bubble_outline, size: 14, color: c.accent),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        title,
                        style: context.typo.label.copyWith(color: c.text2),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      icon: Icon(Icons.close, size: 15, color: c.text2),
                      constraints: const BoxConstraints.tightFor(
                        width: 28,
                        height: 28,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: cancel,
                    ),
                  ],
                ),
                if (tools.editing) ...[
                  TextField(
                    key: const Key('diff-review-input'),
                    controller: tools.draft,
                    autofocus: tools.autoFocus,
                    minLines: 2,
                    maxLines: 5,
                    style: context.typo.body.copyWith(color: c.text),
                    cursorColor: c.accent,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: c.bg,
                      hintText: 'Add instructions for the agent…',
                      hintStyle: context.typo.body.copyWith(color: c.text3),
                      border: const OutlineInputBorder(),
                      contentPadding: const EdgeInsets.all(8),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    children: [
                      tools.action('Cancel', cancel),
                      ValueListenableBuilder(
                        valueListenable: tools.draft,
                        builder: (_, v, _) => FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: c.accent,
                            foregroundColor: c.bg,
                          ),
                          onPressed: v.text.trim().isEmpty
                              ? null
                              : tools.submitReview,
                          child: Text(
                            n?['id'] == null ? 'Add comment' : 'Save changes',
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else
                  ListenableBuilder(
                    listenable: tools.store,
                    builder: (_, _) {
                      final items = tools.store.notes.reversed
                          .where(
                            (item) =>
                                n == null ||
                                (tools.belongs(item) &&
                                    item['side'] == n['side'] &&
                                    item['startLine'] == n['startLine']),
                          )
                          .toList();
                      if (items.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Select code or drag in the margin to add a comment.',
                            style: context.typo.body.copyWith(color: c.text2),
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item in items) ...[
                            Divider(height: 8, color: c.border),
                            if (n == null)
                              TextButton(
                                style: TextButton.styleFrom(
                                  alignment: Alignment.centerLeft,
                                  padding: EdgeInsets.zero,
                                ),
                                onPressed: () => tools.openNote(item),
                                child: Text(
                                  "${item['file']} · ${range(item)}",
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            SelectableText(
                              item['comment'] as String,
                              style: context.typo.body.copyWith(color: c.text),
                            ),
                            Wrap(
                              alignment: WrapAlignment.end,
                              children: [
                                if (tools.belongs(item))
                                  tools.action(
                                    'Edit',
                                    () => n == null
                                        ? tools.openNote(item, edit: true)
                                        : tools.showReview(item, edit: true),
                                  ),
                                tools.action(
                                  item['status'] == 'open'
                                      ? 'Resolve'
                                      : 'Reopen',
                                  () {
                                    tools.store.put({
                                      ...item,
                                      'status': item['status'] == 'open'
                                          ? 'resolved'
                                          : 'open',
                                    });
                                  },
                                ),
                                tools.action('Delete', () {
                                  tools.store.put(item, delete: true);
                                  if (n != null && items.length == 1) {
                                    tools.dismissReview();
                                  }
                                }),
                              ],
                            ),
                          ],
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String range(ReviewNote n) => n['startLine'] == n['endLine']
      ? "L${n['startLine']}"
      : "L${n['startLine']}–${n['endLine']}";
}
