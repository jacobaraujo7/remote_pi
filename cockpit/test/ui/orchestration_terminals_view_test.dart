import 'package:cockpit/i18n/strings.g.dart';
import 'dart:async';
import 'dart:convert';
import 'package:cockpit_core/cockpit_core.dart';
import 'package:cockpit/app/cockpit/domain/contracts/file_change_watcher.dart';
import 'package:cockpit/app/cockpit/domain/contracts/terminal_status_server.dart';
import 'package:cockpit/app/cockpit/ui/document/worktree_document_host.dart';
import 'package:cockpit/app/cockpit/ui/session/orchestration_file_presentation.dart';
import 'package:cockpit/app/cockpit/ui/widgets/orchestration_document_area.dart';
import 'package:cockpit/app/cockpit/ui/widgets/terminal_session_view.dart';
import 'package:cockpit/app/core/ui/menu/editor_menu_bridge.dart';
import 'package:cockpit/app/core/domain/result.dart';
import 'package:cockpit/app/cockpit/domain/entities/orchestration_document.dart';
import 'package:cockpit/app/cockpit/domain/entities/orchestration_presentation.dart';
import 'package:cockpit/app/cockpit/domain/entities/workspace_graph.dart';
import 'package:cockpit/app/cockpit/domain/services/managed_agent_launch_queue.dart';
import 'package:cockpit/app/cockpit/domain/services/orchestration_cli_command.dart';
import 'package:cockpit/app/cockpit/ui/services/orchestration_controller.dart';
import 'package:cockpit/app/cockpit/ui/session/orchestration_session.dart';
import 'package:cockpit/app/cockpit/ui/session/terminal_session.dart';
import 'package:cockpit/app/cockpit/ui/states/pane_node.dart';
import 'package:cockpit/app/cockpit/ui/widgets/pane_divider.dart';
import 'package:cockpit/app/cockpit/ui/widgets/orchestration_terminals_view.dart';
import 'package:cockpit/app/cockpit/ui/widgets/orchestration_view.dart';
import 'package:cockpit/app/cockpit/ui/widgets/workspace_box_inspector.dart';
import 'package:cockpit/app/cockpit/domain/contracts/process_metrics_provider.dart';
import 'package:cockpit/app/core/ui/widgets/app_tooltip.dart';
import 'package:cockpit/app/core/ui/overlay/app_popover_handler.dart';
import 'package:cockpit/app/core/domain/contracts/settings_store.dart';
import 'package:cockpit/app/core/domain/entities/app_settings.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';
import 'package:cockpit/app/core/ui/settings_controller.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kSecondaryMouseButton;
import 'package:shadcn_flutter/shadcn_flutter.dart';
import '../support/attachment_terminal_gateway.dart';

class _Settings extends SettingsStore {
  @override
  Future<AppSettings> load() async => const AppSettings();
  @override
  Future<void> save(AppSettings settings) async {}
}

class _Fixture {
  _Fixture(
    String id,
    TerminalEngine engine, {
    Future<Result<OrchestrationFilePresentation, String>> Function(
      TerminalSession,
      String, {
      int? line,
    })?
    openFile,
    Future<Result<String, String>> Function(String)? closeTerminal,
    ManagedAgentLaunchQueue? launchQueue,
    bool graphFixture = false,
    bool remote = false,
  }) {
    final controller = OrchestrationController(
      read: () async => disk,
      write: (text) async {
        disk = text;
      },
      newBoxId: () => 'new-box',
      terminals: () => [
        for (final t in app.terminals.sessions.values)
          OrchestrationTerminal(t.id, t.displayTitle, '.'),
      ],
      closeTerminal: (id) async {
        final terminal = app.terminals.detach(id);
        if (terminal != null) unawaited(terminal.dispose());
      },
      createShell: (box) async {
        final gateway = graphFixture
            ? RecoverableAttachmentTerminalGateway()
            : AttachmentTerminalGateway();
        final t = TerminalSession(
          id: '$id-${box.box.id}',
          owner: app.terminals.owner,
          projectId: 'same-worktree',
          workingDirectory: '/worktree',
          gateway: gateway,
          launchQueue: launchQueue,
          attachmentsRemote: remote,
          profile: const TerminalProfile(
            id: 'shell',
            label: 'Shell',
            executable: 'sh',
          ),
          engine: engine,
        );
        gateways[t.id] = gateway;
        app.terminals.attach(t, focus: false);
        return t.id;
      },
    );
    app = OrchestrationSession(
      id: id,
      projectId: 'same-worktree',
      path: '/worktree/$id.orchestration',
      controller: controller,
      onOpenFile: openFile,
      onCloseTerminal: closeTerminal,
      onStartCli: (boxId) async {
        startedBoxes.add(
          app.context.graphBoxes.singleWhere((box) => box.id == boxId),
        );
        return Success(boxId);
      },
    );
    disk = OrchestrationDocument(
      boxes: [
        for (final name in ['one', 'two'])
          OrchestrationBox(
            box: GraphBox(
              id: name,
              title: '$id-$name',
              role: '',
              harness: '',
              model: '',
              position: graphFixture
                  ? Offset(name == 'one' ? 0 : 260, 0)
                  : Offset.zero,
            ),
          ),
      ],
    ).encode();
  }
  final gateways = <String, AttachmentTerminalGateway>{};
  final startedBoxes = <GraphBox>[];
  String disk = '';
  late final OrchestrationSession app;
}

Widget _keyboardHost(Widget child) => ModularApp(
  module: createModule(register: (_) {}),
  provide: (scope) => scope
    ..addChangeNotifier<SettingsController>(
      () => SettingsController(_Settings()),
    )
    ..addChangeNotifier<EditorMenuBridge>(() => EditorMenuBridge()),
  child: TranslationProvider(
    child: ShadcnApp(
      theme: buildTheme(brightness: Brightness.dark),
      popoverHandler: const AppPopoverOverlayHandler(),
      menuHandler: const AppPopoverOverlayHandler(),
      tooltipHandler: const AppPopoverOverlayHandler(),
      builder: (context, child) {
        final tokens = buildTokens(
          brightness: Brightness.dark,
          settings: const AppSettings(),
        );
        return CockpitTheme(
          colors: tokens.colors,
          typo: tokens.typo,
          syntax: tokens.syntax,
          terminal: tokens.terminal,
          child: child!,
        );
      },
      home: child,
    ),
  ),
);

class _UnusedMetrics implements ProcessMetricsProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  Future<_Fixture> open(WidgetTester tester) async {
    final fixture = _Fixture(
      'coesao',
      TerminalEngine.xterm,
      graphFixture: true,
    );
    addTearDown(fixture.app.dispose);
    await fixture.app.controller.load();
    await tester.pumpWidget(
      _keyboardHost(
        OrchestrationView(
          session: fixture.app,
          active: true,
          processMetrics: _UnusedMetrics(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return fixture;
  }

  Finder graphCard(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byWidgetPredicate(
      (widget) => widget.runtimeType.toString() == '_GraphBoxCard',
    ),
  );

  testWidgets('secondary click in graph opens the box menu', (tester) async {
    final fixture = await open(tester);
    fixture.app.context.setWorkspaceView(OrchestrationViewMode.graph);
    await tester.pumpAndSettle();
    final box = find
        .descendant(
          of: graphCard('coesao-two'),
          matching: find.text('coesao-two'),
        )
        .hitTestable();
    expect(box, findsOneWidget, reason: 'The target graph box must be visible');
    await tester.tap(
      box,
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(
      find.text(t.cockpit.paneView.copyId),
      findsOneWidget,
      reason:
          'A secondary click on the graph box should open the same menu as the list',
    );
    final rename = t.cockpit.paneView.rename;
    await tester.tap(find.text(rename));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      'Second graph shell',
    );
    await tester.tap(
      find.descendant(of: dialog, matching: find.text(rename)).last,
    );
    await tester.pumpAndSettle();
    expect(
      OrchestrationDocument.parse(
        fixture.disk,
      ).boxes.map((entry) => entry.box.title),
      ['coesao-one', 'Second graph shell'],
    );
    await tester.pumpWidget(const SizedBox());
    unawaited(fixture.app.dispose());
  });

  testWidgets('individual PTY disconnect matches in list and graph', (
    tester,
  ) async {
    final fixture = await open(tester);
    final terminal = fixture.app.terminals.session('coesao-two')!;
    terminal.applyClaudeStatus(
      status: TerminalStatus.working,
      isTurnStart: true,
    );
    final gateway =
        fixture.gateways[terminal.id]! as RecoverableAttachmentTerminalGateway;
    gateway.disconnect();
    await tester.pumpAndSettle();
    expect(terminal.transportDisconnected, isTrue);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('box-row-two')),
        matching: find.text(t.workspaceView.disconnected),
      ),
      findsOneWidget,
      reason: 'The list reports the PTY disconnection',
    );
    fixture.app.context.setWorkspaceView(OrchestrationViewMode.graph);
    await tester.pumpAndSettle();
    final card = graphCard('coesao-two');
    expect(card, findsOneWidget);
    final labels = tester
        .widgetList<Text>(
          find.descendant(of: card, matching: find.byType(Text)),
        )
        .map((label) => label.data)
        .toList();
    expect(
      labels,
      contains(t.workspaceView.disconnected),
      reason: 'The graph should reflect the same PTY disconnection as the list',
    );
    gateway.reconnect();
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: card, matching: find.text(t.workspaceView.working)),
      findsOneWidget,
      reason: 'Reconnection should restore the active state',
    );
    await tester.pumpWidget(const SizedBox());
    unawaited(fixture.app.dispose());
  });
  testWidgets('ordinary shell does not show Start CLI', (tester) async {
    final fixture = _Fixture('ordinary-shell', TerminalEngine.xterm);
    addTearDown(fixture.app.dispose);
    await fixture.app.controller.load();
    final session = fixture.app.terminals.session('ordinary-shell-one')!;
    expect(session.isPlainShell, isTrue);
    await tester.pumpWidget(
      _keyboardHost(
        TerminalSessionView(
          session: session,
          active: true,
          focused: true,
          focusRevision: 0,
          onFocus: () {},
          onOpenFile: (_, {line}) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(t.workspaceView.tool), findsNothing);
    expect(find.text(t.workspaceView.startCli), findsNothing);
    await tester.pumpWidget(const SizedBox());
    unawaited(fixture.app.dispose());
  });

  testWidgets('plain shell launches the selected CLI with default options', (
    tester,
  ) async {
    final fixture = _Fixture(
      'shell-cli',
      TerminalEngine.xterm,
      launchQueue: ManagedAgentLaunchQueue(underPressure: () => false),
    );
    addTearDown(fixture.app.dispose);
    await fixture.app.controller.load();
    final id = '${fixture.app.id}-one';
    fixture.app.context.focusTerminalTab(id);
    await tester.pumpWidget(
      _keyboardHost(
        OrchestrationTerminalsView(
          session: fixture.app,
          active: true,
          focused: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final start = find.ancestor(
      of: find.text(t.workspaceView.startCli),
      matching: find.byType(OutlineButton),
    );
    expect(tester.widget<OutlineButton>(start).onPressed, isNull);
    await tester.tap(find.text(t.workspaceView.tool));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claude Code'));
    await tester.pumpAndSettle();
    expect(fixture.gateways[id]!.text, isEmpty);
    await tester.tap(start);
    await tester.pump();
    expect(fixture.gateways[id]!.text, 'claude\r');
    expect(tester.widget<OutlineButton>(start).onPressed, isNull);
    expect(fixture.gateways['${fixture.app.id}-two']!.text, isEmpty);
    expect(fixture.app.context.graphBoxForTab(id)!.harness, isEmpty);
    // The Windows launch queue paces successive admissions by one second.
    await tester.pump(const Duration(seconds: 1));
    fixture.app.terminals
        .session(id)!
        .applyClaudeStatus(status: TerminalStatus.working, isTurnStart: true);
    await tester.pump();
    expect(start, findsNothing);
    await tester.pumpWidget(const SizedBox());
    unawaited(fixture.app.dispose());
  });

  for (final engine in TerminalEngine.values) {
    testWidgets(
      'ORC terminal launcher uses the configured role and model on $engine',
      (tester) async {
        final fixture = _Fixture(
          'role-launch',
          engine,
          launchQueue: ManagedAgentLaunchQueue(underPressure: () => false),
        );
        addTearDown(fixture.app.dispose);
        await fixture.app.controller.load();
        const role = 'Revise os arquivos.\nAguarde uma solicitação.';
        await fixture.app.context.configureBox(
          'one',
          title: 'Reviewer',
          role: role,
          harness: 'claude',
          model: 'sonnet',
          directory: '.',
        );
        const id = 'role-launch-one';
        fixture.app.context.focusTerminalTab(id);
        await tester.pumpWidget(
          _keyboardHost(
            OrchestrationTerminalsView(
              session: fixture.app,
              active: true,
              focused: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(t.workspaceView.tool));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Claude Code'));
        await tester.pumpAndSettle();
        final gateway = fixture.gateways[id]!;
        expect(gateway.text, isEmpty);
        await tester.tap(find.text(t.workspaceView.startCli));
        await tester.pumpAndSettle();
        final profile = fixture.app.context.session(id)!.profile;
        expect(
          gateway.text,
          '${orchestrationCliCommand('claude --model sonnet', role, profile)}\r',
        );
        expect(fixture.gateways['role-launch-two']!.text, isEmpty);
        await tester.pumpWidget(const SizedBox());
        unawaited(fixture.app.dispose());
        await tester.pump(const Duration(seconds: 1));
      },
    );
  }

  test('saved ORC layout booleans migrate to right or below', () {
    final restored = OrchestrationPresentation.fromJson({
      'terminalBesideList': false,
      'terminalBesideOverview': true,
    });
    expect(restored.listTerminalPosition, OrchestrationTerminalPosition.below);
    expect(restored.graphTerminalPosition, OrchestrationTerminalPosition.right);
  });

  testWidgets(
    'ORC offers three positions and preserves the selected terminal',
    (tester) async {
      final fixture = _Fixture('position', TerminalEngine.xterm);
      addTearDown(fixture.app.dispose);
      await fixture.app.controller.load();
      final originalDocument = fixture.disk;
      await tester.pumpWidget(
        _keyboardHost(
          OrchestrationView(
            session: fixture.app,
            active: true,
            processMetrics: _UnusedMetrics(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final row = find.byKey(const ValueKey('box-row-one'));
      final empty = find.text(t.workspaceView.selectBox);
      expect(
        tester.getRect(empty).left,
        greaterThan(tester.getRect(row).right),
      );
      await tester.tap(find.text('position-one'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      final terminal = find.byType(TerminalSessionView);
      final originalView = tester.element(terminal);
      final area = find.byType(OrchestrationDocumentArea);
      final beside = tester.getRect(area);
      expect(beside.left, greaterThanOrEqualTo(tester.getRect(row).right));
      final divider = find.byWidgetPredicate(
        (widget) => widget is PaneDivider && widget.dir == SplitDir.vertical,
      );
      await tester.drag(divider, const Offset(-60, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(area).width, greaterThan(beside.width));
      expect(tester.element(terminal), same(originalView));
      expect(
        OrchestrationPresentation.fromJson(
          fixture.app.context.presentation.toJson(),
        ).sideTerminalFraction,
        greaterThan(.6),
      );
      expect(fixture.disk, originalDocument);
      await tester.drag(divider, const Offset(300, 0));
      await tester.pumpAndSettle();
      final minimum = tester.getSize(area).width;
      await tester.drag(divider, const Offset(-36, 0));
      await tester.pumpAndSettle();
      expect(tester.getSize(area).width, greaterThan(minimum));
      final control = find.byKey(
        const ValueKey('orchestration-terminal-position'),
      );
      Future<void> choose(String label) async {
        await tester.tap(control);
        await tester.pumpAndSettle();
        expect(find.text(t.orchestration.terminalLeft), findsOneWidget);
        expect(find.text(t.orchestration.terminalRight), findsOneWidget);
        expect(find.text(t.orchestration.terminalBelow), findsOneWidget);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await choose(t.orchestration.terminalLeft);
      expect(
        tester.getRect(area).right,
        lessThanOrEqualTo(tester.getRect(row).left),
      );
      expect(tester.element(terminal), same(originalView));
      final leftWidth = tester.getSize(area).width;
      await tester.drag(divider, const Offset(36, 0));
      await tester.pumpAndSettle();
      expect(tester.getSize(area).width, greaterThan(leftWidth));

      await choose(t.orchestration.terminalBelow);
      expect(tester.getTopLeft(area).dy, greaterThan(beside.top));
      expect(tester.element(terminal), same(originalView));
      expect(
        OrchestrationPresentation.fromJson(
          fixture.app.context.presentation.toJson(),
        ).listTerminalPosition,
        OrchestrationTerminalPosition.below,
      );
      await choose(t.orchestration.terminalRight);
      expect(
        tester.getRect(area).left,
        greaterThanOrEqualTo(tester.getRect(row).right),
      );
      expect(tester.element(terminal), same(originalView));
      await tester.tap(find.text(t.workspaceView.graph).last);
      await tester.pumpAndSettle();
      expect(tester.element(terminal), same(originalView));
      expect(tester.getTopLeft(area).dy, greaterThan(beside.top));
      await choose(t.orchestration.terminalLeft);
      expect(tester.getRect(area).left, 0);
      expect(tester.getSize(area).width, lessThan(800));
      final restored = OrchestrationPresentation.fromJson(
        fixture.app.context.presentation.toJson(),
      );
      expect(
        restored.listTerminalPosition,
        OrchestrationTerminalPosition.right,
      );
      expect(
        restored.graphTerminalPosition,
        OrchestrationTerminalPosition.left,
      );
      expect(fixture.disk, originalDocument);
      expect(tester.element(terminal), same(originalView));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      unawaited(fixture.app.dispose());
    },
  );

  for (final engine in TerminalEngine.values) {
    testWidgets(
      '${engine.name}: narrow ORC gives its terminal the full width',
      (tester) async {
        final fixture = _Fixture('narrow', engine);
        addTearDown(fixture.app.dispose);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.binding.setSurfaceSize(const Size(1000, 500));
        await fixture.app.controller.load();
        fixture.app.context.openBoxInTerminals('one');
        await tester.pumpWidget(
          _keyboardHost(
            OrchestrationView(
              session: fixture.app,
              active: true,
              focused: true,
              processMetrics: _UnusedMetrics(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final terminal = find.byType(TerminalSessionView);
        final originalView = tester.element(terminal);
        final row = find.byKey(const ValueKey('box-row-one'));
        final area = find.byType(OrchestrationDocumentArea);
        final wide = tester.getRect(area);
        final saved = fixture.app.context.presentation.toJson();
        final originalDocument = fixture.disk;

        await tester.binding.setSurfaceSize(const Size(480, 340));
        await tester.pumpAndSettle();
        final control = find.byKey(
          const ValueKey('orchestration-terminal-position'),
        );
        await tester.tap(control);
        await tester.pumpAndSettle();
        MenuButton item(String label) => tester.widget(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(MenuButton),
          ),
        );
        expect(item(t.orchestration.terminalLeft).enabled, isFalse);
        expect(item(t.orchestration.terminalRight).enabled, isFalse);
        expect(item(t.orchestration.terminalBelow).enabled, isTrue);
        await tester.tapAt(const Offset(100, 120));
        await tester.pumpAndSettle();
        expect(tester.getSize(area).width, 480);
        expect(
          tester.getRect(area).top,
          greaterThan(tester.getRect(row).bottom),
        );
        expect(tester.element(terminal), same(originalView));
        expect(fixture.app.context.presentation.toJson(), saved);

        fixture.app.context.setWorkspaceView(OrchestrationViewMode.graph);
        fixture.app.context.updatePresentation(
          fixture.app.context.presentation.copyWith(
            graphTerminalPosition: OrchestrationTerminalPosition.left,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(area).width, 480);
        expect(tester.element(terminal), same(originalView));

        fixture.app.context.setWorkspaceView(OrchestrationViewMode.boxes);
        await tester.binding.setSurfaceSize(const Size(1000, 500));
        await tester.pumpAndSettle();
        expect(tester.widget<IconButton>(control).onPressed, isNotNull);
        expect(tester.getRect(area), wide);
        expect(tester.element(terminal), same(originalView));
        expect(fixture.app.context.presentation.sideTerminalFraction, .6);
        expect(fixture.disk, originalDocument);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        unawaited(fixture.app.dispose());
      },
    );
  }

  testWidgets('remove from ORC is available for an unbound box', (
    tester,
  ) async {
    final fixture = _Fixture('missing', TerminalEngine.xterm);
    addTearDown(fixture.app.dispose);
    await fixture.app.controller.load();
    final terminal = fixture.app.terminals.detach('missing-two')!;
    unawaited(terminal.dispose());
    await tester.pumpWidget(
      _keyboardHost(
        OrchestrationView(
          session: fixture.app,
          active: true,
          processMetrics: _UnusedMetrics(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('box-row-two')),
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.orchestration.removeBox));
    await tester.pumpAndSettle();
    expect(
      OrchestrationDocument.parse(fixture.disk).boxes.single.box.id,
      'one',
    );
    expect(find.byKey(const ValueKey('box-row-two')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    unawaited(fixture.app.dispose());
  });

  testWidgets('closed terminals remain removable from the ORC', (tester) async {
    final fixture = _Fixture('ended', TerminalEngine.xterm);
    addTearDown(fixture.app.dispose);
    await fixture.app.controller.load();
    final tabId = fixture.app.controller.bindings['two']!;
    unawaited(fixture.gateways[tabId]!.kill());
    await tester.pump();
    expect(fixture.app.context.session(tabId)!.hasExited, isTrue);
    await tester.pumpWidget(
      _keyboardHost(
        OrchestrationView(
          session: fixture.app,
          active: true,
          processMetrics: _UnusedMetrics(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('box-row-two')),
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.orchestration.removeBox));
    await tester.pumpAndSettle();
    expect(fixture.app.context.session(tabId), isNull);
    expect(
      OrchestrationDocument.parse(fixture.disk).boxes.single.box.id,
      'one',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    unawaited(fixture.app.dispose());
  });

  testWidgets('handoff keeps its actions visible in a short ORC window', (
    tester,
  ) async {
    final fixture = _Fixture('handoff', TerminalEngine.xterm, remote: true);
    addTearDown(fixture.app.dispose);
    await fixture.app.controller.load();
    final terminal = fixture.app.context.session('handoff-two')!;
    terminal.observeRemoteHookHarness(AgentHarness.codex);
    expect(
      await terminal.startCliCommand('claude'),
      isA<Failure<String, String>>(),
    );
    expect(fixture.gateways[terminal.id]!.bytes, isEmpty);
    await tester.pumpWidget(
      _keyboardHost(
        OrchestrationView(
          session: fixture.app,
          active: true,
          processMetrics: _UnusedMetrics(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('box-row-two')),
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(find.text(t.workspaceView.startCli), findsNothing);
    await tester.tap(find.text(t.workspaceView.handoff));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(540, 280));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpAndSettle();
    expect(find.text(t.workspaceView.handoffTitle), findsOneWidget);
    expect(find.text(t.workspaceView.handoff).hitTestable(), findsOneWidget);
    expect(find.text(t.workspaceView.cancel).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(t.workspaceView.cancel));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    unawaited(fixture.app.dispose());
  });

  testWidgets('terminal row menu acts on the clicked orchestration box', (
    tester,
  ) async {
    final closed = <String>[];
    final fixture = _Fixture(
      'menu',
      TerminalEngine.xterm,
      closeTerminal: (id) async {
        closed.add(id);
        return Success(id);
      },
    );
    addTearDown(fixture.app.dispose);
    await fixture.app.controller.load();
    fixture.app.context.setWorkspaceView(OrchestrationViewMode.boxes);
    await tester.pumpWidget(
      _keyboardHost(
        OrchestrationView(
          session: fixture.app,
          active: true,
          processMetrics: _UnusedMetrics(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final tr = t.cockpit.paneView;

    Future<void> openMenu() async {
      await tester.tap(
        find.byKey(const ValueKey('box-row-two')),
        buttons: kSecondaryMouseButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
    }

    await openMenu();
    expect(find.text(tr.copyId), findsOneWidget);
    expect(find.text(tr.restartTab), findsOneWidget);
    expect(find.text(tr.closeTabsToTheRight), findsNothing);
    await tester.tap(find.text(tr.rename));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      'Second shell',
    );
    await tester.tap(
      find.descendant(of: dialog, matching: find.text(tr.rename)).last,
    );
    await tester.pumpAndSettle();
    expect(
      OrchestrationDocument.parse(
        fixture.disk,
      ).boxes.map((box) => box.box.title),
      ['menu-one', 'Second shell'],
    );

    fixture.app.context.selectWorkspaceBox('two');
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Second shell').last,
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr.closeOtherTabs));
    await tester.pumpAndSettle();
    expect(find.text(tr.closeTabsTitle), findsOneWidget);
    expect(closed, isEmpty);
    await tester.tap(find.text(tr.close));
    await tester.pumpAndSettle();
    expect(closed, ['menu-one']);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    unawaited(fixture.app.dispose());
  });

  for (final mode in OrchestrationViewMode.values) {
    testWidgets('new terminal exposes Start CLI in ${mode.name}', (
      tester,
    ) async {
      final fixture = _Fixture('start-cli', TerminalEngine.xterm);
      await tester.binding.setSurfaceSize(const Size(540, 360));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      addTearDown(fixture.app.dispose);
      await fixture.app.controller.load();
      fixture.app.context.setWorkspaceView(mode);
      await tester.pumpWidget(
        _keyboardHost(
          OrchestrationView(
            session: fixture.app,
            active: true,
            processMetrics: _UnusedMetrics(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find
            .byWidgetPredicate(
              (widget) =>
                  widget is AppTooltip &&
                  widget.message == t.workspaceView.newTerminal,
            )
            .hitTestable(),
      );
      await tester.pumpAndSettle();

      final inspector = find.byType(WorkspaceBoxInspector);
      expect(inspector, findsOneWidget);
      final form = tester.widget<WorkspaceBoxInspector>(inspector);
      expect(form.box.title, 'Terminal 3');
      expect(fixture.startedBoxes, isEmpty);
      expect(fixture.app.terminals.sessions, hasLength(3));

      final start = find.descendant(
        of: inspector,
        matching: find.ancestor(
          of: find.text(t.workspaceView.startCli),
          matching: find.byType(OutlineButton),
        ),
      );
      expect(tester.widget<OutlineButton>(start).onPressed, isNull);
      final tool = find.descendant(of: inspector, matching: find.text('codex'));
      await tester.ensureVisible(tool);
      await tester.tap(tool);
      await tester.pumpAndSettle();
      await tester.tap(start);
      await tester.pumpAndSettle();

      expect(fixture.startedBoxes, hasLength(1));
      expect(fixture.startedBoxes.single.id, form.box.id);
      expect(fixture.startedBoxes.single.harness, 'codex');
      expect(fixture.app.terminals.sessions, hasLength(3));
      expect(inspector, findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      unawaited(fixture.app.dispose());
    });
  }

  for (final engine in TerminalEngine.values) {
    testWidgets(
      'owned file presentation preserves $engine terminal identity and keyboard',
      (tester) async {
        final host = WorktreeDocumentHost(
          workspaceRoot: '/worktree',
          changes: _FileChanges(),
          files: _DocumentFiles(),
          remote: true,
          available: () => true,
        );
        final fixture = _Fixture(
          'file-${engine.name}',
          engine,
          openFile: (terminal, file, {line}) async => Success(
            OrchestrationFilePresentation(
              id: 'private-file',
              path: file,
              terminalId: terminal.id,
              host: host,
              line: line,
            ),
          ),
        );
        await fixture.app.controller.load();
        fixture.app.setPresentationActive(true);
        fixture.app.context.focusTerminalTab('${fixture.app.id}-one');
        await tester.pumpWidget(
          _keyboardHost(
            OrchestrationDocumentArea(
              session: fixture.app,
              active: true,
              focused: true,
            ),
          ),
        );
        await tester.pump();
        fixture.app.terminals.splitTab(
          '${fixture.app.id}-two',
          SplitDir.vertical,
          anchorPaneId: fixture.app.terminals
              .paneOf('${fixture.app.id}-one')!
              .id,
        );
        fixture.app.context.focusTerminalTab('${fixture.app.id}-one');
        await tester.pump();
        final originalTree = fixture.app.terminals.tree;
        final originalModels = fixture.app.terminals.sessions.values.toList();
        final states = {
          for (final terminal in originalModels)
            terminal.id: tester.state(
              find.byKey(
                ValueKey((fixture.app.id, terminal.id)),
                skipOffstage: false,
              ),
            ),
        };
        final source = originalModels.first.id;
        expect(
          await fixture.app.openFile(source, '/worktree/note.txt'),
          isA<Success<String, String>>(),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(fixture.app.terminals.active, isFalse);
        expect(
          find.byType(TerminalSessionView, skipOffstage: false),
          findsNWidgets(2),
        );
        for (final terminal in originalModels) {
          expect(
            tester.state(
              find.byKey(
                ValueKey((fixture.app.id, terminal.id)),
                skipOffstage: false,
              ),
            ),
            same(states[terminal.id]),
          );
        }
        fixture.app.context.revealBox('two', focus: false);
        await tester.pump();
        expect(fixture.app.fileVisible, isFalse);
        expect(fixture.app.filePresentation, isNotNull);
        expect(fixture.app.terminals.keyboardTabId, isNull);
        fixture.app.showFile();
        await tester.pump();
        await tester.tap(
          find.byKey(ValueKey('owned-file-close-${fixture.app.id}')),
        );
        await tester.pump();
        await tester.pump();
        expect(fixture.app.filePresentation, isNull);
        expect(fixture.app.terminals.active, isTrue);
        expect(fixture.app.terminals.sessions.values.toList(), originalModels);
        expect(fixture.app.terminals.tree!.id, originalTree!.id);
        for (final terminal in originalModels) {
          expect(
            tester.state(
              find.byKey(
                ValueKey((fixture.app.id, terminal.id)),
                skipOffstage: false,
              ),
            ),
            same(states[terminal.id]),
          );
        }
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(fixture.gateways[source]!.text, '\r');
        expect(fixture.gateways['${fixture.app.id}-two']!.text, isEmpty);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        addTearDown(() => fixture.app.dispose());
      },
    );
  }

  for (final engine in TerminalEngine.values) {
    testWidgets(
      '${engine.name}: Ctrl-Tab stays internal and input reaches the selected terminal',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final a = _Fixture('keyboard-a', engine),
            b = _Fixture('keyboard-b', engine);
        addTearDown(() async {
          await Future.wait([a.app.dispose(), b.app.dispose()]);
        });
        await Future.wait([a.app.controller.load(), b.app.controller.load()]);
        a.app.context.openBoxInTerminals('one');
        b.app.context.openBoxInTerminals('one');
        await tester.pumpWidget(
          _keyboardHost(
            Row(
              children: [
                Expanded(
                  child: OrchestrationTerminalsView(
                    session: a.app,
                    active: true,
                    focused: true,
                  ),
                ),
                Expanded(
                  child: OrchestrationTerminalsView(
                    session: b.app,
                    active: true,
                    focused: false,
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final otherTree = b.app.terminals.tree;
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(a.app.terminals.keyboardTabId, 'keyboard-a-two');
        expect(a.app.context.selectedWorkspaceBox?.id, 'two');
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(a.gateways['keyboard-a-two']!.text, '\r');
        expect(a.gateways['keyboard-a-one']!.text, isEmpty);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(a.app.terminals.keyboardTabId, 'keyboard-a-one');
        expect(b.app.terminals.tree, same(otherTree));
        expect(b.app.terminals.keyboardTabId, 'keyboard-b-one');
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        expect(a.gateways['keyboard-a-one']!.text, '\r');
        expect(a.gateways['keyboard-a-two']!.text, '\r');
        for (final gateway in b.gateways.values) {
          expect(gateway.text, isEmpty);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );
  }
}

class _DocumentFiles implements FileService {
  @override
  Future<Uint8List> read(String path, {int maxBytes = 8 * 1024 * 1024}) async =>
      Uint8List.fromList(utf8.encode('owned file'));
  @override
  Future<void> write(String path, Uint8List bytes) async {}
  @override
  Future<List<FileEntry>> list(String path) async => [];
  @override
  Future<String> home() async => '/worktree';
}

class _FileChanges implements FileChangeWatcher {
  @override
  Stream<void> watchFile(String path) => const Stream.empty();
  @override
  Stream<void> watchFolder(String path) => const Stream.empty();
}
