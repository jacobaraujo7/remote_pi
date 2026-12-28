// Run with flutter run -d linux -t tool/pane_window_smoke.dart (also macos/windows).
// Exercises actual OS windows without touching any saved workspace.
import 'dart:async';
import 'dart:io';
import 'package:window_manager/window_manager.dart';
import 'package:cockpit/app/cockpit/ui/widgets/code_editor.dart';
import 'package:cockpit/app/core/ui/widgets/code_editing_controller.dart';
import 'package:cockpit/app/cockpit/ui/widgets/pane_window.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'package:cockpit/app/cockpit/ui/session/browser_session.dart';
import 'package:cockpit/app/cockpit/ui/states/pane_node.dart';
import 'package:cockpit/app/cockpit/ui/widgets/pane_window_host.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  await windowManager.ensureInitialized();
  final previous = FlutterError.onError;
  var failed = false;
  FlutterError.onError = (details) {
    failed = true;
    previous?.call(details);
  };
  final host = GlobalKey<PaneWindowHostState>();
  final bodies = {
    for (final id in ['a', 'b']) id: GlobalKey(),
  };
  final sessions = {
    for (final id in bodies.keys)
      id: BrowserSession(id: id, projectId: 'worktree', workingDirectory: '/'),
  };
  final inline = Platform.isWindows || Platform.isMacOS;
  final ready = Completer<InAppWebViewController>();
  final controller = CodeEditingController(
    text: '{"draft":1}',
    language: 'json',
  );
  final focus = FocusNode();
  Widget body(String id) {
    if (id == 'a') {
      return CodeEditor(
        key: bodies[id],
        controller: controller,
        focusNode: focus,
        filePath: 'body.json',
      );
    }
    if (id == 'b' && inline) {
      return InAppWebView(
        key: bodies[id],
        initialData: InAppWebViewInitialData(data: '<input id="draft">'),
        onLoadStop: (web, _) async {
          if (ready.isCompleted) {
            failed = true;
            return;
          }
          await web.evaluateJavascript(
            source: 'document.getElementById("draft").value = "saved";',
          );
          ready.complete(web);
        },
      );
    }
    return Center(
      child: TextField(key: bodies[id], initialValue: 'Draft $id'),
    );
  }

  runApp(
    TranslationProvider(
      child: ShadcnApp(
        home: PaneWindowHost(
          key: host,
          tree: const LeafPane(id: 'pane', tabs: ['a', 'b'], active: 'a'),
          active: true,
          session: (id) => sessions[id],
          onSelectNeighbor: (_, _) {},
          onDock: (_, _) => unawaited(NativePaneWindow.showMainWindow()),
          onClose: (_, _) => failed = true,
          builder: (windows) => Column(
            children: [
              for (final id in bodies.keys)
                Expanded(child: windows.dockedBody(id, body(id))),
            ],
          ),
          detachedBuilder: (_, id, _) => body(id),
        ),
      ),
    ),
  );

  Future<void> settle() async {
    await binding.endOfFrame;
    await Future<void>.delayed(const Duration(milliseconds: 600));
  }

  await settle();
  if (inline) await ready.future.timeout(const Duration(seconds: 15));
  final initial = {
    for (final e in bodies.entries) e.key: e.value.currentContext,
  };
  Future<void> check(int count) async {
    if (inline) {
      final web = await ready.future;
      final draft = await web.evaluateJavascript(
        source: 'document.getElementById("draft").value',
      );
      if (draft != 'saved') failed = true;
    }
    final views = binding.platformDispatcher.views;
    final actual = bodies.values
        .map((key) => View.of(key.currentContext!).viewId)
        .toSet();
    debugPrint('Cockpit smoke: ${views.length} views, bodies in $actual');
    if (views.length != count || actual.length != (count == 1 ? 1 : 2)) {
      failed = true;
    }
    for (final e in initial.entries) {
      if (e.value == null ||
          !identical(e.value, bodies[e.key]!.currentContext)) {
        failed = true;
      }
    }
  }

  await check(1);
  for (final id in bodies.keys) {
    host.currentState!.detach(id);
    await settle();
  }
  await check(3);
  host.currentState!.dock('a');
  await settle();
  await check(2);
  host.currentState!.dock('b');
  await settle();
  await check(1);
  debugPrint('Cockpit pane windows: ${failed ? "FAIL" : "PASS"}');
  exit(failed ? 1 : 0);
}
