import 'dart:io';
import 'package:cockpit/app/cockpit/ui/viewmodels/cockpit_viewmodel.dart';
import 'package:cockpit/app/cockpit/ui/widgets/workspace_empty_view.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:cockpit/app/cockpit/data/agent_history.dart';
import 'package:cockpit/app/cockpit/data/tasks/task_discovery_impl.dart';
import 'package:cockpit/app/cockpit/data/tasks/tools/dev_tool_registry.dart';
import 'package:cockpit/app/cockpit/data/tasks/tools/task_device_coordinator.dart';
import 'package:cockpit/app/cockpit/domain/contracts/dev_tool.dart';
import 'package:cockpit/app/cockpit/domain/entities/task_definition.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/tasks_viewmodel.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/workspace_agent_history.dart';
import 'package:cockpit/app/core/domain/entities/harness.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import '../tasks/tasks_workspace_import_test.dart'
    show IdleTaskRunner, NoDevices, taskConfig;

class _Discovery extends TaskDiscoveryImpl {
  _Discovery() : super(const []);
  int calls = 0;
  @override
  Future<List<TaskDefinition>> discover(String cwd, {String? workspaceId}) {
    calls++;
    return super.discover(cwd, workspaceId: workspaceId);
  }
}

class _Cockpit extends ChangeNotifier implements CockpitViewModel {
  final rows = ValueNotifier<List<RecentAgentSession>>(
    List.generate(
      260,
      (i) => (
        id: 'id$i',
        harness: HarnessKind.codex,
        title: 'Session $i',
        cwd: '/repo',
        tabId: null,
        activity: DateTime.now(),
      ),
    ),
  );
  String? opened;
  HarnessSpec? started;
  @override
  void startAgentSession(String projectId, String paneId, HarnessSpec agent) {
    expect(projectId, 'workspace');
    expect(paneId, 'pane');
    started = agent;
  }

  @override
  String get selectedProjectId => 'workspace';
  @override
  String projectRootOf(String id) => '/repo';
  @override
  List<String> rootsOf(String id) => ['/repo'];
  @override
  Never? projectById(String? id) => null;
  @override
  Future<void> loadAgentHistory(String id) async {}
  @override
  ValueNotifier<List<RecentAgentSession>> recentAgentSessions(String id) =>
      rows;
  @override
  void openRecentAgentSession(
    String projectId,
    String paneId,
    RecentAgentSession session,
  ) {
    opened = session.id;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory home;
  setUp(() => home = Directory.systemTemp.createTempSync('empty-state-'));
  tearDown(() => home.deleteSync(recursive: true));

  void write(String path, String body) {
    final file = File('${home.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(body);
  }

  void index(String path, String sql) {
    write(path, '');
    final db = sqlite3.open('${home.path}/$path');
    db.execute(sql);
    db.close();
  }

  test('shared discovery survives rapid switches, even while pending', () async {
    final discovery = _Discovery();
    final vm = TasksViewModel(
      discovery,
      IdleTaskRunner(),
      TaskDeviceCoordinatorImpl(
        DevToolRegistry(const []),
        NoDevices(),
        HostOs.linux,
      ),
    );
    addTearDown(vm.dispose);
    for (final id in ['root', 'tree']) {
      write('$id/.cockpit/tasks.json', taskConfig.replaceAll('API', id));
    }
    Future<void> show(String id) =>
        vm.loadFor('${home.path}/$id', workspaceId: id);
    await Future.wait([show('root'), show('tree'), show('root')]);
    expect(vm.tasks.single.label, 'root');
    final clock = Stopwatch()..start();
    for (var i = 0; i < 100; i++) {
      final id = i.isEven ? 'tree' : 'root';
      await show(id);
      await show(id);
      expect(vm.loading, isFalse);
      expect(vm.tasks.single.label, id);
    }
    debugPrint(
      '100 warm task switches + 100 repeated panel loads: ${clock.elapsedMicroseconds} us',
    );
    expect(discovery.calls, 2);
    write('tree/.cockpit/tasks.json', taskConfig);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    await show('tree');
    expect(vm.tasks.single.label, 'API');
    expect(discovery.calls, 3);
  });

  test(
    'seven local histories, exact roots, live deduplication and ordering',
    () async {
      index('.codex/state_5.sqlite', """
      CREATE TABLE threads(id,cwd,title,updated_at,archived);
      INSERT INTO threads VALUES ('old','/repo','saved',100,0),
      ('tree','/repo/tree','other',200,0),('gone','/repo','gone',300,1);
    """);
      index('.local/share/opencode/opencode.db', """
      CREATE TABLE session(id,directory,title,time_updated,parent_id,time_archived);
      INSERT INTO session VALUES ('ses_1','/repo','open',1000,NULL,NULL);
    """);
      index('.gemini/antigravity-cli/conversation_summaries.db', """
      CREATE TABLE conversation_summaries(conversation_id,title,last_modified_time,workspace_uris);
      INSERT INTO conversation_summaries VALUES ('agy','agent','2026-01-01','["file:///repo"]');
    """);
      write('.copilot/session-state/co/workspace.yaml', 'id: co\ncwd: /repo\n');
      write('.copilot/session-state/co/events.jsonl', '{}');
      write(
        '.cursor/projects/repo/agent-transcripts/c/c.jsonl',
        '{"role":"user","message":{"content":"hello"}}',
      );
      write(
        '.claude/projects/-repo/a.jsonl',
        '{"cwd":"/repo","message":{"role":"user","content":"hi"}}',
      );
      write(
        '.pi/agent/sessions/--repo--/date_p.jsonl',
        '{"type":"session","cwd":"/repo","id":"p"}',
      );
      Future<List<RecentAgentSession>> history(String path) =>
          readAgentHistory({path}, environment: {'HOME': home.path});
      final saved = await history('/repo');
      expect(saved.map((r) => r.harness), unorderedEquals(HarnessKind.values));
      expect((await history('/repo/tree')).single.id, 'tree');
      final state = WorkspaceAgentHistory();
      addTearDown(state.dispose);
      state.saved = saved;
      state.live['tab'] = (
        id: 'old',
        harness: HarnessKind.codex,
        title: 'shell',
        cwd: '/repo',
        tabId: 'tab',
        activity: DateTime.now().add(const Duration(days: 1)),
      );
      state.publish();
      expect(state.rows.value.length, 7);
      expect(state.rows.value.first.title, 'saved');
      expect(state.rows.value.first.tabId, 'tab');
      expect(state.rows.value.last.id, 'ses_1');
      expect(HarnessKind.codex.resume('id; echo bad'), isNull);
    },
  );
  test('Cursor collapses separators in hidden worktree paths', () async {
    const root = '/remote_pi/.worktrees/feat/empty-state';
    write(
      '.cursor/projects/remote-pi-worktrees-feat-empty-state/agent-transcripts/c/c.jsonl',
      '{"role":"user","message":{"content":"Review worktree"}}',
    );
    final rows = await readAgentHistory(
      {root},
      environment: {'HOME': home.path},
    );
    expect(rows.single.harness, HarnessKind.cursor);
    expect(rows.single.cwd, root);
    expect(rows.single.title, 'Review worktree');
  });

  test('Cursor metadata is excluded before truncation', () {
    expect(
      agentTitle(
        '<manually_attached_skills>internal</manually_attached_skills>'
        '<timestamp>Sunday</timestamp><user_query>Revisar  a busca</user_query>',
        HarnessKind.cursor,
      ),
      'Revisar a busca',
    );
    expect(
      agentTitle('<timestamp>Sunday</timestamp>', HarnessKind.cursor),
      'Cursor',
    );
  });

  test('only the seven newest sessions across agents survive', () async {
    index('.codex/state_5.sqlite', """
      CREATE TABLE threads(id,cwd,title,updated_at,archived);
      WITH RECURSIVE ids(i) AS (VALUES(1) UNION ALL SELECT i+1 FROM ids WHERE i<30)
      INSERT INTO threads SELECT 'id'||i, '/repo','codex',i,0 FROM ids;
    """);
    write(
      '.cursor/projects/repo/agent-transcripts/c/c.jsonl',
      '{"role":"user","message":{"content":[{"text":"<timestamp>Sun</timestamp>"},{"text":"<user_query>Fix search</user_query>"}]}}',
    );
    final rows = await readAgentHistory(
      {'/repo'},
      environment: {'HOME': home.path},
    );
    expect(rows.length, 7);
    expect(rows.first.title, 'Fix search');
    expect(rows.last.id, 'id25');
  });

  testWidgets('large history is lazy and usable in wide and split panes', (
    tester,
  ) async {
    final cockpit = _Cockpit();
    final tasks = TasksViewModel(
      _Discovery(),
      IdleTaskRunner(),
      TaskDeviceCoordinatorImpl(
        DevToolRegistry(const []),
        NoDevices(),
        HostOs.linux,
      ),
    );
    await tester.runAsync(
      () => tasks.loadFor('/repo', workspaceId: 'workspace'),
    );
    final width = ValueNotifier(960.0);
    var terminals = 0;
    await tester.pumpWidget(
      TranslationProvider(
        child: ModularApp(
          module: createModule(register: (_) {}),
          provide: (scope) => scope
            ..addChangeNotifier<CockpitViewModel>(() => cockpit)
            ..addChangeNotifier<TasksViewModel>(() => tasks),
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: Center(
                child: ValueListenableBuilder(
                  valueListenable: width,
                  builder: (context, value, _) => SizedBox(
                    width: value,
                    height: 520,
                    child: WorkspaceEmptyView(
                      projectId: 'workspace',
                      paneId: 'pane',
                      onOpenTerminal: () => terminals++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final size in [960.0, 320.0, 960.0]) {
      width.value = size;
      await tester.pumpAndSettle();
      expect(find.text('Session 0'), findsOneWidget);
      expect(find.text('Session 259'), findsNothing);
      await tester.tap(find.text('Session 0'));
      expect(cockpit.opened, 'id0');
      await tester.tap(find.text(t.cockpit.workspaceEmpty.openTerminal));
      expect(tester.takeException(), isNull);
    }
    expect(terminals, 3);
    expect(find.text('Session 6'), findsOneWidget);
    expect(find.text('Session 7'), findsNothing);
    final previous = cockpit.rows.value;
    cockpit.rows.value = [];
    await tester.pumpAndSettle();
    for (final spec in HarnessCatalog.specs.values) {
      await tester.tap(find.text(spec.label));
      expect(cockpit.started, spec);
    }
    cockpit.rows.value = previous;
    await tester.pumpAndSettle();
    expect(find.text('Session 0'), findsOneWidget);
    expect(find.text('Codex'), findsNothing);
  });
}
