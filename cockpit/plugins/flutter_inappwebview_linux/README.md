# Cockpit Linux WebView

This plugin adapts the Dart sources and registration header of
[flutter_inappwebview_linux 0.1.0-beta.1](https://pub.dev/packages/flutter_inappwebview_linux/versions/0.1.0-beta.1)
under the included Apache 2.0 license. The published package requires
platform interface 1.4 beta, which breaks compilation of the 6.1.5 clients
and the Windows compositor fork. Cockpit keeps the stable 1.3.0+1 interface.

The adapter translates JS callbacks to the stable argument list, uses
the stable download callback and omits beta-only APIs such as notification
controllers and custom file chooser callbacks. The native backend comes
from the same pinned pub archive. CMake builds WPEPlatform with the system
WebKit runtime and maps the renamed reduced-motion setting.

The small loader lives in the Flutter bundle alongside the optional backend.
It registers each engine only when the backend loads. WPE is optional at
build and launch time. Use the smoke test in the Cockpit README when
updating the plugin, especially after changing the JS bridge or URI handling.

The loader clears a private EGL vendor directory under the user's home
because it is inaccessible to sandboxed WPE processes. It also clears the
Zink override for DMA-BUF rendering. These changes affect only Cockpit and
its child processes. The screenshot patch reads the current WPE buffer on
demand because accelerated views skip the upstream CPU pixel cache.
