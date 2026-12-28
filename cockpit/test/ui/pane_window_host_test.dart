import 'dart:ui' show Scene, SemanticsUpdate;

import 'package:cockpit/app/cockpit/domain/contracts/http_request_runner.dart';
import 'package:cockpit/app/cockpit/domain/entities/file_view.dart';
import 'package:cockpit/app/cockpit/domain/exceptions/http_request_error.dart';
import 'package:cockpit/app/cockpit/ui/session/file_viewer_session.dart';
import 'package:cockpit/app/cockpit/ui/session/terminal_session.dart';
import 'package:cockpit/app/cockpit/ui/states/pane_node.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/http_viewmodel.dart';
import 'package:cockpit/app/cockpit/ui/widgets/code_editor.dart';
import 'package:cockpit/app/cockpit/ui/widgets/http_request_view.dart';
import 'package:cockpit/app/cockpit/ui/widgets/pane_view.dart';
import 'package:cockpit/app/cockpit/ui/widgets/pane_window.dart';
import 'package:cockpit/app/cockpit/ui/widgets/pane_window_host.dart';
import 'package:cockpit/app/cockpit/ui/widgets/stable_pane_host.dart';
import 'package:cockpit/app/cockpit/ui/widgets/terminal_session_view.dart';
import 'package:cockpit/app/core/domain/contracts/settings_store.dart';
import 'package:cockpit/app/core/domain/entities/app_settings.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';
import 'package:cockpit/app/core/ui/menu/editor_menu_bridge.dart';
import 'package:cockpit/app/core/ui/settings_controller.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../support/attachment_terminal_gateway.dart';

class _Settings extends SettingsStore {
  @override
  Future<AppSettings> load() async => const AppSettings();
  @override
  Future<void> save(AppSettings settings) async {}
}

class _View extends TestFlutterView {
  _View(TestFlutterView main, this.viewId)
    : super(
        view: main,
        platformDispatcher: main.platformDispatcher,
        display: main.display,
      );
  @override
  final int viewId;
  @override
  void render(Scene scene, {Size? size}) {}
  @override
  void updateSemantics(SemanticsUpdate update) {}
}

class _Window extends ChangeNotifier implements PaneWindow {
  _Window(this.view, this.close, this.lost);
  @override
  final _View view;
  final VoidCallback close;
  final VoidCallback lost;
  int activations = 0;
  int destroys = 0;
  @override
  bool get focused => false;
  @override
  void activate() => activations++;
  @override
  void destroy() => destroys++;
}

class _Runner extends Fake implements HttpRequestRunner {}

class _Harness {
  _Harness({this.http}) {
    if (http != null) {
      items['a'] = FileViewerSession(
        id: 'a',
        projectId: 'worktree',
        path: '/request.http',
        scratch: true,
        view: const FileViewText('GET https://example.com/one'),
      )..httpEnvironment = 'dev';
    }
  }
  final HttpViewModel? http;
  final host = GlobalKey<PaneWindowHostState>();
  final windows = <_Window>[];
  final items = {
    for (final id in ['a', 'b', 'c'])
      id: FileViewerSession(
        id: id,
        projectId: 'worktree',
        path: '/$id',
        view: const FileViewText('draft'),
        isPreview: true,
      ),
  };
  final closed = <String>[];
  final docked = <String>[];
  var active = true;
  var pane = const LeafPane(id: 'left', tabs: ['a', 'b', 'c'], active: 'a');
  late StateSetter update;

  Widget body(String id) {
    if (id == 'a' && http != null) {
      return HttpRequestView(
        session: items[id]!,
        active: true,
        focused: false,
        onSave: (_) async => true,
      );
    }
    return TextField(key: ValueKey(id), initialValue: 'draft-$id');
  }

  Element element(WidgetTester tester, String id) =>
      tester.element(find.byKey(ValueKey(id), skipOffstage: false));

  Future<void> mount(WidgetTester tester) async {
    final main = tester.view;
    final app = TranslationProvider(
      child: ShadcnApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return PaneWindowHost(
              key: host,
              active: active,
              session: (id) => items[id],
              tree: pane,
              onClose: (owner, id) => update(() {
                closed.add('${owner.id}:$id');
                pane = pane.copyWith(
                  tabs: pane.tabs.where((t) => t != id).toList(),
                );
              }),
              onDock: (owner, id) => update(() {
                docked.add('${owner.id}:$id');
                active = true;
                pane = pane.copyWith(active: id);
              }),
              onSelectNeighbor: (owner, id) =>
                  update(() => pane = pane.copyWith(active: id)),
              open: (_, close, lost) {
                final w = _Window(_View(main, windows.length + 1), close, lost);
                windows.add(w);
                return w;
              },
              builder: (state) => StablePaneHost(
                tree: pane,
                active: active,
                onResize: (_, _) {},
                paneBuilder: (_, _) => const Align(
                  alignment: Alignment.topLeft,
                  child: DesktopTabDrag(
                    data: TabDragData(paneId: 'left', tabId: 'a'),
                    feedback: Text('dragging'),
                    childWhenDragging: SizedBox(),
                    child: SizedBox(
                      width: 120,
                      height: 40,
                      child: Text('tab a'),
                    ),
                  ),
                ),
                tabBodyBuilder: (_, id, _) => state.dockedBody(id, body(id)),
              ),
              detachedBuilder: (_, id, _) => body(id),
            );
          },
        ),
      ),
    );
    await tester.pumpWidget(
      http == null
          ? app
          : ModularApp(
              module: createModule(register: (_) {}),
              provide: (scope) => scope
                ..addChangeNotifier<HttpViewModel>(() => http!)
                ..addChangeNotifier<EditorMenuBridge>(EditorMenuBridge.new),
              child: app,
            ),
    );
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('only a drop outside the source view detaches a tab', (
    tester,
  ) async {
    final h = _Harness();
    await h.mount(tester);
    Future<void> drag(Offset position, {bool cancel = false}) async {
      final start = tester.getCenter(find.byType(DesktopTabDrag));
      final gesture = await tester.startGesture(
        start,
        kind: PointerDeviceKind.mouse,
      );
      await gesture.moveTo(position);
      await tester.pump();
      if (cancel) {
        await gesture.cancel();
      } else {
        await gesture.up();
      }
      await tester.pumpAndSettle();
    }

    await drag(const Offset(600, 300));
    await drag(const Offset(-15, 40), cancel: true);
    expect(h.windows, isEmpty);
    await drag(const Offset(-20, 50));
    expect(h.windows, hasLength(1));
  });

  testWidgets('HTTP code editor stays editable across detach and dock', (
    tester,
  ) async {
    final http = HttpViewModel(_Runner());
    final h = _Harness(http: http);
    await h.mount(tester);
    final input = find.descendant(
      of: find.byType(CodeEditor),
      matching: find.byType(EditableText),
    );
    final tab = http.tabStateFor('a');
    tab.selectedOutcome!.error = const HttpRequestError(
      HttpRequestErrorKind.connectionFailed,
      detail: 'Connection refused',
    );
    final split = tab.split;
    final original = tester.state(input);
    final controller = tester.widget<EditableText>(input).controller;
    h.host.currentState!.detach('a');
    await tester.pumpAndSettle();
    expect(tester.state(input), same(original));
    expect(View.of(original.context).viewId, 1);
    final view = h.windows.single.view;
    for (final size in [
      const Size(640, 260),
      const Size(420, 260),
      const Size(420, 190),
      const Size(800, 600),
    ]) {
      view.physicalSize = size * view.devicePixelRatio;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.state(input), same(original));
      expect(tab.split, split);
    }
    expect(
      find.textContaining('Connection refused', findRichText: true),
      findsWidgets,
    );
    expect(controller.text, 'GET https://example.com/one');
    await tester.enterText(input, 'GET https://example.com/two');
    const selection = TextSelection(baseOffset: 24, extentOffset: 27);
    controller.selection = selection;
    await tester.pump();
    h.host.currentState!.dock('a');
    await tester.pumpAndSettle();
    expect(tester.state(input), same(original));
    expect(View.of(original.context).viewId, 0);
    expect(controller.text, 'GET https://example.com/two');
    expect(controller.selection, selection);
  });

  for (final engine in TerminalEngine.values) {
    testWidgets('${engine.name} keeps the same terminal view and buffer', (
      tester,
    ) async {
      final host = GlobalKey<PaneWindowHostState>();
      final gateway = AttachmentTerminalGateway();
      final session = TerminalSession(
        id: 'term',
        projectId: 'worktree',
        workingDirectory: '/worktree',
        profile: const TerminalProfile(
          id: 'shell',
          label: 'Shell',
          executable: 'sh',
        ),
        gateway: gateway,
        engine: engine,
      );
      final view = _View(tester.view, 12);
      Widget terminal() => TerminalSessionView(
        session: session,
        active: true,
        focused: false,
        focusRevision: 0,
        onFocus: () {},
        onOpenFile: (_, {line}) {},
      );
      await tester.pumpWidget(
        ModularApp(
          module: createModule(register: (_) {}),
          provide: (scope) => scope.addChangeNotifier<SettingsController>(
            () => SettingsController(_Settings()),
          ),
          child: TranslationProvider(
            child: ShadcnApp(
              home: PaneWindowHost(
                key: host,
                tree: const LeafPane(id: 'p', tabs: ['term'], active: 'term'),
                active: true,
                session: (_) => session,
                onDock: (_, _) {},
                onClose: (_, _) => fail('unexpected close'),
                onSelectNeighbor: (_, _) {},
                open: (_, close, lost) => _Window(view, close, lost),
                builder: (windows) => windows.dockedBody('term', terminal()),
                detachedBuilder: (_, _, _) => terminal(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final original = tester.state(find.byType(TerminalSessionView));
      session.terminal.write('before transfer\r\n');
      host.currentState!.detach('term');
      await tester.pump();
      await tester.pump();
      expect(tester.state(find.byType(TerminalSessionView)), same(original));
      expect(View.of(original.context).viewId, 12);
      session.terminal.write('while detached\r\n');
      host.currentState!.dock('term');
      await tester.pump();
      await tester.pump();
      expect(tester.state(find.byType(TerminalSessionView)), same(original));
      expect(View.of(original.context).viewId, 0);
      final history = session.terminal.plainLines().join(' ');
      expect(history, contains('before transfer'));
      expect(history, contains('while detached'));
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(session.dispose);
    });
  }
  testWidgets(
    'two views preserve elements, selection and ownership through workspace switches',
    (tester) async {
      final h = _Harness();
      await h.mount(tester);
      final host = h.host.currentState!;
      final a = h.element(tester, 'a');
      final b = h.element(tester, 'b');
      host.detach('a');
      await tester.pumpAndSettle();
      expect(h.pane.active, 'b');
      expect(h.items['a']!.isPreview, isFalse);
      host.detach('b');
      await tester.pumpAndSettle();
      host.detach('a');
      expect(h.windows, hasLength(2));
      expect(h.windows.first.activations, 1);
      expect(h.pane.active, 'c');
      expect(h.pane.tabs, ['a', 'b', 'c']);
      h.update(() => h.active = false);
      await tester.pumpAndSettle();
      expect(h.element(tester, 'a'), same(a));
      expect(h.element(tester, 'b'), same(b));
      expect(View.of(a).viewId, 1);
      expect(View.of(b).viewId, 2);
      expect(find.byKey(const ValueKey('a')), findsOneWidget);
      expect(find.byKey(const ValueKey('c')), findsNothing);
      host.dock('a');
      await tester.pumpAndSettle();
      expect(h.docked, ['left:a']);
      expect(h.element(tester, 'a'), same(a));
      expect(View.of(a).viewId, 0);
      expect(h.element(tester, 'b'), same(b));
      expect(h.windows.first.destroys, 1);
      expect(h.windows.last.destroys, 0);
      h.windows.last.close();
      await tester.pumpAndSettle();
      expect(h.closed, ['left:b']);
      expect(b.mounted, isFalse);
      expect(h.windows.last.destroys, 1);
    },
  );

  testWidgets(
    'native close prompts once in its view and respects cancellation',
    (tester) async {
      final h = _Harness();
      await h.mount(tester);
      h.host.currentState!.detach('a');
      await tester.pumpAndSettle();
      h.items['a']!.setDirty(true);
      h.windows.single.close();
      h.windows.single.close();
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      expect(View.of(tester.element(dialog)).viewId, 1);
      Navigator.of(tester.element(dialog)).pop();
      await tester.pumpAndSettle();
      expect(h.closed, isEmpty);
      expect(h.windows.single.destroys, 0);
      expect(h.host.currentState!.isDetached('a'), isTrue);
      await tester.pumpWidget(const SizedBox());
      expect(h.windows.single.destroys, 1);
    },
  );

  testWidgets(
    'external tab removal and unexpected view loss clean up independently',
    (tester) async {
      final h = _Harness();
      await h.mount(tester);
      final host = h.host.currentState!;
      final original = h.element(tester, 'b');
      host.detach('a');
      host.detach('b');
      await tester.pumpAndSettle();
      h.update(() => h.pane = h.pane.copyWith(tabs: ['b', 'c']));
      await tester.pumpAndSettle();
      expect(h.windows.first.destroys, 1);
      h.windows.last.lost();
      await tester.pumpAndSettle();
      expect(h.closed, isEmpty);
      expect(h.element(tester, 'b'), same(original));
      expect(View.of(original).viewId, 0);
      expect(h.windows.last.destroys, 0);
    },
  );
}
