import 'dart:async';

import '../../../core/domain/entities/harness.dart';
import '../../../core/domain/result.dart';
import '../../../core/ui/widgets/app_menu.dart';
import '../../../core/ui/widgets/app_tooltip.dart';
import '../../../core/ui/widgets/hover_tap.dart';
import '../services/orchestration_live_sessions.dart';

import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:path/path.dart' as path;
import 'package:material_symbols_icons/symbols.dart';

import '../../domain/entities/workspace_graph.dart';
import '../../domain/entities/orchestration_presentation.dart';
import '../../domain/contracts/process_metrics_provider.dart';
import '../services/graph_telemetry_service.dart';
import '../session/orchestration_session.dart';
import '../session/reveal_target.dart';
import '../session/terminal_session.dart';
import '../states/pane_node.dart';
import 'confirm_dialog.dart';
import 'file_manager_label.dart';
import 'orchestration_document_area.dart';
import 'pane_divider.dart';
import '../../../core/ui/themes/themes.dart';
import '../../../../i18n/strings.g.dart';
import 'workspace_box_list.dart';
import 'workspace_box_inspector.dart';
import 'workspace_graph_view.dart';
import 'handoff_clipboard_feedback.dart';

import 'package:cockpit/app/core/utils/text_clipboard.dart';

/// A document owns its overview (list or graph) and a terminal that appears
/// only while a definition is selected. No toolbar: the file path, the legend,
/// reload and the List|Graph switch live in the footer.
class OrchestrationView extends StatefulWidget {
  const OrchestrationView({
    super.key,
    required this.session,
    required this.active,
    this.focused = false,
    this.processMetrics,
    this.displayPath,
    this.onRevealInFileManager,
  });
  final OrchestrationSession session;
  final bool active;
  final bool focused;
  final ProcessMetricsProvider? processMetrics;

  /// Path shown in the footer (relative to the workspace when inside it).
  final String? displayPath;
  final Future<void> Function(String path)? onRevealInFileManager;
  @override
  State<OrchestrationView> createState() => _OrchestrationViewState();
}

class _OrchestrationViewState extends State<OrchestrationView> {
  static const _sideLayoutMinWidth = 760.0;

  final Map<GraphTelemetryKey, GraphTelemetrySnapshot> _metrics = {};
  Timer? _timer;
  bool _refreshing = false;
  bool _dialogOpen = false;
  OrchestrationLiveSessions? _live;
  OrchestrationLiveSessions get _liveSessions {
    // Also replace listeners created before this performance update on hot reload.
    if (_live != null &&
        (_live!.schedule == null ||
            _live!.sources.isNotEmpty != widget.active)) {
      _live!.dispose();
      _live = null;
    }
    return _live ??= OrchestrationLiveSessions(
      sources: widget.active
          ? [widget.session.context, widget.session.terminals, widget.session]
          : const [],
      sessionState: () => widget.active
          ? [
              for (final t in widget.session.terminals.sessions.values)
                (
                  t.id,
                  t.status,
                  t.activeHarness,
                  GraphTelemetryService.keyFor(t),
                  t.hasExited,
                  t.transportDisconnected,
                  t.managedLaunchPending,
                  t.unseenFinish,
                  t.displayTitle,
                ),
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
      _metrics.clear();
    }
    if ((!oldWidget.active && widget.active) ||
        oldWidget.session != widget.session) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    }
  }

  @override
  void initState() {
    super.initState();
    _schedulePresentationActivity();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _refresh());
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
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

  Future<void> _refresh() async {
    if (_refreshing || !mounted || !widget.active) return;
    _refreshing = true;
    final documentSession = widget.session;
    final documentPath = documentSession.path;
    try {
      final next = <GraphTelemetryKey, GraphTelemetrySnapshot>{};
      for (final box in documentSession.controller.graphBoxes) {
        final session = documentSession.context.session(box.tabId ?? '');
        if (session == null) continue;
        final key = GraphTelemetryService.keyFor(session);
        final value = await const GraphTelemetryService().snapshot(session);
        if (identical(documentSession.context.session(session.id), session) &&
            key == GraphTelemetryService.keyFor(session)) {
          next[key] = value;
        }
      }
      if (!mounted ||
          widget.session != documentSession ||
          documentSession.path != documentPath) {
        return;
      }
      setState(() {
        _metrics
          ..clear()
          ..addAll(next);
      });
    } finally {
      _refreshing = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _live?.dispose();
    super.dispose();
  }

  WorkspaceBoxEntry _entry(GraphBox box) {
    final s = widget.session.context.session(box.tabId ?? '');
    final t = s is TerminalSession ? s : null;
    return WorkspaceBoxEntry(
      box: box,
      status: workspaceTerminalStatus(
        t,
        hostDisconnected: widget.session.context.selectedRemoteDisconnected,
      ),
      tool: t?.activeHarness == null
          ? ''
          : HarnessCatalog.specs[t!.activeHarness]!.label,
      unseen: t?.unseenFinish ?? false,
      contextPercent:
          t == null ||
              t.hasExited ||
              t.transportDisconnected ||
              t.activeHarness == null
          ? null
          : _metrics[GraphTelemetryService.keyFor(t)]?.contextPercent,
    );
  }

  Future<void> _newTerminal() async {
    final session = widget.session;
    final vm = session.context;
    final result = await vm.newTerminal();
    if (!mounted || widget.session != session || session.disposed) return;
    switch (result) {
      case Success(:final value):
        final box = vm.graphBoxForTab(value);
        if (box != null) vm.selectWorkspaceBox(box.id, configure: true);
      case Failure(:final error):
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
            return _OrchestrationDialog(
              width: 560,
              child: WorkspaceBoxInspector(
                key: ValueKey('inspector-${session.path}-${box.id}'),
                vm: vm,
                box: box,
                entry: _entry(box),
                projectId: session.projectId,
                directory:
                    session.controller.document?.boxes
                        .where((b) => b.box.id == box.id)
                        .firstOrNull
                        ?.directory ??
                    '.',
                onSuggestRole: () => vm.suggestRole(box.id),
                onSave: (name, role, tool, model, directory) => vm.configureBox(
                  box.id,
                  title: name,
                  role: role,
                  harness: tool,
                  model: model,
                  directory: directory,
                ),
                onClose: () => Navigator.of(dialogContext).pop(),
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
        void select(String id, {bool configure = false}) =>
            vm.selectWorkspaceBox(id, configure: configure);
        final entries = [for (final b in vm.graphBoxes) _entry(b)];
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
                  final overview = IndexedStack(
                    index: state.mode == OrchestrationViewMode.graph ? 1 : 0,
                    children: [
                      WorkspaceBoxList(
                        key: ValueKey('boxes-${widget.session.id}'),
                        entries: entries,
                        boxOrder: state.boxOrder,
                        selectedBoxId: selected?.id,
                        onReorder: (order) => vm.updatePresentation(
                          vm.presentation.copyWith(boxOrder: order),
                        ),
                        onSelect: (id) {
                          select(id);
                          vm.openBoxInTerminals(id);
                        },
                        onOpen: vm.openBoxInTerminals,
                        onContextMenu: _showBoxMenu,
                        onConfigure: (id) => select(id, configure: true),
                        onDeselect: vm.clearSelection,
                        onNewTerminal:
                            controller.busy || vm.selectedRemoteDisconnected
                            ? null
                            : _newTerminal,
                      ),
                      WorkspaceGraphView(
                        active:
                            widget.active &&
                            state.mode == OrchestrationViewMode.graph,
                        vm: vm,
                        processMetrics:
                            widget.processMetrics ??
                            context.read<ProcessMetricsProvider>(),
                        embedded: true,
                        selectedBoxId: selected?.id,
                        onContextMenu: _showBoxMenu,
                        onSelectBox: (id) {
                          select(id);
                          vm.revealBox(id, focus: false);
                        },
                        onDeselect: vm.clearSelection,
                        onNewTerminal:
                            controller.busy || vm.selectedRemoteDisconnected
                            ? null
                            : _newTerminal,
                        onExit: () =>
                            vm.setWorkspaceView(OrchestrationViewMode.boxes),
                        onOpenTab: (id) {
                          final box = vm.graphBoxForTab(id);
                          if (box != null) vm.openBoxInTerminals(box.id);
                        },
                      ),
                    ],
                  );
                  const dividerSize = 6.0;
                  final compact = constraints.maxWidth < _sideLayoutMinWidth;
                  final terminalOnLeft =
                      !compact &&
                      state.terminalPosition ==
                          OrchestrationTerminalPosition.left;
                  final beside =
                      !compact &&
                      state.terminalPosition !=
                          OrchestrationTerminalPosition.below;
                  final showTerminal =
                      open ||
                      (beside && state.mode == OrchestrationViewMode.boxes);
                  final extent = beside
                      ? constraints.maxWidth
                      : constraints.maxHeight;
                  final available = (extent - dividerSize).clamp(
                    0.0,
                    double.infinity,
                  );
                  final terminalFraction = beside
                      ? state.sideTerminalFraction
                      : state.terminalFraction;
                  final minTerminal = beside
                      ? 400.0
                      : compact
                      ? (available / 2).clamp(0.0, 120.0)
                      : 0.0;
                  final minOverview = beside
                      ? 240.0
                      : compact
                      ? (available - minTerminal).clamp(
                          0.0,
                          state.mode == OrchestrationViewMode.boxes
                              ? 168.0
                              : 112.0,
                        )
                      : 0.0;
                  final terminalExtent = (available * terminalFraction).clamp(
                    minTerminal,
                    available - minOverview,
                  );
                  return IgnorePointer(
                    ignoring: controller.busy,
                    child: Flex(
                      direction: beside ? Axis.horizontal : Axis.vertical,
                      textDirection: terminalOnLeft
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          // Esc here (focus outside the terminal) deselects;
                          // inside the terminal Esc belongs to the PTY.
                          child: CallbackShortcuts(
                            bindings: {
                              const SingleActivator(LogicalKeyboardKey.escape):
                                  vm.clearSelection,
                            },
                            child: Focus(
                              child: Listener(
                                behavior: HitTestBehavior.translucent,
                                onPointerDown: (_) =>
                                    widget.session.terminals.releaseKeyboard(),
                                child: overview,
                              ),
                            ),
                          ),
                        ),
                        if (showTerminal) ...[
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
                                final currentFraction = beside
                                    ? current.sideTerminalFraction
                                    : current.terminalFraction;
                                final minimum = minTerminal / available;
                                final maximum =
                                    (available - minOverview) / available;
                                final fraction =
                                    (currentFraction.clamp(minimum, maximum) +
                                            (terminalOnLeft ? delta : -delta) /
                                                available)
                                        .clamp(.15, .85)
                                        .clamp(minimum, maximum);
                                vm.updatePresentation(
                                  beside
                                      ? current.copyWith(
                                          sideTerminalFraction: fraction,
                                        )
                                      : current.mode ==
                                            OrchestrationViewMode.boxes
                                      ? current.copyWith(
                                          boxesTerminalFraction: fraction,
                                        )
                                      : current.copyWith(
                                          graphTerminalFraction: fraction,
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
                                  child: selected == null
                                      ? Padding(
                                          padding: const EdgeInsets.all(12),
                                          child: Text(
                                            context.t.workspaceView.selectBox,
                                            textAlign: TextAlign.center,
                                          ),
                                        )
                                      : _TerminalBox(
                                          session: widget.session,
                                          box: selected,
                                          entry: _entry(selected),
                                          active: widget.active,
                                          focused: widget.focused,
                                          onActions: (anchor, position) =>
                                              unawaited(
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
            LayoutBuilder(
              builder: (context, constraints) => _Footer(
                path: widget.displayPath ?? path.basename(widget.session.path),
                selectedTitle: selected?.title,
                mode: state.mode,
                onMode: vm.setWorkspaceView,
                terminalPosition: state.terminalPosition,
                allowsSideTerminal: constraints.maxWidth >= _sideLayoutMinWidth,
                onTerminalPosition: (position) {
                  final current = vm.presentation;
                  vm.updatePresentation(
                    state.mode == OrchestrationViewMode.boxes
                        ? current.copyWith(listTerminalPosition: position)
                        : current.copyWith(graphTerminalPosition: position),
                  );
                },
                onReload: () async {
                  await controller.load();
                  await _refresh();
                },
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
    final t = anchor.t.workspaceView;
    final tr = anchor.t.cockpit.paneView;
    final orchestration = anchor.t.orchestration;
    final ordered = filterWorkspaceBoxes([
      for (final item in vm.graphBoxes) _entry(item),
    ], order: vm.presentation.boxOrder);
    final tabId = box.tabId;
    final index = ordered.indexWhere((entry) => entry.box.id == box.id);
    List<String> openTabs(Iterable<WorkspaceBoxEntry> entries) => [
      for (final entry in entries)
        if (entry.box.tabId case final id? when session.terminals.contains(id))
          id,
    ];
    final all = openTabs(ordered);
    final others = all.where((id) => id != tabId).toList();
    final after = index < 0 ? <String>[] : openTabs(ordered.skip(index + 1));
    final terminal = vm.session(box.tabId ?? '');
    final revealTarget = revealTargetOf(terminal);
    final reveal = widget.onRevealInFileManager;
    final alive = terminal != null && !terminal.hasExited;
    final agent = alive && terminal.activeHarness != null;
    final canControl =
        alive && !terminal.isWorking && !vm.selectedRemoteDisconnected;
    final value = await showAppMenu<String>(
      anchor,
      globalPosition: position,
      minWidth: 150,
      items: [
        if (reveal != null && revealTarget != null)
          AppMenuItem(
            value: 'reveal',
            label: fileManagerLabel(anchor),
            icon: Icons.folder_open_outlined,
          ),
        AppMenuItem(
          value: 'configure',
          label: t.configure,
          icon: Icons.settings_outlined,
        ),
        AppMenuItem(
          value: 'rename',
          label: tr.rename,
          icon: Icons.edit_outlined,
        ),
        if (terminal != null) ...[
          AppMenuItem(
            value: 'copy-id',
            label: tr.copyId,
            icon: Icons.content_copy,
          ),
          AppMenuItem(
            value: 'restart',
            label: tr.restartTab,
            icon: Icons.refresh,
            enabled: !vm.selectedRemoteDisconnected,
          ),
        ],
        if (box.role.isNotEmpty)
          AppMenuItem(value: 'copyRole', label: t.copyRole, icon: Icons.copy),
        const AppMenuItem.divider(),
        if (!alive)
          AppMenuItem(
            value: 'shell',
            label: t.startShell,
            icon: Icons.terminal,
            enabled: !vm.selectedRemoteDisconnected,
          ),
        if (!agent)
          AppMenuItem(
            value: 'cli',
            label: t.startCli,
            icon: Icons.play_arrow_outlined,
            enabled:
                !vm.selectedRemoteDisconnected &&
                box.harness.isNotEmpty &&
                (!alive || terminal.canStartCli),
          )
        else ...[
          AppMenuItem(
            value: 'compact',
            label: t.compact,
            icon: Icons.compress,
            enabled: canControl,
          ),
          AppMenuItem(
            value: 'handoff',
            label: t.handoff,
            icon: Icons.swap_horiz,
            enabled: canControl,
          ),
        ],
        const AppMenuItem.divider(),
        AppMenuItem(
          value: 'close',
          label: orchestration.removeBox,
          icon: Icons.close,
          danger: true,
        ),
        if (terminal != null) ...[
          if (others.isNotEmpty)
            AppMenuItem(
              value: 'close-others',
              label: tr.closeOtherTabs,
              icon: Symbols.tab_close_inactive,
            ),
          if (after.isNotEmpty)
            AppMenuItem(
              value: 'close-to-the-right',
              label: tr.closeTabsToTheRight,
              icon: Symbols.tab_close_right,
            ),
          if (others.isNotEmpty)
            AppMenuItem(
              value: 'close-all',
              label: tr.closeAllTabs,
              icon: Symbols.tab_close,
            ),
        ],
      ],
    );
    if (!mounted ||
        session != widget.session ||
        session.disposed ||
        session.closing ||
        value == null ||
        !vm.graphBoxes.any((item) => item.id == box.id)) {
      return;
    }
    Future<void> report(Future<Result<String, String>> action) async {
      final result = await action;
      if (result case Failure(
        :final error,
      ) when anchor.mounted && !session.disposed) {
        session.controller.reportError(workspaceLaunchError(anchor, error));
      }
    }

    switch (value) {
      case 'reveal':
        if (revealTarget != null && reveal != null) await reveal(revealTarget);
      case 'configure':
        vm.selectWorkspaceBox(box.id, configure: true);
      case 'rename':
        await _renameTerminal(session, box);
      case 'copy-id':
        if (tabId != null && session.terminals.contains(tabId)) {
          await TextClipboardService.instance.write(
            tabId,
            operation: 'orchestration_view',
          );
        }
      case 'restart':
        if (tabId != null &&
            !vm.selectedRemoteDisconnected &&
            session.terminals.contains(tabId)) {
          await session.controller.restartShell(
            box.id,
            expectedTabId: tabId,
            preserveSession: true,
          );
        }
      case 'copyRole':
        await TextClipboardService.instance.write(
          box.role,
          operation: 'orchestration_view',
        );
      case 'shell':
        await report(vm.openBoxShell(box.id));
      case 'cli':
        await report(vm.relaunchGraphBox(box.id));
      case 'compact':
        if (vm.session(tabId ?? '') case final TerminalSession current) {
          current.insertText('/compact\r');
        }
      case 'handoff':
        await _handoff(context, session, box);
      case 'close':
        await session.controller.removeBox(box.id);
      case 'close-others':
        await _closeTerminals(session, others);
      case 'close-to-the-right':
        await _closeTerminals(session, after);
      case 'close-all':
        await _closeTerminals(session, all);
    }
  }

  Future<void> _renameTerminal(
    OrchestrationSession session,
    GraphBox box,
  ) async {
    final tr = context.t.cockpit.paneView;
    final controller = TextEditingController(text: box.title);
    String? title;
    try {
      title = await showDialog<String>(
        context: context,
        builder: (dialog) {
          void submit() {
            final value = controller.text.trim();
            if (value.isNotEmpty) Navigator.of(dialog).pop(value);
          }

          return AlertDialog(
            title: Text(tr.rename),
            content: TextField(
              controller: controller,
              autofocus: true,
              onSubmitted: (_) => submit(),
            ),
            actions: [
              OutlineButton(
                onPressed: () => Navigator.of(dialog).pop(),
                child: Text(dialog.t.common.cancel),
              ),
              PrimaryButton(onPressed: submit, child: Text(tr.rename)),
            ],
          );
        },
      );
    } finally {
      controller.dispose();
    }
    if (!mounted ||
        session != widget.session ||
        session.closing ||
        title == null ||
        title == box.title) {
      return;
    }
    await session.context.renameBox(box.id, title);
  }

  Future<void> _closeTerminals(
    OrchestrationSession session,
    List<String> tabIds,
  ) async {
    final targetIds = tabIds.where(session.terminals.contains).toList();
    if (targetIds.isEmpty) return;
    final tr = context.t.cockpit.paneView;
    final confirmed = await showConfirmDialog(
      context,
      title: tr.closeTabsTitle,
      message: tr.closeTabsMessage(count: targetIds.length),
      confirmLabel: tr.close,
      danger: true,
    );
    if (!confirmed || !mounted || session != widget.session) return;
    for (final id in targetIds) {
      if (!session.terminals.contains(id)) continue;
      final result = await session.closeTerminal(id);
      if (result is Failure) return;
    }
  }

  Future<void> _handoff(
    BuildContext context,
    OrchestrationSession session,
    GraphBox box,
  ) async {
    final vm = session.context;
    final t = context.t.workspaceView;
    final controller = TextEditingController(text: '${box.role}\n\n');
    String? summary;
    try {
      summary = await showDialog<String>(
        context: context,
        builder: (dialogContext) => _OrchestrationDialog(
          width: 488,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t.handoffTitle, style: dialogContext.typo.title),
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(t.handoffHelp),
                        const SizedBox(height: 12),
                        TextField(controller: controller, maxLines: 7),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlineButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: Text(t.cancel),
                    ),
                    PrimaryButton(
                      onPressed: () => Navigator.of(
                        dialogContext,
                      ).pop(controller.text.trim()),
                      child: Text(t.handoff),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
    if (summary == null || summary.isEmpty || session.disposed) return;
    final result = await vm.startGraphHandoff(box.id);
    switch (result) {
      case Success(:final value):
        if (!context.mounted || session.disposed) return;
        await showHandoffClipboardFeedback(
          context,
          sessionId: value,
          summary: summary,
          operation: 'orchestration_view',
          confirmCopied: false,
        );
      case Failure(:final error):
        if (context.mounted && !session.disposed) {
          session.controller.reportError(workspaceLaunchError(context, error));
        }
    }
  }
}

class _OrchestrationDialog extends StatelessWidget {
  const _OrchestrationDialog({required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16) + MediaQuery.viewInsetsOf(context),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width, maxHeight: 720),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: context.colors.bg,
            border: Border.all(color: context.colors.border),
            borderRadius: BorderRadius.circular(10),
          ),
          child: child,
        ),
      ),
    ),
  );
}

/// Header strip (status, name, actions, close) above the owned terminal.
class _TerminalBox extends StatelessWidget {
  const _TerminalBox({
    required this.session,
    required this.box,
    required this.entry,
    required this.active,
    required this.focused,
    required this.onActions,
  });
  final OrchestrationSession session;
  final GraphBox box;
  final WorkspaceBoxEntry entry;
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
                Icon(
                  Icons.circle,
                  size: 7,
                  color: workspaceStatusColor(context, entry.status),
                ),
                const SizedBox(width: 8),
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
                if (entry.tool.isNotEmpty)
                  Flexible(
                    child: Text(
                      box.model.isEmpty
                          ? entry.tool
                          : '${entry.tool} · ${box.model}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typo.label.copyWith(color: colors.text3),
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
                AppTooltip(
                  message: '${t.closeTerminal} (Esc)',
                  child: IconButton.ghost(
                    key: ValueKey('terminal-close-${session.id}'),
                    icon: const Icon(Icons.close, size: 15),
                    onPressed: session.context.clearSelection,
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
    required this.mode,
    required this.onMode,
    required this.terminalPosition,
    required this.allowsSideTerminal,
    required this.onTerminalPosition,
    required this.onReload,
  });
  final String path;
  final String? selectedTitle;
  final OrchestrationViewMode mode;
  final ValueChanged<OrchestrationViewMode> onMode;
  final OrchestrationTerminalPosition terminalPosition;
  final bool allowsSideTerminal;
  final ValueChanged<OrchestrationTerminalPosition> onTerminalPosition;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final t = context.t.workspaceView;
    final g = context.t.graphView;
    final orchestration = context.t.orchestration;
    final visiblePosition = allowsSideTerminal
        ? terminalPosition
        : OrchestrationTerminalPosition.below;
    final layoutAction = allowsSideTerminal
        ? orchestration.terminalLayout
        : orchestration.terminalLayoutNarrow;
    final legend = [
      '┄→ ${g.planned}',
      '━→ ${g.observed}',
      '┈→ ${g.temporary}',
      '',
      '● ${g.working}   ◐ ${g.waiting}   ○ ${g.idle}   × ${g.ended}',
    ].join('\n');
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
          if (mode == OrchestrationViewMode.graph)
            AppTooltip(
              message: legend,
              child: HoverTap(
                onTap: () {},
                borderRadius: const BorderRadius.all(Radius.circular(4)),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '?',
                  semanticsLabel: t.legend,
                  style: typo.label.copyWith(color: colors.text2),
                ),
              ),
            ),
          AppTooltip(
            message: context.t.orchestration.reload,
            child: HoverTap(
              onTap: onReload,
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: Icon(Icons.refresh, size: 13, color: colors.text2),
            ),
          ),
          AppTooltip(
            message: layoutAction,
            showOnFocus: true,
            child: Builder(
              builder: (anchor) => IconButton.ghost(
                key: const ValueKey('orchestration-terminal-position'),
                size: ButtonSize.small,
                onPressed: () async {
                  final position =
                      await showAppMenu<OrchestrationTerminalPosition>(
                        anchor,
                        items: [
                          for (final (value, label) in [
                            (
                              OrchestrationTerminalPosition.left,
                              orchestration.terminalLeft,
                            ),
                            (
                              OrchestrationTerminalPosition.right,
                              orchestration.terminalRight,
                            ),
                            (
                              OrchestrationTerminalPosition.below,
                              orchestration.terminalBelow,
                            ),
                          ])
                            AppMenuItem(
                              value: value,
                              label: label,
                              selected: value == visiblePosition,
                              enabled:
                                  allowsSideTerminal ||
                                  value == OrchestrationTerminalPosition.below,
                            ),
                        ],
                      );
                  if (anchor.mounted && position != null) {
                    onTerminalPosition(position);
                  }
                },
                icon: Icon(
                  visiblePosition == OrchestrationTerminalPosition.below
                      ? Icons.horizontal_split
                      : Icons.vertical_split,
                  semanticLabel: layoutAction,
                  size: 15,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _Toggle(
            label: t.boxes,
            active: mode == OrchestrationViewMode.boxes,
            onTap: () => onMode(OrchestrationViewMode.boxes),
          ),
          _Toggle(
            label: t.graph,
            active: mode == OrchestrationViewMode.graph,
            onTap: () => onMode(OrchestrationViewMode.graph),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.active,
    required this.onTap,
  });
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return HoverTap(
      onTap: onTap,
      color: active ? colors.panel3 : null,
      borderRadius: const BorderRadius.all(Radius.circular(4)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(
        label,
        style: context.typo.label.copyWith(
          fontSize: 10.5,
          color: active ? colors.text : colors.text4,
        ),
      ),
    );
  }
}
