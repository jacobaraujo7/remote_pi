import Cocoa
import FlutterMacOS
import desktop_multi_window

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    // Flutter 3.50 requires multi-view before any controller is attached.
    // The default initializer already assigned the implicit view. Temporarily
    // release it before the engine starts, then restore ID 0 for runApp and
    // plugins that use the main registrar. Additional views get distinct IDs.
    let engine = flutterViewController.engine
    let enableMultiView = NSSelectorFromString("enableMultiView")
    if engine.responds(to: enableMultiView) {
      engine.viewController = nil
      engine.perform(enableMultiView)
      engine.viewController = flutterViewController
    }
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // Flutter ocupa toda a janela (sem barra de título nativa).
    // window_manager usa TitleBarStyle.hidden + windowButtonVisibility: false
    // no lado Dart; aqui garantimos que o conteúdo expande até o topo.
    self.titlebarAppearsTransparent = true
    self.titleVisibility = .hidden
    self.styleMask.insert(.fullSizeContentView)

    RegisterGeneratedPlugins(registry: flutterViewController)

    registerNativeDialogs(flutterViewController)

    // Arquivos abertos pelo Finder chegam pelo AppDelegate → este canal.
    OpenFilesChannel.shared.register(flutterViewController)

    // Cada janela de documento (desktop_multi_window) é um engine novo: sem
    // isto ela nasce sem plugin nenhum (media_kit, webview, file_picker…).
    FlutterMultiWindowPlugin.setOnWindowCreatedCallback { controller in
      RegisterGeneratedPlugins(registry: controller)
      DocumentWindowChannel.register(controller)
    }

    super.awakeFromNib()
  }

  /// Canal nativo pro seletor de PASTA. Existe porque o `file_picker` (em
  /// nenhuma versão) liga `NSOpenPanel.canCreateDirectories` no diálogo de
  /// diretório — então o botão "New Folder" nunca aparece. Aqui abrimos o
  /// `NSOpenPanel` nós mesmos com esse flag ligado e com a pasta inicial
  /// (`initialDirectory`). Usa `beginSheetModal` (assíncrono) em vez de
  /// `runModal` pra não travar a platform/UI thread mesclada do embedder.
  private func registerNativeDialogs(_ controller: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "cockpit/native_dialogs",
      binaryMessenger: controller.engine.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "pickDirectory" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let args = call.arguments as? [String: Any]
      self?.presentDirectoryPanel(
        initialDirectory: args?["initialDirectory"] as? String,
        result: result
      )
    }
  }

  private func presentDirectoryPanel(
    initialDirectory: String?,
    result: @escaping FlutterResult
  ) {
    let panel = NSOpenPanel()
    panel.canChooseDirectories = true
    panel.canChooseFiles = false
    panel.allowsMultipleSelection = false
    panel.canCreateDirectories = true  // botão "New Folder"
    panel.showsHiddenFiles = false
    if let dir = initialDirectory, !dir.isEmpty {
      panel.directoryURL = URL(fileURLWithPath: dir)
    }
    panel.beginSheetModal(for: self) { response in
      if response == .OK, let url = panel.url {
        result(url.path)
      } else {
        result(nil)  // usuário cancelou
      }
    }
  }
}
