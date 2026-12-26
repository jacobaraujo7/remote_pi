import 'dart:ffi';
import 'dart:io';

/// On GTK3/X11 a frame can leave a GLX context current on the platform
/// thread. Flutter 3.50 initializes the next view's compositor using EGL
/// on that same thread. Release GLX first and leave the engine's render
/// context free for its raster thread afterwards (as for the implicit view).
T withPaneGraphicsContext<T>(T Function() operation) {
  if (!Platform.isLinux) return operation();
  _clearGdk();
  try {
    return operation();
  } finally {
    final display = _currentDisplay();
    if (display != nullptr) _makeCurrent(display, nullptr, nullptr, nullptr);
  }
}

final _clearGdk = DynamicLibrary.process()
    .lookupFunction<Void Function(), void Function()>(
      'gdk_gl_context_clear_current',
    );
final _egl = DynamicLibrary.open('libEGL.so.1');
final _currentDisplay = _egl
    .lookupFunction<Pointer<Void> Function(), Pointer<Void> Function()>(
      'eglGetCurrentDisplay',
    );
final _makeCurrent = _egl
    .lookupFunction<
      Uint32 Function(
        Pointer<Void>,
        Pointer<Void>,
        Pointer<Void>,
        Pointer<Void>,
      ),
      int Function(Pointer<Void>, Pointer<Void>, Pointer<Void>, Pointer<Void>)
    >('eglMakeCurrent');
