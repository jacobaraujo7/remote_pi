// Run with flutter run -d linux -t tool/linux_webview_smoke.dart.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cockpit/app/cockpit/domain/entities/browser_capability.dart';
import 'package:cockpit/app/cockpit/domain/entities/file_view.dart';
import 'package:cockpit/app/cockpit/ui/session/browser_session.dart';
import 'package:cockpit/app/cockpit/ui/session/file_viewer_session.dart';
import 'package:cockpit/app/cockpit/ui/widgets/browser_pane.dart';
import 'package:cockpit/app/cockpit/ui/widgets/panel_view.dart';
import 'package:cockpit/app/cockpit/ui/widgets/web_markdown_preview.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:shadcn_flutter/shadcn_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!Platform.isLinux || !BrowserCapability.resolve().isInline) {
    stderr.writeln('This test requires a Linux build with WPE WebKit.');
    exit(2);
  }
  final root = await Directory.systemTemp.createTemp('cockpit-webview-');
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) {
    request.response.headers.contentType = ContentType.html;
    request.response.write('<title>Cockpit smoke</title>');
    request.response.close();
  });
  final browser = BrowserSession(
    id: 'browser',
    projectId: 'smoke',
    workingDirectory: root.path,
    url: 'http://127.0.0.1:${server.port}/',
  );
  final markdown = GlobalKey();
  final html = GlobalKey();
  final composited = GlobalKey();
  final completed = <String>{};
  final result = Completer<void>();
  final panels = <Widget>[];
  final visible = ValueNotifier(true);
  try {
    for (final id in ['first', 'second']) {
      final dir = await Directory('${root.path}/$id').create();
      await File('${dir.path}/local.js').writeAsString(
        'window.cockpit("$id").then(r => window.cockpit(r.reply))',
      );
      panels.add(
        Expanded(
          child: PanelView(
            session: FileViewerSession(
              id: id,
              projectId: 'smoke',
              path: '${dir.path}/smoke.panel',
              view: const FileViewText(
                '<body style="background:red"><script src="local.js"></script></body>',
              ),
            ),
            onCall: (line, cwd) async {
              if (cwd != dir.path || (line != id && line != 'done-$id')) {
                result.completeError(StateError('Wrong panel: $id $line $cwd'));
              } else if (line == 'done-$id') {
                completed.add(id);
                if (completed.length == 2 && !result.isCompleted) {
                  result.complete();
                }
              }
              return {'reply': 'done-$id'};
            },
          ),
        ),
      );
    }
    await File('${root.path}/local.svg').writeAsString(
      '<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120">'
      '<rect width="120" height="120" fill="#00ff00"/></svg>',
    );
    panels.add(Expanded(child: BrowserPane(session: browser, active: true)));
    panels.add(
      Expanded(
        child: RepaintBoundary(
          key: markdown,
          child: WebMarkdownPreview(
            text: '![local](local.svg)\n\n```mermaid\ngraph LR\nA --> B\n```',
            docDir: root.path,
            workspaceRoot: root.path,
          ),
        ),
      ),
    );
    final page = await File(
      '${root.path}/local.html',
    ).writeAsString('<title>Local HTML</title>');
    panels.add(
      Expanded(
        child: WebHtmlPreview(
          key: html,
          path: page.path,
          workspaceRoot: root.path,
        ),
      ),
    );
    runApp(
      ValueListenableBuilder<bool>(
        valueListenable: visible,
        builder: (_, show, child) => show ? child! : const SizedBox.shrink(),
        child: TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: RepaintBoundary(
                key: composited,
                child: Row(children: panels),
              ),
            ),
          ),
        ),
      ),
    );
    await result.future.timeout(const Duration(seconds: 30));
    final deadline = DateTime.now().add(const Duration(seconds: 20));
    while (true) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final loaded = await _check(
        markdown,
        'document.images[0]?.naturalWidth === 120 && !!document.querySelector(".ckp-mermaid svg")',
      );
      final local = await _check(html, 'document.title === "Local HTML"');
      if (loaded && local && browser.pageTitle == 'Cockpit smoke') {
        break;
      }
      if (DateTime.now().isAfter(deadline)) {
        throw StateError(
          'Browser title=${browser.pageTitle}, Markdown=$loaded, HTML=$local',
        );
      }
    }
    for (final id in completed) {
      final controller = PanelWebViews.of(id)!;
      final ready = await controller.evaluateJavascript(
        source: 'typeof window.cockpit === "function"',
      );
      if (ready != true) throw StateError('Bridge missing on $id');
      final png = await controller.takeScreenshot();
      if (png == null || png.isEmpty) {
        throw StateError('Empty screenshot on $id');
      }
      final codec = await ui.instantiateImageCodec(png);
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      frame.image.dispose();
      codec.dispose();
      if (data?.getUint32(0) != 0xff0000ff) {
        throw StateError(
          'Expected red panel pixels, got ${data?.getUint32(0)}',
        );
      }
    }
    // takeScreenshot reads the WPE buffer directly. Also check what Flutter
    // composites, otherwise a black texture on screen goes unnoticed.
    final paintDeadline = DateTime.now().add(const Duration(seconds: 5));
    while (true) {
      final pixel = await _compositedPixel(composited);
      if (pixel == 0xff0000ff) break;
      if (DateTime.now().isAfter(paintDeadline)) {
        throw StateError(
          'Expected red composited panel, got 0x${pixel?.toRadixString(16)}',
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    visible.value = false;
    await WidgetsBinding.instance.endOfFrame;
    if (completed.any((id) => PanelWebViews.of(id) != null)) {
      throw StateError('Panel controller still registered after dispose');
    }
    visible.dispose();
    stdout.writeln('PASS Linux WebView, local resources and JS bridge');
  } catch (error, stack) {
    stderr.writeln('$error\n$stack');
    exitCode = 1;
  } finally {
    await server.close(force: true);
    await root.delete(recursive: true);
  }
  exit(exitCode);
}

/// RGBA of a pixel inside the first panel, as composited by Flutter.
Future<int?> _compositedPixel(GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage();
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final offset = ((image.height ~/ 2) * image.width + 20) * 4;
  image.dispose();
  return data?.getUint32(offset);
}

// Inspect the actual Linux texture without adding test hooks to the widgets.
Future<bool> _check(GlobalKey key, String source) async {
  int? texture;
  void visit(Element element) {
    final widget = element.widget;
    if (widget is Texture) texture = widget.textureId;
    element.visitChildren(visit);
  }

  key.currentContext!.visitChildElements(visit);
  if (texture == null) return false;
  final result = await MethodChannel(
    'com.pichillilorenzo/flutter_inappwebview_$texture',
  ).invokeMethod<Object>('evaluateJavascript', {'source': source});
  return result.toString() == 'true';
}
