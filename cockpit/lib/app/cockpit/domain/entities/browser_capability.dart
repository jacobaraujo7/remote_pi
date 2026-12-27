import 'dart:io';

/// O navegador, os previews e os painéis compartilham a mesma decisão.
enum BrowserCapability {
  inline,
  systemBrowser;

  /// O plugin federado seleciona WPE WebKit no Linux. Permite desativar a
  /// integração em máquinas com problemas gráficos sem recompilar o app.
  static BrowserCapability resolve() => forPlatform(
    linux: Platform.isLinux,
    available: Platform.environment['COCKPIT_HAS_WPE'] == '1',
    disabled: Platform.environment['COCKPIT_DISABLE_LINUX_WEBVIEW'] == '1',
  );

  static BrowserCapability forPlatform({
    required bool linux,
    required bool available,
    required bool disabled,
  }) => linux && (!available || disabled) ? systemBrowser : inline;

  bool get isInline => this == inline;
}
