import 'dart:async';

import 'package:cockpit/app/core/ui/app_zoom.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/app/core/ui/window_activity_controller.dart';
import 'package:cockpit/i18n/strings.g.dart';
// CodeEditor uses Flutter's TextField, which looks up this exact Material
// type. The standalone material_ui package defines a different one.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show Material;
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../actions/tab_actions.dart';
import '../session/diff_viewer_session.dart';
import '../session/empty_tab.dart';
import '../session/terminal_session.dart';
import '../session/task_output_session.dart';
import '../session/orchestration_session.dart';
import '../session/file_viewer_session.dart';
import '../session/pane_item.dart';
import '../states/pane_node.dart';
import 'confirm_dialog.dart';
import 'pane_window.dart';
import 'pane_transfer.dart';

/// One host per workspace (including worktrees). The split tree remains the
/// source of truth, so persistence, moves, and process exits all use the same
/// tab IDs. Only the render destination changes.
class PaneWindowHost extends StatefulWidget {
  const PaneWindowHost({
    super.key,
    required this.tree,
    required this.active,
    required this.session,
    required this.onDock,
    required this.onClose,
    required this.onSelectNeighbor,
    required this.builder,
    required this.detachedBuilder,
    this.open = NativePaneWindow.new,
  });

  final PaneNode tree;
  final bool active;
  final PaneItem? Function(String) session;
  final void Function(LeafPane, String) onDock;
  final void Function(LeafPane, String) onClose;
  final void Function(LeafPane, String) onSelectNeighbor;
  final Widget Function(PaneWindowHostState) builder;
  final Widget Function(LeafPane, String, bool) detachedBuilder;
  final OpenPaneWindow open;

  static PaneWindowHostState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<PaneWindowHostState>();

  @override
  State<PaneWindowHost> createState() => PaneWindowHostState();
}

class PaneWindowHostState extends State<PaneWindowHost> {
  final _windows = <String, PaneWindow>{};
  final _keys = <String, GlobalKey>{};
  final _closing = <String>{};
  final _moving = <String>{};

  // flterm disposes its frame notifier on deactivate. Let the old view
  // release just that renderer before reparenting the live panel.
  void _transfer(String id, VoidCallback move) {
    if (_closing.contains(id) || _moving.contains(id)) return;
    setState(() => _moving.add(id));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _moving.remove(id));
      if (_owner(id) != null && !_closing.contains(id)) move();
    });
  }

  bool isDetached(String id) => _windows.containsKey(id);

  LeafPane? _owner(String id) =>
      leaves(widget.tree).where((p) => p.tabs.contains(id)).firstOrNull;

  void detach(String id) {
    final existing = _windows[id];
    if (existing != null) {
      existing.activate();
      return;
    }
    _transfer(id, () => _open(id));
  }

  void _open(String id) {
    final pane = _owner(id);
    final item = widget.session(id);
    if (pane == null || item == null || item is EmptyTab) return;
    late final PaneWindow window;
    try {
      window = widget.open(
        '${item.displayTitle} · Cockpit',
        () => unawaited(_close(id)),
        () {
          if (mounted && identical(window, _windows[id])) {
            // The OS destroyed the surface without a close request. The
            // renderer has no frame left in which to release its resources.
            setState(() {
              _windows.remove(id);
              if (item is TerminalSession ||
                  item is TaskOutputSession ||
                  item is OrchestrationSession) {
                _keys.remove(id);
              }
            });
          }
        },
      );
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack),
      );
      final tr = context.t.cockpit.paneView;
      unawaited(
        showInfoDialog(context, title: tr.detach, message: tr.detachFailed),
      );
      return;
    }
    // A subsequent single-click preview must not replace a detached editor.
    if (item is FileViewerSession) item.pin();
    if (item is DiffViewerSession) item.pin();
    setState(() => _windows[id] = window);
    if (widget.active && pane.active == id) {
      final next = pane.tabs.where((t) => !isDetached(t)).firstOrNull;
      if (next != null) widget.onSelectNeighbor(pane, next);
    }
  }

  void dock(String id) {
    if (!isDetached(id)) return;
    _transfer(id, () {
      if (!isDetached(id)) return;
      _retire(id);
      widget.onDock(_owner(id)!, id);
    });
  }

  Future<void> _close(String id) async {
    if (!mounted || !isDetached(id) || _moving.contains(id)) return;
    final target = _keys[id]?.currentContext;
    final item = widget.session(id);
    if (target == null || item == null || !_closing.add(id)) return;
    try {
      await requestCloseTab(target, item, () {
        if (!mounted || !identical(item, widget.session(id))) return;
        final pane = _owner(id);
        if (pane != null) widget.onClose(pane, id);
      });
    } finally {
      _closing.remove(id);
    }
  }

  // The old RenderView must leave the pipeline before releasing its native
  // surface. This also handles tabs closed externally and removed worktrees.
  void _retire(String id) {
    final window = _windows.remove(id);
    if (window != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => window.destroy());
    }
  }

  @override
  void didUpdateWidget(PaneWindowHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tree == widget.tree && _windows.isEmpty) return;
    final live = {for (final leaf in leaves(widget.tree)) ...leaf.tabs};
    _keys.removeWhere((id, _) => !live.contains(id));
    for (final id in _windows.keys.toList()) {
      if (!live.contains(id) || widget.session(id) == null) _retire(id);
    }
  }

  @override
  void dispose() {
    for (final id in _windows.keys.toList()) {
      _retire(id);
    }
    super.dispose();
  }

  // The very same Element moves between views in one frame. Key the body,
  // never the drop zone: drops and pane focus belong to the main window.
  Widget _body(String id, Widget child) => PaneTransfer(
    key: _keys.putIfAbsent(id, GlobalKey.new),
    moving: _moving.contains(id),
    child: child,
  );

  Widget dockedBody(String id, Widget child) {
    final window = _windows[id];
    if (window == null) return _body(id, child);
    final tr = context.t.cockpit.paneView;
    return Center(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          OutlineButton(onPressed: window.activate, child: Text(tr.showWindow)),
          SecondaryButton(onPressed: () => dock(id), child: Text(tr.dock)),
        ],
      ),
    );
  }

  Widget _view(String id, PaneWindow window) {
    final pane = _owner(id)!;
    final item = widget.session(id)!;
    final tr = context.t.cockpit.paneView;
    final colors = context.colors;
    void close() => unawaited(_close(id));
    return View(
      key: ObjectKey(window),
      view: window.view,
      child: AppZoom(
        scale: context.findAncestorWidgetOfExactType<AppZoom>()?.scale ?? 1,
        child: _WindowActivity(
          // ViewAnchor puts the app's Material outside this LookupBoundary.
          // Keep ink, text input and outside taps local to this view.
          child: TapRegionSurface(
            child: Material(
              color: colors.panel,
              textStyle: DefaultTextStyle.of(context).style,
              child: Navigator(
                onDidRemovePage: (_) {},
                pages: [
                  MaterialPage<void>(
                    child: CallbackShortcuts(
                      bindings: {
                        const SingleActivator(
                          LogicalKeyboardKey.keyW,
                          meta: true,
                        ): close,
                        const SingleActivator(
                          LogicalKeyboardKey.keyW,
                          control: true,
                        ): close,
                      },
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: ListenableBuilder(
                                    listenable: item,
                                    builder: (_, _) => Text(
                                      item.displayTitle,
                                      style: context.typo.tab.copyWith(
                                        color: colors.text,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                GhostButton(
                                  onPressed: () => dock(id),
                                  leading: const Icon(Icons.call_merge),
                                  child: Text(tr.dock),
                                ),
                                GhostButton(
                                  onPressed: close,
                                  leading: const Icon(Icons.close),
                                  child: Text(tr.close),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListenableBuilder(
                              listenable: window,
                              builder: (_, _) => _body(
                                id,
                                widget.detachedBuilder(
                                  pane,
                                  id,
                                  window.focused,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ViewAnchor(
    view: _windows.isEmpty
        ? null
        : ViewCollection(
            views: [
              for (final entry in _windows.entries)
                _view(entry.key, entry.value),
            ],
          ),
    child: Offstage(
      offstage: !widget.active,
      child: ExcludeFocus(
        excluding: !widget.active,
        child: TickerMode(enabled: widget.active, child: widget.builder(this)),
      ),
    ),
  );
}

/// A visible detached PTY must keep painting when the main window blurs.
class _WindowActivity extends StatefulWidget {
  const _WindowActivity({required this.child});
  final Widget child;
  @override
  State<_WindowActivity> createState() => _WindowActivityState();
}

class _WindowActivityState extends State<_WindowActivity> {
  final _activity = WindowActivityController();

  @override
  void dispose() {
    _activity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      WindowActivityScope(controller: _activity, child: widget.child);
}
