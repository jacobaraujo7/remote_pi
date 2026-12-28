import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:io';

import 'package:cockpit/app/cockpit/domain/contracts/task_device_coordinator.dart';
import 'package:cockpit/app/cockpit/domain/contracts/dev_tool.dart';
import 'package:cockpit/app/cockpit/domain/contracts/task_discovery.dart';
import 'package:cockpit/app/cockpit/domain/contracts/task_runner_gateway.dart';
import 'package:cockpit/app/cockpit/domain/entities/gallery_template.dart';
import 'package:cockpit/app/cockpit/domain/entities/task_definition.dart';
import 'package:cockpit/app/cockpit/domain/entities/task_device_snapshot.dart';
import 'package:cockpit/app/cockpit/domain/entities/task_run.dart';
import 'package:cockpit/app/cockpit/data/tasks/compose_tasks.dart';
import 'package:flutter/foundation.dart';

typedef _TaskContext = (String?, String, TaskRunnerGateway);

class _TaskCache {
  int generation = 0;
  List<TaskDefinition>? tasks;
  bool hasConfig = false;
  Future<void>? pending;
  final watches = <StreamSubscription<FileSystemEvent>>[];
  Timer? debounce;

  void dispose() {
    debounce?.cancel();
    for (final watch in watches) {
      watch.cancel();
    }
  }
}

enum TaskImportNotice { sourceMissing, failed }

/// ViewModel page-scoped do subpane de Tasks. Descobre as tasks do projeto
/// selecionado e dirige o ciclo de vida via [TaskRunnerGateway], refletindo o
/// stream de estados vivos. A `ui/` nunca toca `data/` direto.
class TasksViewModel extends ChangeNotifier {
  TasksViewModel(this._localDiscovery, this._localRunner, this._devices) {
    _subscribeRuns();
  }

  final TaskDiscovery _localDiscovery;
  final TaskRunnerGateway _localRunner;
  final TaskDeviceCoordinator _devices;

  bool _closed = false;

  /// Contexto de tasks REMOTO por cwd (plano 58): setado pela `CockpitPage`,
  /// devolve o par (descoberta + runner) do host quando o workspace é remoto,
  /// ou `null` no local. O par por host é cacheado no call-site (runner precisa
  /// sobreviver às trocas de cwd pra manter as tasks rodando).
  ({TaskDiscovery discovery, TaskRunnerGateway runner})? Function(String cwd)?
  remoteContextFor;

  ({TaskDiscovery discovery, TaskRunnerGateway runner})? _remote;

  TaskDiscovery get _discovery => _remote?.discovery ?? _localDiscovery;
  TaskRunnerGateway get _runner => _remote?.runner ?? _localRunner;

  StreamSubscription<TaskRun>? _sub;
  StreamSubscription<TaskSessionUrl>? _sessionSub;

  /// URL de sessão da execução corrente, por task. Some no stop e no restart;
  /// a próxima só entra quando o output novo anuncia o serviço.
  final _sessionUrls = <String, String>{};

  void _subscribeRuns() {
    _sub?.cancel();
    _sessionSub?.cancel();
    _sub = _runner.runs().listen(_onRun);
    _sessionSub = _runner.sessionUrls().listen(_onSession);
  }

  final _cache = <_TaskContext, _TaskCache>{};
  _TaskContext get _key => (_workspaceId, _cwd, _runner);

  String _cwd = '';
  String? _workspaceId;
  String? _sourceWorkspaceCwd;
  int _contextVersion = 0;
  bool _importing = false;
  TaskImportNotice? _importNotice;
  String _activeFile = '';
  List<TaskDefinition> _tasks = const [];
  bool _loading = false;
  bool _hasConfig = false;
  final _states = <String, TaskRun>{};
  // Profile escolhido por task (default = primeiro). Persiste só em memória.
  final _profile = <String, String>{};

  List<TaskDefinition> get tasks => _tasks;
  bool get loading => _loading;

  bool isLoadedFor(String workspaceId, String cwd) =>
      _workspaceId == workspaceId && _cwd == cwd;
  bool get importing => _importing;
  TaskImportNotice? get importNotice => _importNotice;
  bool get canImport =>
      hasProject &&
      !isRemote &&
      !_hasConfig &&
      _tasks.isEmpty &&
      !_loading &&
      (_sourceWorkspaceCwd?.isNotEmpty ?? false) &&
      _sourceWorkspaceCwd != _cwd;

  /// `true` se já existe um `.cockpit/tasks.json` no projeto (esconde o botão
  /// de criar exemplo).
  bool get hasConfig => _hasConfig;

  /// Há um projeto selecionado (cwd não-vazio) — habilita criar o exemplo.
  bool get hasProject => _cwd.isNotEmpty;

  Future<ComposeFile?> composeFile([String? path]) =>
      const ComposeFileParser().parse(path ?? _activeFile, _cwd);

  void setActiveFile(String path) {
    if (_activeFile == path) return;
    _activeFile = path;
  }

  Future<List<ComposeEngine>> composeEngines() =>
      const ComposeEngineResolver().available();

  Future<List<String>> generateComposeTasks(ComposeEngine engine) async {
    if (_remote != null) return const [];
    final compose = await composeFile();
    if (compose == null) throw const FormatException('Invalid Compose file');
    final generator = const ComposeTaskGenerator();
    final maps = compose.services
        .map((s) => generator.taskMap(engine, compose.path, s, _cwd))
        .toList();
    final result = await const ComposeTasksWriter().write(_cwd, maps);
    await reload();
    return result.conflicts;
  }

  String _configPath(String cwd) {
    final sep = Platform.pathSeparator;
    return '$cwd$sep.cockpit${sep}tasks.json';
  }

  /// Estado atual de uma task (idle se nunca rodou).
  TaskRun stateOf(String taskId) => _states[taskId] ?? _runner.runOf(taskId);

  /// (Re)carrega as tasks do projeto em [cwd]. No-op se já é o cwd corrente.
  Future<void> loadFor(
    String cwd, {
    String? sourceWorkspaceCwd,
    String? workspaceId,
  }) async {
    final remote = remoteContextFor?.call(cwd);
    if (cwd == _cwd &&
        workspaceId == _workspaceId &&
        sourceWorkspaceCwd == _sourceWorkspaceCwd &&
        identical(remote?.runner, _remote?.runner)) {
      final pending = _cache[_key]?.pending;
      if (pending != null) await pending;
      return;
    }
    _contextVersion++;
    _cwd = cwd;
    _workspaceId = workspaceId;
    _sourceWorkspaceCwd = sourceWorkspaceCwd;
    _importNotice = null;
    _importing = false;
    // Troca de runner (local ↔ remoto, ou entre hosts) → reassina o stream de
    // estados e reaponta a descoberta.
    if (!identical(remote?.runner, _remote?.runner)) {
      _remote = remote;
      _states.clear();
      _sessionUrls.clear();
      _subscribeRuns();
    }
    // Keep recently selected workspaces when evicting old file watchers.
    final entry = _cache.remove(_key);
    if (entry != null) _cache[_key] = entry;
    _tasks = entry?.tasks ?? const [];
    _hasConfig = entry?.hasConfig ?? false;
    _loading = entry?.tasks == null;
    notifyListeners();
    if (_loading) await _runDiscovery();
  }

  Future<void> reload() => _runDiscovery(refresh: true);

  Future<void> _runDiscovery({bool refresh = false}) {
    final key = _key;
    final entry = _cache.putIfAbsent(key, _TaskCache.new);
    if (!refresh && entry.pending != null) return entry.pending!;
    if (_cache.length > 32) {
      _cache.remove(_cache.keys.firstWhere((k) => k != key))?.dispose();
    }
    _watchConfig(_cwd);
    entry.debounce?.cancel();
    late final Future<void> request;
    request = _discover(key, entry, _discovery).whenComplete(() {
      if (entry.pending == request) entry.pending = null;
    });
    entry.pending = request;
    return request;
  }

  Future<void> _discover(
    _TaskContext key,
    _TaskCache entry,
    TaskDiscovery discovery,
  ) async {
    final (workspace, cwd, runner) = key;
    final generation = ++entry.generation;
    bool current() =>
        !_closed && _cache[key] == entry && generation == entry.generation;
    try {
      final found = cwd.isEmpty
          ? const <TaskDefinition>[]
          : await discovery.discover(cwd, workspaceId: workspace);
      if (!current()) return;
      if (runner is ReconciledTaskRunnerGateway) {
        await (runner as ReconciledTaskRunnerGateway).reconcileDefinitions(
          found,
          projectRoot: cwd,
          workspaceId: workspace,
        );
      }
      if (!current()) return;
      entry.tasks = found;
      entry.hasConfig = identical(runner, _localRunner)
          ? cwd.isNotEmpty && File(_configPath(cwd)).existsSync()
          : found.isNotEmpty;
      if (key != _key) return;
      _tasks = found;
      _hasConfig = entry.hasConfig;
      _loading = false;
      notifyListeners();
      await _syncDevices();
    } finally {
      if (current() && key == _key && _loading) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// `true` quando o workspace ativo é remoto (o painel esconde ações que só
  /// fazem sentido no local — criar o tasks.json de exemplo).
  bool get isRemote => _remote != null;

  /// Importação explícita de uma cópia independente, sem consultar o Git.
  Future<void> importWorkspaceConfig() async {
    if (!canImport || _importing) return;
    final cwd = _cwd;
    final version = _contextVersion;
    final source = File(_configPath(_sourceWorkspaceCwd!));
    final destination = File(_configPath(cwd));
    _importing = true;
    _importNotice = null;
    notifyListeners();
    TaskImportNotice? notice;
    try {
      if (!await source.exists()) {
        notice = TaskImportNotice.sourceMissing;
      } else {
        final bytes = await source.readAsBytes();
        final destinationPath = destination.path;
        // Keep exclusive creation and cleanup together, off the UI isolate.
        await Isolate.run(
          () => _writeConfigExclusively(destinationPath, bytes),
        );
      }
    } on FileSystemException {
      notice = TaskImportNotice.failed;
    } finally {
      if (!_closed && version == _contextVersion) {
        _importing = false;
        _importNotice = notice;
        await reload();
      }
    }
  }

  /// Cria um `.cockpit/tasks.json` de exemplo (Flutter + Node + C#) no projeto
  /// atual, se ainda não existe; depois redescobre. Botão "Create tasks.json".
  Future<void> createExampleConfig() async {
    if (_cwd.isEmpty || _remote != null || _importing) return;
    final cwd = _cwd;
    final version = _contextVersion;
    final path = _configPath(cwd);
    final bytes = utf8.encode(GalleryTemplate.tasks.content);
    _importing = true;
    _importNotice = null;
    notifyListeners();
    TaskImportNotice? notice;
    try {
      await Isolate.run(() => _writeConfigExclusively(path, bytes));
    } on FileSystemException {
      notice = TaskImportNotice.failed;
    } finally {
      if (!_closed && version == _contextVersion) {
        _importing = false;
        _importNotice = notice;
        await reload();
      }
    }
  }

  /// Observa o `.cockpit/tasks.json` do projeto e redescobre (debounced) quando
  /// ele muda — edições no arquivo refletem na hora, sem trocar de projeto.
  void _watchConfig(String cwd) {
    final key = _key;
    final entry = _cache[key];
    if (entry == null || cwd.isEmpty || _remote != null) return;
    for (final watch in entry.watches) {
      watch.cancel();
    }
    entry.watches.clear();
    void changed(FileSystemEvent event) {
      if (_closed || _cache[key] != entry || (key == _key && _importing)) {
        return;
      }
      if (event.isDirectory && event is FileSystemModifyEvent) return;
      final files = [
        event.path,
        if (event is FileSystemMoveEvent) event.destination,
      ];
      if (!files.any(
        (file) =>
            file != null &&
            const {
              'tasks.json',
              '.cockpit',
              'package.json',
              'pubspec.yaml',
            }.contains(File(file).uri.pathSegments.last),
      )) {
        return;
      }
      entry.generation++;
      entry.pending = null;
      entry.tasks = null;
      entry.debounce?.cancel();
      entry.debounce = Timer(const Duration(milliseconds: 250), () {
        if (key == _key && _cache[key] == entry) reload();
      });
    }

    for (final dir in [Directory(cwd), File(_configPath(cwd)).parent]) {
      if (dir.existsSync()) {
        entry.watches.add(dir.watch().listen(changed, onError: (Object _) {}));
      }
    }
  }

  /// Nome do profile selecionado (default = primeiro; null se a task não tem).
  String? selectedProfile(TaskDefinition def) {
    if (def.profiles.isEmpty) return null;
    return _profile[def.id] ?? def.profiles.first.name;
  }

  /// Avança pro próximo profile (cicla). No-op com < 2 profiles.
  void cycleProfile(TaskDefinition def) {
    if (def.profiles.length < 2) return;
    final names = def.profiles.map((p) => p.name).toList();
    final cur = selectedProfile(def);
    final next = names[(names.indexOf(cur ?? names.first) + 1) % names.length];
    _profile[def.id] = next;
    notifyListeners();
  }

  /// Estado do seletor de device. [TaskDeviceSnapshot.hidden] quando o comando
  /// não executa em device, ou quando o workspace é remoto.
  TaskDeviceSnapshot deviceState(TaskDefinition def) => _devices.snapshot(
    def,
    profileName: selectedProfile(def),
    remote: _remote != null,
  );

  /// Grava a escolha manual. A prioridade automática não volta a substituí-la.
  Future<void> selectDevice(TaskDefinition def, String deviceId) async {
    await _devices.select(def, deviceId);
    if (!_closed) notifyListeners();
  }

  /// Reconsulta os devices desta task (abertura do menu) e devolve o estado novo.
  Future<TaskDeviceSnapshot> refreshDevices(TaskDefinition def) async {
    await _devices.refresh(def, profileName: selectedProfile(def));
    if (!_closed) notifyListeners();
    return deviceState(def);
  }

  /// Ações da execução (DevTools, …). Vazio se a task não está ativa, se o
  /// serviço ainda não anunciou a URL, ou se a ferramenta não oferece ação.
  List<TaskRunAction> actionsFor(TaskDefinition def) {
    if (!stateOf(def.id).isActive) return const [];
    final url = _sessionUrls[def.id] ?? _runner.sessionUrlOf(def.id);
    if (url == null || url.isEmpty) return const [];
    final action = _devices.sessionAction(
      def,
      profileName: selectedProfile(def),
      sessionUrl: url,
      remote: _remote != null,
    );
    return action == null ? const [] : [action];
  }

  /// Comando final (preview) com o profile e, se houver, o device efetivo.
  String commandPreview(TaskDefinition def) {
    final args = _devices.previewArgs(
      def,
      profileName: selectedProfile(def),
      remote: _remote != null,
    );
    return '${def.command} ${args.join(' ')}'.trim();
  }

  /// `true` quando a task chegou a ser iniciada. `false` se não havia device
  /// compatível — o painel não abre a aba de output nesse caso.
  Future<bool> start(TaskDefinition def) async {
    final version = _contextVersion;
    final runner = _runner;
    final profile = selectedProfile(def);
    final plan = await _devices.plan(
      def,
      profileName: profile,
      remote: _remote != null,
    );
    if (plan.blocked) {
      if (!_closed) notifyListeners();
      return false;
    }
    if (_closed || version != _contextVersion) return false;
    await runner.start(
      def,
      profileName: profile,
      argsOverride: plan.argsOverride,
    );
    return true;
  }

  Future<void> _syncDevices() async {
    if (_closed || _remote != null || _cwd.isEmpty) return;
    final runnable = _tasks.where((def) => deviceState(def).offered);
    if (runnable.isEmpty) return;
    await _refreshDevices();
  }

  Future<void> _refreshDevices() async {
    if (_closed || _remote != null) return;
    var changed = false;
    for (final def in _tasks) {
      if (_closed) return;
      if (!deviceState(def).offered) continue;
      if (await _devices.refresh(def, profileName: selectedProfile(def))) {
        changed = true;
      }
    }
    if (changed && !_closed) notifyListeners();
  }

  Future<void> attachOutput(String taskId) async {
    final reconciled = _runner;
    if (reconciled is ReconciledTaskRunnerGateway) {
      await (reconciled as ReconciledTaskRunnerGateway).attachOutput(taskId);
    }
  }

  Future<void> stop(String taskId) => _runner.stop(taskId);

  Future<void> restart(String taskId) => _runner.restart(taskId);

  void sendKey(String taskId, String key) => _runner.sendKey(taskId, key);

  void resize(String taskId, int rows, int columns) =>
      _runner.resize(taskId, rows, columns);

  /// Output decodificado de uma task para o terminal embutido.
  Stream<String> output(String taskId) => _runner.output(taskId);

  void _onRun(TaskRun run) {
    _states[run.taskId] = run;
    // Reload-on-save sempre ligado quando a task tem `watch` configurado
    // (kind=watch). O runner ignora tasks sem watch. Desarma ao morrer.
    if (run.isActive) {
      final def = _defOf(run.taskId);
      if (def != null) _runner.startWatch(def);
    } else {
      _runner.stopWatch(run.taskId);
      _sessionUrls.remove(run.taskId);
    }
    notifyListeners();
  }

  void _onSession(TaskSessionUrl event) {
    if (event.url.isEmpty) {
      if (_sessionUrls.remove(event.taskId) == null) return;
    } else {
      if (!stateOf(event.taskId).isActive) return;
      if (_sessionUrls[event.taskId] == event.url) return;
      _sessionUrls[event.taskId] = event.url;
    }
    if (!_closed) notifyListeners();
  }

  TaskDefinition? _defOf(String taskId) {
    for (final d in _tasks) {
      if (d.id == taskId) return d;
    }
    return null;
  }

  @override
  void dispose() {
    _closed = true;
    _sub?.cancel();
    _sessionSub?.cancel();
    for (final entry in _cache.values) {
      entry.dispose();
    }
    _cache.clear();
    super.dispose();
  }
}

/// Runs in a worker isolate. Reserve the destination exclusively, preserve
/// existing files/symlinks, and remove only our own incomplete write on failure.
void _writeConfigExclusively(String path, List<int> bytes) {
  final destination = File(path);
  if (FileSystemEntity.typeSync(path, followLinks: false) !=
      FileSystemEntityType.notFound) {
    return;
  }
  destination.parent.createSync(recursive: true);
  destination.createSync(exclusive: true);
  try {
    destination.writeAsBytesSync(bytes, flush: true);
  } on FileSystemException {
    destination.deleteSync();
    rethrow;
  }
}
