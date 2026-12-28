// Flutter 3.50 still keeps the desktop window API internal. Keep the SDK
// dependency here so the workspace model and panel widgets stay portable.
// ignore_for_file: implementation_imports, invalid_use_of_internal_member

import 'dart:ui' show FlutterView, ViewFocusEvent;

import 'package:flutter/src/foundation/_features.dart' as features;
import 'package:flutter/src/widgets/_window.dart' as desktop;
import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import 'pane_graphics_context.dart';

/// A regular, independently decorated OS window in the existing engine.
/// The document-window plugin starts a new isolate and cannot host live tabs.
abstract interface class PaneWindow implements Listenable {
  FlutterView get view;
  bool get focused;
  void activate();
  void destroy();
}

typedef OpenPaneWindow =
    PaneWindow Function(
      String title,
      VoidCallback requestClose,
      VoidCallback destroyed,
    );

class NativePaneWindow extends desktop.WindowControllerDelegate
    with WidgetsBindingObserver, ChangeNotifier
    implements PaneWindow {
  NativePaneWindow(String title, this.requestClose, this.destroyed) {
    // Lazy opt-in: never initialize desktop windowing in a document engine,
    // during mobile boot, or in the absence of a real engine (widget tests).
    if (WidgetsBinding.instance.platformDispatcher.engineId == null) {
      throw UnsupportedError('No desktop engine for this view');
    }
    if (!features.isWindowingEnabled) {
      features.isWindowingEnabled = true;
      try {
        WidgetsBinding.instance.windowingOwner = desktop
            .createDefaultWindowingOwner();
      } catch (_) {
        features.isWindowingEnabled = false;
        rethrow;
      }
    }
    _controller = withPaneGraphicsContext(
      () => desktop.WindowController(
        title: title,
        size: const Size(960, 680),
        constraints: const BoxConstraints(minWidth: 420, minHeight: 260),
        delegate: this,
      ),
    );
    _controller.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
    _live.add(this);
    hasWindows.value = true;
  }

  static final _live = <NativePaneWindow>{};
  static final hasWindows = ValueNotifier(false);

  static Future<void> showMainWindow() async {
    await windowManager.show();
    await windowManager.focus();
  }

  static void destroyAll() {
    for (final window in _live.toList()) {
      window.destroy();
    }
  }

  final VoidCallback requestClose;
  final VoidCallback destroyed;
  late final desktop.WindowController _controller;
  bool _disposed = false;

  @override
  FlutterView get view => _controller.rootView;

  @override
  bool get focused => !_disposed && _controller.isActivated;

  // AppKit sends key-window transitions to the view. GTK and Win32
  // also notify the controller directly when activation changes.
  @override
  void didChangeViewFocus(ViewFocusEvent event) {
    if (event.viewId == view.viewId) _changed();
  }

  void _changed() {
    if (!_disposed && !_controller.isDestroyed) notifyListeners();
  }

  @override
  void activate() {
    if (_disposed) return;
    if (_controller.isMinimized) _controller.setMinimized(false);
    _controller.activate();
  }

  @override
  void onWindowCloseRequested(desktop.WindowController controller) {
    if (!_disposed) requestClose();
  }

  @override
  void onWindowDestroyed() {
    if (_disposed) return;
    _release();
    destroyed();
  }

  void _release() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_changed);
    _live.remove(this);
    hasWindows.value = _live.isNotEmpty;
  }

  @override
  void destroy() {
    if (_disposed) return;
    _release();
    withPaneGraphicsContext(_controller.destroy);
  }
}
