import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../domain/entities/workspace_graph.dart';
import '../../../core/ui/themes/themes.dart';
import '../../../core/ui/widgets/app_tooltip.dart';
import '../../../../i18n/strings.g.dart';

class WorkspaceBoxList extends StatelessWidget {
  const WorkspaceBoxList({
    super.key,
    required this.entries,
    this.selectedBoxId,
    required this.onSelect,
    this.onContextMenu,
    this.boxOrder = const [],
    this.onReorder,
    this.onNewTerminal,
  });

  final List<GraphBox> entries;
  final VoidCallback? onNewTerminal;
  final List<String> boxOrder;
  final ValueChanged<List<String>>? onReorder;
  final String? selectedBoxId;
  final ValueChanged<String> onSelect;
  final void Function(BuildContext, Offset, GraphBox)? onContextMenu;

  @override
  Widget build(BuildContext context) {
    final t = context.t.workspaceView;
    final colors = context.colors;
    final remaining = {for (final box in entries) box.id: box};
    final boxes = [
      for (final id in boxOrder) ?remaining.remove(id),
      ...remaining.values,
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t.terminals,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.label,
                ),
              ),
              AppTooltip(
                message: t.newTerminal,
                child: IconButton.ghost(
                  icon: const Icon(Icons.add, size: 17),
                  onPressed: onNewTerminal,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: boxes.isEmpty
              ? Center(child: Text(t.noBoxes, style: context.typo.body))
              : ReorderableList(
                  itemCount: boxes.length,
                  onReorderItem: (from, to) {
                    final ids = [for (final box in boxes) box.id];
                    ids.insert(to, ids.removeAt(from));
                    onReorder?.call(ids);
                  },
                  itemBuilder: (context, index) {
                    final box = boxes[index];
                    final selected = box.id == selectedBoxId;
                    return Semantics(
                      key: ValueKey('box-row-${box.id}'),
                      selected: selected,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onSecondaryTapUp: (e) =>
                            onContextMenu?.call(context, e.globalPosition, box),
                        child: GestureDetector(
                          supportedDevices: const {
                            PointerDeviceKind.touch,
                            PointerDeviceKind.stylus,
                          },
                          onLongPressStart: (event) => onContextMenu?.call(
                            context,
                            event.globalPosition,
                            box,
                          ),
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              color: selected ? colors.accentSoft : null,
                              border: Border(
                                left: BorderSide(
                                  width: 3,
                                  color: selected
                                      ? colors.accent
                                      : const Color(0x00000000),
                                ),
                                bottom: BorderSide(color: colors.border),
                              ),
                            ),
                            child: Row(
                              children: [
                                if (onReorder != null)
                                  ReorderableDragStartListener(
                                    index: index,
                                    child: MouseRegion(
                                      cursor: SystemMouseCursors.grab,
                                      child: SizedBox(
                                        width: 28,
                                        height: 52,
                                        child: Icon(
                                          Icons.drag_handle,
                                          size: 16,
                                          color: colors.text3,
                                        ),
                                      ),
                                    ),
                                  ),
                                Expanded(
                                  child: Button(
                                    style: const ButtonStyle.ghost(),
                                    onPressed: () => onSelect(box.id),
                                    child: SizedBox(
                                      height: 44,
                                      width: double.infinity,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            box.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: context.typo.body,
                                          ),
                                          if (box.role.isNotEmpty)
                                            Text(
                                              box.role,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.typo.label
                                                  .copyWith(
                                                    color: colors.text3,
                                                  ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
