import '../../domain/entities/task_definition.dart';
import 'package:cockpit/app/cockpit/data/agent_history.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/cockpit_viewmodel.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/tasks_viewmodel.dart';
import 'package:cockpit/app/cockpit/ui/widgets/tasks_panel.dart';
import 'package:cockpit/app/core/domain/entities/harness.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/app/core/ui/widgets/hover_tap.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Actions available when a workspace pane has no open content.
class WorkspaceEmptyView extends StatefulWidget {
  const WorkspaceEmptyView({
    super.key,
    required this.projectId,
    required this.paneId,
    required this.onOpenTerminal,
  });

  final String projectId;
  final String paneId;
  final VoidCallback onOpenTerminal;

  @override
  State<WorkspaceEmptyView> createState() => _WorkspaceEmptyViewState();
}

class _WorkspaceEmptyViewState extends State<WorkspaceEmptyView> {
  @override
  Widget build(BuildContext context) {
    final cockpit = context.read<CockpitViewModel>();
    final projectId = widget.projectId;
    final source = context.select<CockpitViewModel, (String, String?, String)>((
      vm,
    ) {
      final project = vm.projectById(projectId);
      return (
        vm.projectRootOf(projectId) ?? '',
        project?.isRemoteTerminal == true
            ? null
            : vm.projectById(project?.parentId)?.path,
        vm.rootsOf(projectId).join('\u0000'),
      );
    });
    final (cwd, parent, roots) = source;
    if (_cwd != cwd || _parent != parent || _roots != roots) {
      _cwd = cwd;
      _parent = parent;
      _roots = roots;
      _ready = false;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || cockpit.selectedProjectId != projectId || _cwd != cwd) {
          return;
        }
        if (cwd.isNotEmpty) {
          context.read<TasksViewModel>().loadFor(
            cwd,
            workspaceId: projectId,
            sourceWorkspaceCwd: parent,
          );
          await cockpit.loadAgentHistory(projectId);
        }
        if (mounted && _cwd == cwd && _roots == roots) {
          setState(() => _ready = true);
        }
      });
    }
    final tasks = context.select<TasksViewModel, List<TaskDefinition>>(
      (vm) => cwd.isNotEmpty && vm.isLoadedFor(projectId, cwd)
          ? vm.tasks
          : const [],
    );
    return ValueListenableBuilder(
      valueListenable: cockpit.recentAgentSessions(projectId),
      builder: (context, sessions, _) =>
          _content(context, cockpit, sessions, tasks),
    );
  }

  bool _ready = false;
  String? _cwd;
  String? _parent;
  String? _roots;

  Widget _content(
    BuildContext context,
    CockpitViewModel cockpit,
    List<RecentAgentSession> sessions,
    List<TaskDefinition> tasks,
  ) {
    final tr = context.t.cockpit;
    final projectId = widget.projectId;
    final paneId = widget.paneId;
    final hasTasks = tasks.isNotEmpty;
    final agents = HarnessCatalog.specs.values;
    final showAgents = sessions.isEmpty && _ready;
    final sessionSection = _Section(
      title: tr.workspaceEmpty.agentSessions,
      count: showAgents
          ? agents.length
          : sessions.length.clamp(0, agentSessionLimit),
      builder: (context, index) {
        if (showAgents) {
          final agent = agents.elementAt(index);
          return HoverTap(
            onTap: () => cockpit.startAgentSession(projectId, paneId, agent),
            child: SizedBox(
              height: 32,
              child: Row(
                children: [
                  _AgentIcon(agent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      agent.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typo.label.copyWith(
                        color: context.colors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        final session = sessions[index];
        return _SessionRow(
          session: session,
          onOpen: () =>
              cockpit.openRecentAgentSession(projectId, paneId, session),
        );
      },
    );
    final taskSection = _Section(
      title: tr.tasksPanel.sectionTasks,
      count: tasks.length,
      builder: (context, index) {
        final task = tasks[index];
        return WorkspaceTaskRow(
          key: ValueKey(task.id),
          def: task,
          workspaceId: projectId,
          paneId: paneId,
        );
      },
    );
    final terminal = Center(
      child: SecondaryButton(
        onPressed: widget.onOpenTerminal,
        density: ButtonDensity.compact,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.terminal, size: 14, color: context.colors.text),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tr.workspaceEmpty.openTerminal,
                  style: context.typo.label.copyWith(
                    color: context.colors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return ColoredBox(
      color: context.colors.panel,
      child: LayoutBuilder(
        builder: (context, bounds) {
          final wide =
              bounds.maxWidth >= (hasTasks ? 768 : 548) &&
              bounds.maxHeight >= 210;
          final sessionWidth = hasTasks ? 250.0 : 280.0;
          final taskWidth = hasTasks ? 280.0 : 310.0;
          final taskHeight = hasTasks ? tasks.length * 30.0 : 0.0;
          final listHeight = taskHeight.clamp(
            showAgents
                ? (agents.length * 32.0).clamp(0.0, 308.0)
                : sessions.length.clamp(0, agentSessionLimit) * 44.0,
            308.0,
          );
          if (wide) {
            final height = (34 + listHeight).clamp(
              110.0,
              bounds.maxHeight - 48,
            );
            return Center(
              child: SizedBox(
                height: height,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: sessionWidth,
                      child: _ColumnDivider(
                        padding: const EdgeInsets.only(right: 12),
                        child: sessionSection,
                      ),
                    ),
                    if (hasTasks)
                      SizedBox(
                        width: taskWidth,
                        child: _ColumnDivider(
                          padding: const EdgeInsets.only(left: 24, right: 8),
                          child: taskSection,
                        ),
                      ),
                    SizedBox(
                      width: 190,
                      child: Padding(
                        padding: const EdgeInsets.only(left: 22),
                        child: terminal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    terminal,
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 342),
                      child: sessionSection,
                    ),
                    if (hasTasks) ...[const SizedBox(height: 12), taskSection],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ColumnDivider extends StatelessWidget {
  const _ColumnDivider({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      border: Border(right: BorderSide(color: context.colors.border)),
    ),
    child: child,
  );
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.count,
    required this.builder,
  });

  final String title;
  final int count;
  final IndexedWidgetBuilder builder;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: 34,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            style: context.typo.label.copyWith(
              fontSize: 11,
              letterSpacing: 0.6,
              color: context.colors.text3,
            ),
          ),
        ),
      ),
      Flexible(
        child: ListView.builder(
          primary: false,
          shrinkWrap: true,
          padding: const EdgeInsets.only(right: 12),
          itemCount: count,
          itemBuilder: builder,
        ),
      ),
    ],
  );
}

class _AgentIcon extends StatelessWidget {
  const _AgentIcon(this.spec);
  final HarnessSpec spec;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    spec.assetPath,
    width: 18,
    height: 18,
    colorFilter: spec.isMonochrome
        ? ColorFilter.mode(context.colors.text2, BlendMode.srcIn)
        : null,
  );
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.session, required this.onOpen});

  final RecentAgentSession session;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final kind = session.harness;
    final spec = HarnessCatalog.specs[kind]!;
    final colors = context.colors;
    final elapsed = DateTime.now().difference(session.activity);
    final tr = context.t.cockpit.fileTreePanel;
    final activity = switch (elapsed) {
      _ when elapsed.inMinutes < 1 => tr.historyNow,
      _ when elapsed.inHours < 1 => tr.historyMinutesAgo(
        count: elapsed.inMinutes,
      ),
      _ when elapsed.inDays < 1 => tr.historyHoursAgo(count: elapsed.inHours),
      _ when elapsed.inDays == 1 => tr.historyYesterday,
      _ => tr.historyDaysAgo(count: elapsed.inDays),
    };
    return HoverTap(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(5),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            _AgentIcon(spec),
            const SizedBox(width: 10),
            if (session.tabId != null) ...[
              Icon(Icons.circle, size: 7, color: colors.online),
              const SizedBox(width: 5),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.title.isEmpty ? spec.label : session.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typo.label.copyWith(
                      color: colors.text,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    activity,
                    style: context.typo.label.copyWith(color: colors.text3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
