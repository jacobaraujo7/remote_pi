import 'dart:async';

import '../../../core/domain/result.dart';
import '../../../core/ui/widgets/app_menu.dart';
import '../../../core/ui/widgets/app_tooltip.dart';
import '../../../core/ui/widgets/hover_tap.dart';
import '../services/orchestration_live_sessions.dart';

import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:path/path.dart' as path;

import '../../domain/entities/workspace_graph.dart';
import '../session/orchestration_session.dart';
import '../states/pane_node.dart';
import 'orchestration_document_area.dart';
import 'pane_divider.dart';
import '../../../core/ui/themes/themes.dart';
import '../../../../i18n/strings.g.dart';
import 'workspace_box_list.dart';
import 'workspace_box_inspector.dart';

/// A list and the selected terminal share a resizable split.
class OrchestrationView extends StatefulWidget {
  const OrchestrationView({
    super.key,
    required this.session,
    required this.active,
    this.focused = false,
    this.displayPath,
  });
  final OrchestrationSession session;
  final bool active;
  final bool focused;

  /// Path shown in the footer (relative to the workspace when inside it).
  final String? displayPath;
  @override
  State<OrchestrationView> createState() => _OrchestrationViewState();
}

class _OrchestrationViewState extends State<OrchestrationView> {
  bool _dialogOpen = false;
  OrchestrationLiveSessions? _live;
  OrchestrationLiveSessions get _liveSessions {
    return _live ??= OrchestrationLiveSessions(
      sources: widget.active ? [widget.session.context] : const [],
      sessionState: () => widget.active
          ? [
              for (final t in widget.session.terminals.sessions.values)
                (t.id, t.displayTitle),
            ]
          : const [],
      schedule: (callback) =>
          WidgetsBinding.instance.scheduleFrameCallback((_) => callback()),
      sessions: () =>
          widget.active ? widget.session.terminals.sessions.values : const [],
    );
  }

  @override
  void didUpdateWidget(covariant OrchestrationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session ||
        oldWidget.active != widget.active ||
        oldWidget.focused != widget.focused) {
      _schedulePresentationActivity();
    }
    if (oldWidget.session != widget.session ||
        oldWidget.active != widget.active) {
      _live?.dispose();
      _live = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _schedulePresentationActivity();
  }

  void _schedulePresentationActivity() {
    final session = widget.session;
    // setActive notifies the context. During build that would dirty an
    // already-built ListenableBuilder in the same frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.session != session) return;
      session.setPresentationActive(
        widget.active && widget.focused,
        visible: widget.active,
      );
    });
  }

  @override
  void dispose() {
    _live?.dispose();
    super.dispose();
  }

  Future<void> _newTerminal() async {
    final session = widget.session;
    final result = await session.context.newTerminal();
    if (!mounted || widget.session != session || session.disposed) return;
    if (result case Failure(:final error)) {
      session.controller.reportError(error);
    }
  }

  /// The configuration is a centered dialog; `inspectorOpen` in the
  /// presentation is the request, consumed here exactly once.
  void _maybeOpenDialog(GraphBox selected) {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final vm = widget.session.context;
    final session = widget.session;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _dialogOpen = false;
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => ListenableBuilder(
          listenable: vm,
          builder: (dialogContext, _) {
            final box =
                vm.graphBoxes.where((b) => b.id == selected.id).firstOrNull ??
                selected;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 560,
                  maxHeight: 720,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: dialogContext.colors.border),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: WorkspaceBoxInspector(
                        key: ValueKey('inspector-${session.path}-${box.id}'),
                        title: box.title,
                        name: vm.manualTitle(box.id) ?? '',
                        role: box.role,
                        onSave: (name, role) =>
                            vm.configureBox(box.id, title: name, role: role),
                        onClose: () => Navigator.of(dialogContext).pop(),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
      _dialogOpen = false;
      if (!vm.disposed) vm.closeInspector();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.session.context;
    return ListenableBuilder(
      listenable: _liveSessions,
      builder: (context, _) {
        final controller = widget.session.controller;
        controller.startPolling();
        final tr = context.t.orchestration;
        final state = vm.presentation;
        final selected = vm.selectedWorkspaceBox;
        if (state.inspectorOpen && selected != null) _maybeOpenDialog(selected);
        final open = selected != null;
        return Column(
          children: [
            if (controller.busy) const LinearProgressIndicator(),
            if (controller.error != null || controller.dirty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                color: context.colors.panel,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        controller.error ?? tr.savePending,
                        style: context.typo.label.copyWith(
                          color: context.colors.warn,
                        ),
                      ),
                    ),
                    OutlineButton(
                      onPressed: () => controller.load(),
                      child: Text(tr.reload),
                    ),
                  ],
                ),
              ),
            for (final removed in controller.pendingRemovals.values)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      '${removed.box.title}: ${tr.removed}',
                      style: context.typo.label,
                    ),
                    OutlineButton(
                      onPressed: () => controller.resolveRemoval(
                        removed.box.id,
                        close: true,
                      ),
                      child: Text(tr.closeTerminal),
                    ),
                    OutlineButton(
                      onPressed: () => controller.resolveRemoval(
                        removed.box.id,
                        close: false,
                      ),
                      child: Text(tr.restoreDefinition),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final overview = WorkspaceBoxList(
                    key: ValueKey('boxes-${widget.session.id}'),
                    entries: vm.graphBoxes,
                    boxOrder: state.boxOrder,
                    selectedBoxId: selected?.id,
                    onReorder: (order) => vm.updatePresentation(
                      vm.presentation.copyWith(boxOrder: order),
                    ),
                    onSelect: vm.openBoxInTerminals,
                    onContextMenu: _showBoxMenu,
                    onNewTerminal:
                        controller.busy || vm.selectedRemoteDisconnected
                        ? null
                        : _newTerminal,
                  );
                  const dividerSize = 6.0;
                  final beside = state.terminalBesideOverview;
                  final extent = beside
                      ? constraints.maxWidth
                      : constraints.maxHeight;
                  final available = (extent - dividerSize).clamp(
                    0.0,
                    double.infinity,
                  );
                  final terminalFraction = beside
                      ? state.sideTerminalFraction
                      : state.boxesTerminalFraction;
                  final terminalExtent = available * terminalFraction;
                  return IgnorePointer(
                    // A pending save must not block navigation or PTY input.
                    ignoring: controller.busy && controller.document == null,
                    child: Flex(
                      direction: beside ? Axis.horizontal : Axis.vertical,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Listener(
                            behavior: HitTestBehavior.translucent,
                            onPointerDown: (_) =>
                                widget.session.terminals.releaseKeyboard(),
                            child: overview,
                          ),
                        ),
                        if (open) ...[
                          SizedBox(
                            width: beside ? dividerSize : null,
                            height: beside ? null : dividerSize,
                            child: PaneDivider(
                              dir: beside
                                  ? SplitDir.vertical
                                  : SplitDir.horizontal,
                              onDelta: (delta) {
                                if (available == 0) return;
                                final current = vm.presentation;
                                final fraction =
                                    ((beside
                                                ? current.sideTerminalFraction
                                                : current
                                                      .boxesTerminalFraction) -
                                            delta / available)
                                        .clamp(.15, .85);
                                vm.updatePresentation(
                                  beside
                                      ? current.copyWith(
                                          sideTerminalFraction: fraction,
                                        )
                                      : current.copyWith(
                                          boxesTerminalFraction: fraction,
                                        ),
                                );
                              },
                            ),
                          ),
                          SizedBox(
                            width: beside ? terminalExtent : null,
                            height: beside ? null : terminalExtent,
                            child: ColoredBox(
                              color: context.colors.panel,
                              child: Center(
                                // On wide screens the terminal does not run
                                // edge to edge; below the cap it fills 100%.
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 1100,
                                  ),
                                  child: _TerminalBox(
                                    session: widget.session,
                                    box: selected,
                                    active: widget.active,
                                    focused: widget.focused,
                                    onActions: (anchor, position) => unawaited(
                                      _terminalActions(
                                        anchor,
                                        selected,
                                        position: position,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
            _Footer(
              path: widget.displayPath ?? path.basename(widget.session.path),
              selectedTitle: selected?.title,
              terminalBesideOverview: state.terminalBesideOverview,
              onTerminalPosition: (beside) => vm.updatePresentation(
                vm.presentation.copyWith(terminalBesideOverview: beside),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showBoxMenu(BuildContext anchor, Offset position, GraphBox box) {
    unawaited(_terminalActions(anchor, box, position: position));
  }

  Future<void> _terminalActions(
    BuildContext anchor,
    GraphBox box, {
    Offset? position,
  }) async {
    final session = widget.session;
    if (session.closing) return;
    final vm = session.context;
    final tab = box.tabId;
    final action = await showAppMenu<String>(
      anchor,
      globalPosition: position,
      minWidth: 150,
      items: [
        AppMenuItem(
          value: 'configure',
          label: anchor.t.workspaceView.configure,
          icon: Icons.settings_outlined,
        ),
        if (tab != null && session.terminals.contains(tab))
          AppMenuItem(
            value: 'remove',
            label: anchor.t.common.remove,
            icon: Icons.delete_outline,
          ),
      ],
    );
    if (!mounted ||
        session != widget.session ||
        session.disposed ||
        session.closing) {
      return;
    }
    if (action == 'configure') {
      vm.selectWorkspaceBox(box.id, configure: true);
    } else if (action == 'remove' &&
        tab != null &&
        session.controller.bindings[box.id] == tab) {
      await session.closeTerminal(tab);
    }
  }
}

class _TerminalBox extends StatelessWidget {
  const _TerminalBox({
    required this.session,
    required this.box,
    required this.active,
    required this.focused,
    required this.onActions,
  });
  final OrchestrationSession session;
  final GraphBox box;
  final bool active, focused;
  final void Function(BuildContext, Offset?) onActions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final t = context.t.workspaceView;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.bg,
        border: Border.symmetric(vertical: BorderSide(color: colors.border)),
      ),
      child: Column(
        children: [
          Container(
            height: 28,
            padding: const EdgeInsets.only(left: 12, right: 4),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onSecondaryTapUp: (event) =>
                        onActions(context, event.globalPosition),
                    child: Text(
                      box.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typo.label.copyWith(color: colors.text3),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Builder(
                  builder: (anchor) => AppTooltip(
                    message: t.actions,
                    child: IconButton.ghost(
                      icon: const Icon(Icons.more_horiz, size: 15),
                      onPressed: () => onActions(anchor, null),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: OrchestrationDocumentArea(
              session: session,
              active: active,
              focused: focused,
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.path,
    required this.selectedTitle,
    required this.terminalBesideOverview,
    required this.onTerminalPosition,
  });
  final String path;
  final String? selectedTitle;
  final bool terminalBesideOverview;
  final ValueChanged<bool> onTerminalPosition;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final t = context.t.workspaceView;
    final muted = typo.label.copyWith(fontSize: 10.5, color: colors.text3);
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          // Flexible + Spacer dividiriam a largura em partes iguais e o
          // segmentado ficaria no meio; o lado esquerdo precisa ser Expanded.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    path,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ),
                if (selectedTitle case final title?) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '· $title',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          _Toggle(
            icon: Icons.vertical_split,
            label: t.horizontal,
            active: terminalBesideOverview,
            onTap: () => onTerminalPosition(true),
          ),
          _Toggle(
            icon: Icons.horizontal_split,
            label: t.vertical,
            active: !terminalBesideOverview,
            onTap: () => onTerminalPosition(false),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppTooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: active,
        child: HoverTap(
          onTap: onTap,
          color: active ? colors.panel3 : null,
          borderRadius: const BorderRadius.all(Radius.circular(4)),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          child: Icon(
            icon,
            semanticLabel: label,
            size: 16,
            color: active ? colors.text : colors.text3,
          ),
        ),
      ),
    );
  }
}
