#include <dlfcn.h>
#include <flutter_inappwebview_linux/flutter_inappwebview_linux_plugin.h>

namespace {
using RegisterPlugin = void (*)(FlPluginRegistrar*);
RegisterPlugin register_plugin = nullptr;
}  // namespace

// Set the capability before Dart starts. Keep the module loaded for the
// process lifetime: secondary windows register their own Flutter engines.
__attribute__((visibility("default"))) void configure_linux_webview() {
  g_unsetenv("COCKPIT_HAS_WPE");
  if (g_strcmp0(g_getenv("COCKPIT_DISABLE_LINUX_WEBVIEW"), "1") == 0) return;
#ifdef COCKPIT_HAS_WPE
  void* module = dlopen("$ORIGIN/libcockpit_wpe.so",
                        RTLD_NOW | RTLD_LOCAL);
  if (module != nullptr) {
    register_plugin = reinterpret_cast<RegisterPlugin>(dlsym(
        module, "flutter_inappwebview_linux_plugin_register_with_registrar"));
  }
  if (register_plugin == nullptr) {
    g_warning("Cockpit: WebView unavailable, using system browser: %s", dlerror());
    return;
  }
  // WebKit's sandbox cannot read per-user EGL manifests. A private
  // GLVND directory leaves the web process without a platform display.
  const char* vendors = g_getenv("__EGL_VENDOR_LIBRARY_DIRS");
  if (vendors && g_str_has_prefix(vendors, g_get_home_dir())) {
    g_unsetenv("__EGL_VENDOR_LIBRARY_DIRS");
  }
  // Zink fails to allocate DMA-BUF textures on hybrid Intel/NVIDIA hosts.
  if (g_strcmp0(g_getenv("MESA_LOADER_DRIVER_OVERRIDE"), "zink") == 0) {
    g_unsetenv("MESA_LOADER_DRIVER_OVERRIDE");
  }
  g_setenv("COCKPIT_HAS_WPE", "1", TRUE);
#endif
}

// Flutter generates an unconditional registration call even without WPE.
void flutter_inappwebview_linux_plugin_register_with_registrar(
    FlPluginRegistrar* registrar) {
  if (register_plugin != nullptr) register_plugin(registrar);
}
