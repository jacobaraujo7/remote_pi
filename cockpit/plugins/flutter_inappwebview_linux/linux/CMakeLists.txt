cmake_minimum_required(VERSION 3.18)
project(flutter_inappwebview_linux LANGUAGES CXX)

set(loader flutter_inappwebview_linux_plugin)
add_library(${loader} SHARED webview_loader.cc)
apply_standard_settings(${loader})
target_compile_definitions(${loader} PRIVATE FLUTTER_PLUGIN_IMPL)
target_include_directories(${loader} PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/include")
target_link_libraries(${loader} PRIVATE flutter PkgConfig::GTK ${CMAKE_DL_LIBS})

pkg_check_modules(COCKPIT_WPE QUIET IMPORTED_TARGET wpe-webkit-2.0 wpe-platform-2.0 wpe-platform-headless-2.0)
if(NOT COCKPIT_WPE_FOUND)
  message(STATUS "Cockpit: WPEPlatform unavailable, using the system browser")
  return()
endif()

include(FetchContent)
FetchContent_Declare(cockpit_webkit
  URL https://pub.dev/api/archives/flutter_inappwebview_linux-0.1.0-beta.1.tar.gz
  URL_HASH SHA256=2e1a3b09bb911fb5a8bb155cb7f1eb1428a19b6e20363b9db48beef428b8cef5
  DOWNLOAD_EXTRACT_TIMESTAMP TRUE)
FetchContent_MakeAvailable(cockpit_webkit)
set(webview_source "${cockpit_webkit_SOURCE_DIR}/linux")
# Compile only the WPEPlatform backend. The upstream build also requires
# legacy libwpe and bundles WebKit without its matching process helpers.
pkg_check_modules(NATIVE REQUIRED IMPORTED_TARGET epoxy libsecret-1 wayland-server)
FetchContent_Declare(nlohmann_json
  URL https://github.com/nlohmann/json/releases/download/v3.11.3/json.tar.xz
  URL_HASH SHA256=d6c65aca6b1ed68e7a182f4757257b107ae403032760ed6ef121c9d55e81757d
  DOWNLOAD_EXTRACT_TIMESTAMP TRUE)
set(JSON_BuildTests OFF CACHE INTERNAL "")
FetchContent_MakeAvailable(nlohmann_json)
file(GLOB_RECURSE sources "${webview_source}/*.cc")
list(FILTER sources EXCLUDE REGEX "/test/|/render_process_gone_detail.cc$")
# Replace the screenshot readback in the pinned beta, preserving the PNG encoder.
set(view "${webview_source}/in_app_webview/in_app_webview.cc")
file(READ "${view}" code)
string(FIND "${code}" "  // Get the current pixel buffer dimensions" start)
string(FIND "${code}" "  // Create Cairo surface from the ARGB data" end)
if(start LESS 0 OR end LESS start)
  message(FATAL_ERROR "Review the WPE screenshot patch for this plugin version")
endif()
string(SUBSTRING "${code}" 0 ${start} before)
string(SUBSTRING "${code}" ${end} -1 after)
set(code "${before}#include \"screenshot.inc\"\n${after}")
# WPE and Flutter use different EGLDisplays (and different GPUs on hybrid
# hosts), so binding a WPE EGLImage in Flutter's context fails with
# GL_INVALID_OPERATION and paints black. Copy the pixels instead. That path
# also released GBytes owned by the WPEBuffer (transfer none).
foreach(patch
    "is_dma_buf && !egl_import_failed_permanently|false && is_dma_buf && !egl_import_failed_permanently"
    "        g_bytes_unref(pixels)|        // pixels is owned by the WPEBuffer")
  string(FIND "${patch}" "|" separator)
  string(SUBSTRING "${patch}" 0 ${separator} from)
  math(EXPR separator "${separator} + 1")
  string(SUBSTRING "${patch}" ${separator} -1 to)
  string(FIND "${code}" "${from}" first)
  string(FIND "${code}" "${from}" last REVERSE)
  if(first LESS 0 OR NOT first EQUAL last)
    message(FATAL_ERROR "Review the WPE frame patch for this plugin version: ${from}")
  endif()
  string(REPLACE "${from}" "${to}" code "${code}")
endforeach()
set(patched "${CMAKE_CURRENT_BINARY_DIR}/in_app_webview.cc")
file(CONFIGURE OUTPUT "${patched}" CONTENT "${code}" @ONLY)
list(REMOVE_ITEM sources "${view}")
add_library(cockpit_wpe SHARED ${sources} "${patched}")
set_source_files_properties("${patched}" PROPERTIES INCLUDE_DIRECTORIES "${CMAKE_CURRENT_SOURCE_DIR};${webview_source}/in_app_webview")
apply_standard_settings(cockpit_wpe)
target_compile_features(cockpit_wpe PRIVATE cxx_std_17)
target_compile_definitions(cockpit_wpe PRIVATE FLUTTER_PLUGIN_IMPL HAVE_WPE_PLATFORM=1)
target_include_directories(cockpit_wpe PRIVATE "${webview_source}")
target_link_libraries(cockpit_wpe PRIVATE flutter PkgConfig::GTK PkgConfig::NATIVE
  PkgConfig::COCKPIT_WPE nlohmann_json::nlohmann_json)
set_target_properties(cockpit_wpe PROPERTIES CXX_VISIBILITY_PRESET hidden)
add_dependencies(${loader} cockpit_wpe)
target_compile_definitions(${loader} PRIVATE COCKPIT_HAS_WPE)
set(flutter_inappwebview_linux_bundled_libraries $<TARGET_FILE:cockpit_wpe> PARENT_SCOPE)
set_source_files_properties("${webview_source}/in_app_webview/in_app_webview_settings.cc"
  PROPERTIES COMPILE_OPTIONS "-include;${CMAKE_CURRENT_SOURCE_DIR}/wpe_compat.h")
