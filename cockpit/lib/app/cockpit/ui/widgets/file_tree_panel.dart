import 'package:cockpit/app/cockpit/ui/states/sidebar_panel.dart';
import 'package:cockpit/app/cockpit/domain/contracts/file_reader.dart';
import 'dart:async';
import 'dart:io' show Platform;

import 'package:cockpit/app/cockpit/domain/dotnet/dotnet_solution.dart';
import 'package:cockpit/app/cockpit/domain/dotnet/dotnet_solution_cache.dart';
import 'package:cockpit/app/cockpit/domain/dotnet/dotnet_solution_detector.dart';
import 'package:cockpit/app/cockpit/ui/widgets/dotnet_solution_tree.dart';

import 'package:cockpit/app/core/utils/text_clipboard.dart';
import 'package:cockpit/app/cockpit/domain/entities/file_node.dart';
import 'package:cockpit/app/cockpit/domain/services/file_nesting.dart';
import 'package:cockpit/app/cockpit/domain/entities/orchestration_document.dart';
import 'package:cockpit/app/cockpit/domain/exceptions/git_history_error.dart';
import 'package:cockpit/app/cockpit/domain/entities/git_commit.dart';
import 'package:cockpit/app/cockpit/domain/entities/git_history_commit.dart';
import 'package:cockpit/app/cockpit/domain/entities/git_history_file_change.dart';
import 'package:cockpit/app/cockpit/domain/entities/git_file_status.dart';
import 'package:cockpit/app/cockpit/domain/entities/notebook_document.dart';
import 'package:cockpit/app/cockpit/domain/entities/git_info.dart';
import 'package:cockpit/app/cockpit/ui/widgets/commit_message_dialog.dart';
import 'package:cockpit/app/cockpit/ui/widgets/confirm_dialog.dart';
import 'package:cockpit/app/cockpit/ui/widgets/git_history_panel.dart';
import 'package:cockpit/app/cockpit/ui/widgets/panel_resize_handle.dart';
import 'package:cockpit/app/core/domain/entities/app_settings.dart';
import 'package:cockpit/app/core/domain/entities/automation.dart';
import 'package:cockpit/app/core/domain/exceptions/automation_error.dart';
import 'package:cockpit/app/core/domain/exceptions/file_operation_error.dart';
import 'package:cockpit/app/core/ui/automation_error_message.dart';
import 'package:cockpit/app/core/ui/file_operation_error_message.dart';
import 'package:cockpit/app/core/domain/result.dart';
import 'package:cockpit/app/core/ui/file_icons/file_icons.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/app/core/utils/path_utils.dart';
import 'package:cockpit/app/core/ui/widgets/context_menu_gesture.dart';
import 'package:cockpit/app/core/ui/widgets/app_menu.dart';
import 'package:cockpit/app/core/ui/widgets/app_tooltip.dart';
import 'package:cockpit/app/core/ui/widgets/hover_tap.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/gestures.dart'
    show
        GestureDisposition,
        GestureMultiDragStartCallback,
        HitTestResult,
        ImmediateMultiDragGestureRecognizer,
        MultiDragPointerState,
        PointerDeviceKind,
        PointerDownEvent;
import 'package:flutter/rendering.dart' show RenderMetaData;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path/path.dart' as p;
import 'package:cockpit/app/core/utils/platform_kind.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

typedef GenerateCommitMessage =
    Future<Result<GeneratedCommitMessage, AutomationError>> Function(
      String absPath,
    );
typedef GenerateStagedCommitMessage =
    Future<Result<GeneratedCommitMessage, AutomationError>> Function();

/// Root git de um workspace **multi-root** (multirepo) — alimenta o cabeçalho
/// de seção na aba Files e no Source Control. Derivada em runtime pela VM
/// (nunca persistida). Single-root chega como lista de 1 item e nenhum
/// cabeçalho é desenhado (comportamento histórico, N=1).
class WorkspaceRoot {
  const WorkspaceRoot({required this.path, required this.name, this.git});

  /// Caminho absoluto da root (o repo filho).
  final String path;

  /// Basename da root — o nome exibido no cabeçalho da seção.
  final String name;

  /// Estado git da root (`null` = não é repo / git indisponível).
  final GitInfo? git;
}

/// Painel direito (~300px): árvore da pasta do **workspace**. Pastas começam
/// colapsadas e expandem ao clicar (lazy-load). O header tem **+arquivo**,
/// **+pasta** e **Refresh**; criar/renomear é **inline** (linha-input na árvore),
/// deletar manda pra lixeira (macOS) ou pede confirmação (demais).
///
/// Workspace **multi-root** ([roots] com 2+ itens): a árvore de Files segue
/// única (raiz do workspace, com os arquivos da própria raiz visíveis); o
/// Source Control agrega as mudanças de todas as roots, seccionadas por root.
/// Um agente de CLI instalado, oferecido no menu de pasta como "Open in X":
/// abre um terminal na pasta já rodando [command].
class TreeAgentLauncher {
  const TreeAgentLauncher({
    required this.label,
    required this.command,
    required this.assetPath,
    required this.monochrome,
  });

  final String label;
  final String command;
  final String assetPath;
  final bool monochrome;
}

class FileTreePanel extends StatefulWidget {
  const FileTreePanel({
    super.key,
    required this.rootPath,
    required this.revision,
    this.selectedPath,
    this.activePanel,
    this.onPanelChanged,
    required this.listChildren,
    required this.gitStatusOf,
    required this.onOpenFile,
    this.onOpenChangedFile,
    this.onTapFile,
    this.onSelectFile,
    this.onClearSelection,
    required this.onOpenDiff,
    this.onTapDiff,
    required this.isGitRepo,
    required this.changedPaths,
    this.stagedPaths = const <String>[],
    this.unstagedPaths = const <String>[],
    required this.onOpenWith,
    this.onOpenInWindow,
    this.onOpenLayout,
    this.onOpenAsSource,
    required this.onCreateInFolder,
    this.agentLaunchers = const [],
    required this.onCreate,
    required this.onRename,
    required this.onDelete,
    required this.onMove,
    this.onImport,
    required this.onCopy,
    required this.onCut,
    required this.onPaste,
    required this.canPaste,
    this.width = 300,
    this.footer,
    this.searchPanel,
    this.databasePanel,
    this.galleryPanel,
    this.telemetryPanel,
    this.searchFocusSignal,
    this.tasksPanel,
    this.roots = const <WorkspaceRoot>[],
    this.sourceControlViewMode = SourceControlViewMode.list,
    this.fileNestingEnabled = true,
    this.fileNestingAutoExpand = false,
    this.fileNestingPatterns = defaultFileNestingPatterns,
    this.onSourceControlViewModeChanged,
    this.onStageFile,
    this.onStageFiles,
    this.onCommitStaged,
    this.onLoadCommits,
    this.onLoadCommitMessage,
    this.onLoadGitHistory,
    this.onLoadGitHistoryFiles,
    this.onOpenGitHistoryDiff,
    this.gitHistoryRevision = 0,
    this.onUnstageFile,
    this.onUnstageFiles,
    this.onDiscardFile,
    this.isNewGitFile,
    this.onCommitFile,
    this.onGenerateCommitMessage,
    this.onGenerateStagedCommitMessage,
    this.onCancelCommitMessageGeneration,
    this.commitMessageGeneratorLabel,
    this.revealPath,
    this.revealGen = 0,
    this.loadDotnetSolution,
    this.watchSolutionFile,
  });

  /// Controlled by the workspace VM in the shell; standalone users may keep
  /// the selection local by omitting these properties.
  final SidebarPanel? activePanel;
  final ValueChanged<SidebarPanel>? onPanelChanged;

  /// "Revelar na árvore": arquivo-alvo + geração. Quando [revealGen] muda, a
  /// árvore expande a root e os folders ancestrais de [revealPath] (uma vez) e
  /// destaca o arquivo. Disparado ao selecionar uma tab de FileView.
  final String? revealPath;
  final int revealGen;

  /// Source Control: comita só o arquivo, com a mensagem do dialog.
  /// `null` = sucesso; senão a mensagem de erro do git.
  final Future<String?> Function(String absPath, String message)? onCommitFile;

  /// Source Control: adiciona o arquivo ao index (`git add --`).
  final Future<String?> Function(String absPath)? onStageFile;
  final Future<String?> Function(List<String> absPaths)? onStageFiles;

  /// Source Control: comita todas as mudanças staged da root selecionada.
  final Future<String?> Function(String message, {String? amendHash})?
  onCommitStaged;
  final Future<List<GitCommit>> Function()? onLoadCommits;
  final Future<String?> Function(String hash)? onLoadCommitMessage;

  /// Historico read-only de uma root. Mantem o contrato separado de
  /// [GitCommit], que e exclusivo do fluxo de amend.
  final Future<Result<List<GitHistoryCommit>, GitHistoryError>> Function(
    String root,
  )?
  onLoadGitHistory;
  final Future<Result<List<GitHistoryFileChange>, GitHistoryError>> Function(
    String root,
    String commitHash,
  )?
  onLoadGitHistoryFiles;
  final Future<void> Function(
    String root,
    String commitHash,
    GitHistoryFileChange change,
  )?
  onOpenGitHistoryDiff;
  final int gitHistoryRevision;

  /// Source Control: gera uma mensagem a partir do diff isolado do arquivo.
  /// `null` quando nenhum harness configurado está disponível.
  final GenerateCommitMessage? onGenerateCommitMessage;
  final GenerateStagedCommitMessage? onGenerateStagedCommitMessage;
  final Future<void> Function()? onCancelCommitMessageGeneration;
  final String? commitMessageGeneratorLabel;

  /// Source Control: tira o arquivo do index (`git restore --staged`).
  /// `null` no retorno = sucesso; senão a mensagem de erro do git.
  final Future<String?> Function(String absPath)? onUnstageFile;
  final Future<String?> Function(List<String> absPaths)? onUnstageFiles;

  /// Source Control: descarta a mudança do working tree (destrutivo — o
  /// painel confirma antes). `null` = sucesso.
  final Future<FileOperationError?> Function(String absPath)? onDiscardFile;

  /// Detecta arquivos que não existem no HEAD (untracked ou staged-add).
  final Future<bool> Function(String absPath)? isNewGitFile;

  /// Roots git do workspace (derivadas). Usadas só pelo **Source Control**
  /// (2+ = mudanças seccionadas por root); a árvore de Files é sempre única.
  final List<WorkspaceRoot> roots;

  /// Layout do Source Control, compartilhado por todos os workspaces. O toggle
  /// do header é o único controle: alterna aqui e persiste via
  /// [onSourceControlViewModeChanged] (não há opção equivalente em Settings).
  final SourceControlViewMode sourceControlViewMode;
  final bool fileNestingEnabled;
  final bool fileNestingAutoExpand;
  final Map<String, String> fileNestingPatterns;

  /// Notificado quando o toggle do header troca o layout, para persistir a
  /// escolha. `null` = alterna só enquanto o painel estiver montado.
  final ValueChanged<SourceControlViewMode>? onSourceControlViewModeChanged;

  /// Notificado a cada Cmd+Shift+F → ativa a aba de busca (além de focar o
  /// campo, que o próprio [searchPanel] faz). `null` = sem projeto.
  final Listenable? searchFocusSignal;

  /// Rodapé opcional, fixado abaixo da árvore (ex.: barra de status do LSP).
  final Widget? footer;

  /// Subpane de Tasks (executor de build/dev), fixado entre o [searchPanel] e
  /// o [footer]. Null = sem projeto selecionado.
  final Widget? tasksPanel;

  /// Painel de conexões de banco (aba Database, plano 51). Null = sem projeto
  /// (a aba nem aparece no header).
  final Widget? databasePanel;

  /// Aba Gallery (vitrine de documentos especiais). `null` = sem aba.
  final Widget? galleryPanel;

  /// Modo Telemetry (plano 66): casos agrupados do workspace. `null` = sem
  /// workspace selecionado (ícone some).
  final Widget? telemetryPanel;

  /// Painel de busca por conteúdo, fixado entre a árvore e o [footer]
  /// (Cmd+Shift+F). `null` quando não há projeto.
  final Widget? searchPanel;

  final String rootPath;

  /// Token externo (VM) que sobe a cada mutação — força reler as pastas abertas.
  final int revision;

  /// Caminho atualmente selecionado no tree (para highlight). Vindo da VM.
  final String? selectedPath;

  final Future<List<FileNode>> Function(String path) listChildren;

  /// Status git (cor) de um caminho absoluto. `null` = limpo / fora de repo.
  final GitFileStatus? Function(String absolutePath) gitStatusOf;

  /// Duplo-clique num arquivo → abre no pane.
  final ValueChanged<String> onOpenFile;

  /// Abre uma mudanca no arquivo e revela sua primeira linha alterada.
  final Future<void> Function(String path)? onOpenChangedFile;

  /// Clique único → abre preview (VSCode-style).
  final ValueChanged<String>? onTapFile;

  /// Clique único → seleciona o arquivo no tree (highlight).
  final ValueChanged<String>? onSelectFile;

  /// Clique numa área vazia da árvore → limpa a seleção/highlight.
  final VoidCallback? onClearSelection;

  /// Duplo-clique (modo source control) / "Show git diff" → abre o diff no pane.
  final ValueChanged<String> onOpenDiff;

  /// Clique único no modo source control → abre o diff em preview.
  final ValueChanged<String>? onTapDiff;

  /// `true` se o workspace é um repo git — habilita o toggle "Source Control".
  final bool isGitRepo;

  /// Caminhos **absolutos** com mudança git (compatibilidade/contagem geral).
  final List<String> changedPaths;

  /// Caminhos no index e no working tree, mostrados em seções independentes.
  final List<String> stagedPaths;
  final List<String> unstagedPaths;

  /// "Open with" → abre o arquivo/pasta no app/explorador padrão do SO.
  final ValueChanged<String> onOpenWith;

  /// Abre o arquivo numa janela de documento própria (desktop). `null` =
  /// item ausente no menu (mobile).
  final ValueChanged<String>? onOpenInWindow;

  /// "Open layout" (só arquivos `.ckp`): aplica o layout de orquestração.
  final ValueChanged<String>? onOpenLayout;

  /// Abre um `.kanban` como markdown cru (menu de contexto do arquivo).
  final ValueChanged<String>? onOpenAsSource;

  /// Menu de contexto de uma **pasta**: abre uma aba de terminal nela
  /// ([absolutePath]); [command] é digitado no shell ao subir (agente).
  final void Function(String absolutePath, {String? command}) onCreateInFolder;

  /// Agentes instalados, um item "Open in X" por entrada (vazio = só o
  /// terminal).
  final List<TreeAgentLauncher> agentLaunchers;

  /// Cria arquivo (ou pasta) chamado [name] dentro de [parentDir]. Falha → msg.
  final Future<Result<void, FileOperationError>> Function(
    String parentDir,
    String name,
    bool isFolder,
  )
  onCreate;

  /// Renomeia [path] para [newName] (mesma pasta).
  final Future<Result<void, FileOperationError>> Function(
    String path,
    String newName,
  )
  onRename;

  /// Manda [path] pra lixeira (a confirmação/condições ficam no painel).
  final Future<Result<void, FileOperationError>> Function(String path) onDelete;

  /// Move [path] pra dentro de [targetDir] (drag-and-drop na árvore).
  final Future<Result<void, FileOperationError>> Function(
    String path,
    String targetDir,
  )
  onMove;

  /// Drop NATIVO do SO (Finder/Explorer) em [targetDir]: copia (ou move, se a
  /// origem já é do workspace) cada caminho pra dentro. `null` desliga o alvo.
  final Future<Result<void, FileOperationError>> Function(
    List<String> sources,
    String targetDir,
  )?
  onImport;

  /// Marca [path] pra copiar (Cmd+C / menu). O paste duplica.
  final ValueChanged<String> onCopy;

  /// Marca [path] pra recortar (Cmd+X / menu). O paste move.
  final ValueChanged<String> onCut;

  /// Cola o item do clipboard dentro de [targetDir] (Cmd+V / menu).
  final Future<Result<void, FileOperationError>> Function(String targetDir)
  onPaste;

  /// Há algo no clipboard pra colar — habilita o item "Paste" e o Cmd+V.
  final bool canPaste;

  /// Largura do painel (arrastável pela página — não persistido).
  final double width;

  /// Lê e analisa uma solução. `null` deixa o toggle oculto até a detecção,
  /// e o primeiro acerto fica no cache pra não reparsear ao alternar.
  final Future<DotnetSolutionSnapshot?> Function(String path)?
  loadDotnetSolution;

  /// Avisa quando a solução ou um projeto muda no disco.
  final Stream<void> Function(String path)? watchSolutionFile;

  @override
  State<FileTreePanel> createState() => _FileTreePanelState();
}

enum _SourceControlView { changes, history }

/// Intenção de criação inline pendente: dentro de [parentPath], arquivo ou pasta.
class _PendingCreate {
  const _PendingCreate(this.parentPath, this.isFolder);
  final String parentPath;
  final bool isFolder;
}

class _FileTreePanelState extends State<FileTreePanel> {
  int _localRefresh = 0;
  List<DotnetSolutionRef> _solutions = const [];
  bool _solutionMode = false;
  String? _activeSolution;
  DotnetSolutionSnapshot? _solution;
  bool _solutionLoading = false;
  bool _solutionFailed = false;
  int _detectGen = 0;
  int _loadGen = 0;
  final List<StreamSubscription<void>> _solutionWatches = [];
  Timer? _solutionReload;

  /// Geração do "Collapse all" (botão do cabeçalho, como no VS Code). Cada
  /// [_Folder] fecha ao ver uma geração nova — o estado de expansão é local a
  /// cada pasta, então o colapso viaja por contador, não por lista de paths.
  int _collapseGen = 0;
  String? _selectedPath;

  /// Pasta realçada durante um drop NATIVO (`null` = nenhuma / raiz).
  String? _nativeDropFolder;
  bool _nativeDropOver = false;

  /// `true` quando o item selecionado é uma **pasta** (senão é arquivo). Guia o
  /// alvo do New file/New folder do header: pasta selecionada → cria dentro dela;
  /// arquivo → cria na pasta-mãe; nada selecionado → cria na raiz.
  bool _selectedIsFolder = false;

  /// Geração de reveal já processada + o conjunto de paths de folders ancestrais
  /// do alvo a expandir (`_Folder` consome uma vez, via a geração).
  int _revealGen = 0;
  Set<String> _revealExpand = const <String>{};

  /// Paths dos diretórios ancestrais de [filePath] (sem o próprio arquivo),
  /// preservando o prefixo absoluto. Ex.: `/a/b/c.txt` → `{/a, /a/b}`. Cada
  /// prefixo que termina num `/` é um ancestral. Usado pra saber quais folders
  /// expandir no reveal.
  Set<String> _ancestorDirs(String? filePath) {
    if (filePath == null || filePath.isEmpty) return const <String>{};
    final lastSlash = filePath.lastIndexOf('/');
    if (lastSlash <= 0) return const <String>{}; // arquivo direto na raiz
    final out = <String>{};
    for (var i = 1; i < lastSlash; i++) {
      if (filePath[i] == '/') out.add(filePath.substring(0, i));
    }
    out.add(filePath.substring(0, lastSlash)); // a pasta-mãe imediata
    return out;
  }

  /// Aba ativa do painel: árvore de arquivos, busca ou source control.
  SidebarPanel _localTab = SidebarPanel.files;
  SidebarPanel get _tab => widget.activePanel ?? _localTab;

  void _selectPanel(SidebarPanel panel) {
    setState(() => _localTab = panel);
    widget.onPanelChanged?.call(panel);
  }

  /// Source Control começa no default global e pode alternar temporariamente
  /// sem afetar a árvore principal de arquivos.
  late bool _sourceControlTree;
  _SourceControlView _sourceControlView = _SourceControlView.changes;

  /// Expansão por seção (index/working tree) e caminho absoluto. Uma pasta
  /// pode aparecer nas duas seções simultaneamente. Entradas são mantidas
  /// quando ela some para restaurar o estado ao reaparecer na mesma seção.
  final Map<(bool staged, String path), bool> _sourceControlFolderExpanded = {};

  /// Criação inline em andamento (uma de cada vez).
  _PendingCreate? _pending;

  /// Caminho sendo renomeado inline (`null` = nenhum).
  String? _renaming;

  final FocusNode _treeFocus = FocusNode(debugLabel: 'fileTree');
  final TextEditingController _commitMessage = TextEditingController();
  bool _committing = false;
  bool _generatingCommit = false;
  bool _amend = false;
  String? _amendHash;
  String? _amendSubject;
  String? _commitError;
  double _commitHeight = 220;

  @override
  void initState() {
    super.initState();
    _sourceControlTree =
        widget.sourceControlViewMode == SourceControlViewMode.tree;
    widget.searchFocusSignal?.addListener(_onSearchFocusRequested);
    _solutionMode = DotnetSolutionCache.instance.solutionMode(widget.rootPath);
    _detectSolutions();
  }

  @override
  void didUpdateWidget(FileTreePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchFocusSignal != widget.searchFocusSignal) {
      oldWidget.searchFocusSignal?.removeListener(_onSearchFocusRequested);
      widget.searchFocusSignal?.addListener(_onSearchFocusRequested);
    }
    if (oldWidget.sourceControlViewMode != widget.sourceControlViewMode) {
      _sourceControlTree =
          widget.sourceControlViewMode == SourceControlViewMode.tree;
    }
    // Novo pedido de reveal (seleção de tab FileView): calcula os ancestrais do
    // alvo e publica o set pros folders expandirem. Não sai do modo Solution:
    // abrir um item de lá também revela o arquivo, e a view lógica fica.
    if (widget.revealGen != oldWidget.revealGen &&
        widget.revealGen != _revealGen) {
      _revealGen = widget.revealGen;
      _revealExpand = _ancestorDirs(widget.revealPath);
      _localTab = SidebarPanel.files;
      setState(() {});
    }
    if (oldWidget.rootPath != widget.rootPath) {
      _solutionMode = DotnetSolutionCache.instance.solutionMode(
        widget.rootPath,
      );
      _solutions = const [];
      _solution = null;
      _solutionFailed = false;
      _activeSolution = null;
      _cancelSolutionWatches();
      _detectSolutions();
    } else if (oldWidget.revision != widget.revision) {
      _detectSolutions();
      if (_solutionMode) _loadSolution(refresh: true);
    }
  }

  @override
  void dispose() {
    widget.searchFocusSignal?.removeListener(_onSearchFocusRequested);
    _treeFocus.dispose();
    _commitMessage.dispose();
    _solutionReload?.cancel();
    _cancelSolutionWatches();
    super.dispose();
  }

  Future<void> _detectSolutions() async {
    final gen = ++_detectGen;
    final root = widget.rootPath;
    List<DotnetSolutionRef> found;
    try {
      found = await detectDotnetSolutions(root, widget.listChildren);
    } on Object {
      found = const [];
    }
    if (!mounted || gen != _detectGen || widget.rootPath != root) return;
    final cache = DotnetSolutionCache.instance;
    var active = cache.activeSolution(root);
    if (active == null || !found.any((ref) => ref.path == active)) {
      active = found.isEmpty ? null : found.first.path;
      if (active != null) cache.setActiveSolution(root, active);
    }
    final previous = _activeSolution;
    setState(() {
      _solutions = found;
      _activeSolution = active;
      if (found.isEmpty) _solutionMode = false;
    });
    if (_solutionMode &&
        active != null &&
        (previous != active || _solution == null)) {
      _loadSolution(refresh: false);
    }
  }

  void _toggleSolutionMode() {
    final next = !_solutionMode;
    DotnetSolutionCache.instance.setSolutionMode(widget.rootPath, next);
    setState(() {
      _solutionMode = next;
      _solutionFailed = false;
    });
    if (next) _loadSolution(refresh: false);
  }

  Future<void> _loadSolution({required bool refresh}) async {
    final path = _activeSolution;
    final root = widget.rootPath;
    if (path == null) return;
    final cache = DotnetSolutionCache.instance;
    if (!refresh) {
      final cached = cache.peek(path);
      if (cached != null) {
        if (!mounted) return;
        setState(() {
          _solution = cached;
          _solutionLoading = false;
          _solutionFailed = false;
        });
        _watchSolution(cached);
        return;
      }
    }
    final gen = ++_loadGen;
    if (_solution == null && mounted) {
      setState(() {
        _solutionLoading = true;
        _solutionFailed = false;
      });
    }
    final loader = widget.loadDotnetSolution;
    if (loader == null) {
      if (!mounted || gen != _loadGen) return;
      setState(() {
        _solutionLoading = false;
        _solutionFailed = _solution == null;
      });
      return;
    }
    try {
      final snap = await loader(path);
      if (!mounted || gen != _loadGen || widget.rootPath != root) return;
      if (snap == null) {
        setState(() {
          _solutionLoading = false;
          _solutionFailed = _solution == null;
        });
        return;
      }
      cache.putModel(path, snap.fingerprint, snap);
      setState(() {
        _solution = snap;
        _solutionLoading = false;
        _solutionFailed = false;
      });
      _watchSolution(snap);
    } on Object {
      if (!mounted || gen != _loadGen) return;
      setState(() {
        _solutionLoading = false;
        _solutionFailed = _solution == null;
      });
    }
  }

  void _watchSolution(DotnetSolutionSnapshot snap) {
    _cancelSolutionWatches();
    final watch = widget.watchSolutionFile;
    if (watch == null) return;
    for (final path in <String>{snap.path, ...snap.projectPaths}) {
      _solutionWatches.add(
        watch(path).listen((_) {
          _solutionReload?.cancel();
          _solutionReload = Timer(const Duration(milliseconds: 200), () {
            if (mounted && _solutionMode) _loadSolution(refresh: true);
          });
        }),
      );
    }
  }

  void _cancelSolutionWatches() {
    for (final sub in _solutionWatches) {
      sub.cancel();
    }
    _solutionWatches.clear();
  }

  Future<void> _showSolutionSwitcher() async {
    final choice = await showAppMenu<String>(
      context,
      items: [
        for (final ref in _solutions)
          AppMenuItem(
            value: ref.path,
            label: ref.name,
            selected: ref.path == _activeSolution,
          ),
      ],
    );
    if (!mounted || choice == null || choice == _activeSolution) return;
    DotnetSolutionCache.instance.setActiveSolution(widget.rootPath, choice);
    _cancelSolutionWatches();
    setState(() {
      _activeSolution = choice;
      _solution = null;
      _solutionFailed = false;
    });
    _loadSolution(refresh: false);
  }

  void _showSolutionNodeMenu(
    BuildContext context,
    Offset position,
    String path,
    String name,
    bool isFolder,
  ) {
    final parent = _parentPath(path);
    _showNodeMenu(
      context,
      position,
      _Row(
        depth: 0,
        isFolder: isFolder,
        name: name,
        path: path,
        rootPath: widget.rootPath,
        gitStatus: widget.gitStatusOf(path),
        onDoubleTap: isFolder ? null : () => widget.onOpenFile(path),
        onOpenWith: () => widget.onOpenWith(path),
        onOpenInWindow: widget.onOpenInWindow == null
            ? null
            : () => widget.onOpenInWindow!(path),
        onOpenLayout:
            widget.onOpenLayout == null || !name.toLowerCase().endsWith('.ckp')
            ? null
            : () => widget.onOpenLayout!(path),
        onOpenAsSource:
            widget.onOpenAsSource == null ||
                !(FileReader.isBoard(name) ||
                    name.toLowerCase().endsWith('.kanban') ||
                    name.toLowerCase().endsWith('.panel') ||
                    OrchestrationDocument.isFilePath(path))
            ? null
            : () => widget.onOpenAsSource!(path),
        onShowDiff: isFolder ? null : () => widget.onOpenDiff(path),
        onCreateInFolder: isFolder ? widget.onCreateInFolder : null,
        agentLaunchers: isFolder ? widget.agentLaunchers : const [],
        onNewFile: isFolder ? () => _startCreate(path, false) : null,
        onNewFolder: isFolder ? () => _startCreate(path, true) : null,
        onStartRename: () => _startRename(path),
        onCommitRename: (next) => _commitRename(path, next),
        onCancelRename: _cancelRename,
        onDelete: () => _requestDelete(path),
        onCopy: () => widget.onCopy(path),
        onCut: () => widget.onCut(path),
        onPaste: () => _requestPaste(isFolder ? path : parent),
        canPaste: widget.canPaste,
      ),
    );
  }

  String _parentPath(String path) {
    final slash = path.lastIndexOf('/');
    if (slash <= 0) return widget.rootPath;
    return path.substring(0, slash);
  }

  Widget _solutionBody() {
    final tr = context.t.cockpit.fileTreePanel;
    if (_solutionLoading && _solution == null) {
      return Center(
        child: Text(
          tr.loadingSolution,
          key: const ValueKey('solution-loading'),
          style: context.typo.label.copyWith(color: context.colors.text3),
        ),
      );
    }
    if ((_solutionFailed || widget.loadDotnetSolution == null) &&
        _solution == null) {
      return Center(
        child: Text(
          tr.solutionLoadFailed,
          key: const ValueKey('solution-load-error'),
          textAlign: TextAlign.center,
          style: context.typo.label.copyWith(color: context.colors.text3),
        ),
      );
    }
    final snap = _solution;
    if (snap == null) return const SizedBox.shrink();
    return DotnetSolutionTree(
      snapshot: snap,
      refreshToken: widget.revision + _localRefresh,
      collapseGen: _collapseGen,
      selectedPath: widget.selectedPath ?? _selectedPath,
      listChildren: widget.listChildren,
      onOpenFile: widget.onOpenFile,
      onTapFile: widget.onTapFile,
      onSelectFile: widget.onSelectFile,
      onNodeMenu: _showSolutionNodeMenu,
    );
  }

  /// Botão-direito num arquivo do Source Control: View Diff + Unstage OU
  /// Discard (um ou outro, pelo estado do arquivo). Discard confirma antes
  /// (destrutivo) e mostra o erro do git, se houver.
  Future<void> _toggleStage(String absPath, bool staged) async {
    final action = staged ? widget.onUnstageFile : widget.onStageFile;
    if (action == null) return;
    final err = await action(absPath);
    if (err != null && mounted) await _showGitError(err);
  }

  Future<void> _toggleStageAll(List<String> paths, bool staged) async {
    final batchAction = staged ? widget.onUnstageFiles : widget.onStageFiles;
    if (batchAction != null) {
      final err = await batchAction(paths);
      if (err != null && mounted) await _showGitError(err);
      return;
    }

    // Compatibilidade para consumidores que só implementam a ação individual.
    final action = staged ? widget.onUnstageFile : widget.onStageFile;
    if (action == null) return;
    for (final path in paths) {
      final err = await action(path);
      if (err != null) {
        if (mounted) await _showGitError(err);
        return;
      }
    }
  }

  Future<void> _discardOne(String absPath) async {
    final action = widget.onDiscardFile;
    if (action == null) return;
    final isNew =
        await widget.isNewGitFile?.call(absPath) ??
        widget.gitStatusOf(absPath) == GitFileStatus.untracked;
    if (!mounted) return;
    final name = absPath.split('/').last;
    final tr = context.t.cockpit.fileTreePanel;
    final ok = await showConfirmDialog(
      context,
      title: isNew ? tr.deleteNewFileTitle : tr.discardChangesTitle,
      message: isNew
          ? tr.deleteNewFileMessage(name: name)
          : tr.discardOneMessage(name: name),
      confirmLabel: isNew ? context.t.common.delete : tr.discard,
      danger: true,
    );
    if (!ok || !mounted) return;
    final err = await action(absPath);
    if (err != null && mounted) {
      await _showGitError(fileOperationErrorMessage(context, err));
    }
  }

  Future<void> _discardAll(List<String> paths) async {
    final action = widget.onDiscardFile;
    if (action == null || paths.isEmpty) return;
    final newFiles = <String>[];
    final trackedFiles = <String>[];
    for (final path in paths) {
      final isNew =
          await widget.isNewGitFile?.call(path) ??
          widget.gitStatusOf(path) == GitFileStatus.untracked;
      (isNew ? newFiles : trackedFiles).add(path);
    }
    if (!mounted) return;

    // Em lote misto, arquivos novos são deliberadamente preservados. Quando
    // todos são novos, não há nada restaurável: oferece apagar o lote inteiro.
    final deleteAll = trackedFiles.isEmpty;
    final targets = deleteAll ? newFiles : trackedFiles;
    final tr = context.t.cockpit.fileTreePanel;
    final ok = await showConfirmDialog(
      context,
      title: deleteAll ? tr.deleteAllNewFilesTitle : tr.discardChangesTitle,
      message: deleteAll
          ? tr.allNewFilesMessage(count: newFiles.length)
          : tr.discardTrackedMessage(
              count: trackedFiles.length,
              extra: newFiles.isEmpty
                  ? ''
                  : tr.discardTrackedExtra(count: newFiles.length),
            ),
      confirmLabel: deleteAll ? tr.deleteAll : tr.discard,
      danger: true,
    );
    if (!ok || !mounted) return;
    for (final path in targets) {
      final err = await action(path);
      if (err != null) {
        if (mounted) {
          await _showGitError(fileOperationErrorMessage(context, err));
        }
        return;
      }
    }
  }

  Future<void> _showChangedFileMenu(
    String absPath,
    Offset pos, {
    required bool staged,
  }) async {
    final name = absPath.split('/').last;
    final tr = context.t.cockpit.fileTreePanel;
    final pick = await showAppMenu<String>(
      context,
      globalPosition: pos,
      items: [
        AppMenuItem(
          value: 'diff',
          label: tr.viewDiff,
          icon: Icons.difference_outlined,
        ),
        if (widget.onCommitFile != null)
          AppMenuItem(
            value: 'commit',
            label: staged ? tr.commit : tr.stageAndCommit,
            icon: Icons.check_circle_outline,
          ),
        if (staged && widget.onUnstageFile != null)
          AppMenuItem(
            value: 'unstage',
            label: tr.unstage,
            icon: Icons.remove_circle_outline,
          )
        else if (!staged && widget.onStageFile != null)
          AppMenuItem(
            value: 'stage',
            label: tr.stageChanges,
            icon: Icons.add_circle_outline,
          ),
        if (widget.onDiscardFile != null)
          AppMenuItem(
            value: 'discard',
            label: tr.discardChanges,
            icon: Icons.undo,
            danger: true,
          ),
      ],
    );
    if (pick == null || !mounted) return;
    switch (pick) {
      case 'diff':
        widget.onOpenDiff(absPath);
      case 'commit':
        await showCommitMessageDialog(
          context,
          fileName: name,
          staged: staged,
          onCommit: (message) => widget.onCommitFile!(absPath, message),
          onGenerate: widget.onGenerateCommitMessage == null
              ? null
              : () => widget.onGenerateCommitMessage!(absPath),
          onCancelGenerate: widget.onCancelCommitMessageGeneration,
          generatorLabel: widget.commitMessageGeneratorLabel,
        );
      case 'stage':
        final err = await widget.onStageFile!(absPath);
        if (err != null && mounted) await _showGitError(err);
      case 'unstage':
        final err = await widget.onUnstageFile!(absPath);
        if (err != null && mounted) await _showGitError(err);
      case 'discard':
        await _discardOne(absPath);
    }
  }

  Future<void> _generateStagedCommitMessage() async {
    final generate = widget.onGenerateStagedCommitMessage;
    if (generate == null || _generatingCommit || _committing) return;
    setState(() {
      _generatingCommit = true;
      _commitError = null;
    });
    final result = await generate();
    if (!mounted) return;
    result.fold<void>(
      (draft) {
        _commitMessage.value = TextEditingValue(
          text: draft.message,
          selection: TextSelection.collapsed(offset: draft.message.length),
        );
        setState(() {
          _generatingCommit = false;
          _commitError = draft.warning;
        });
      },
      (error) => setState(() {
        _generatingCommit = false;
        // Cancelamento é ação do usuário, não erro a exibir em vermelho.
        _commitError = error.kind == AutomationErrorKind.cancelled
            ? null
            : automationErrorMessage(context, error);
      }),
    );
  }

  Future<void> _cancelStagedCommitGeneration() async {
    await widget.onCancelCommitMessageGeneration?.call();
    if (mounted) setState(() => _generatingCommit = false);
  }

  Future<void> _commitStaged() async {
    final message = _commitMessage.text.trim();
    if (_committing) return;
    if (message.isEmpty) {
      setState(
        () => _commitError = context.t.cockpit.fileTreePanel.enterCommitMessage,
      );
      return;
    }
    if (widget.onCommitStaged == null) {
      setState(
        () => _commitError = context.t.cockpit.fileTreePanel.commitUnavailable,
      );
      return;
    }
    setState(() {
      _committing = true;
      _commitError = null;
    });
    final error = await widget.onCommitStaged!(
      message,
      amendHash: _amend ? _amendHash : null,
    );
    if (!mounted) return;
    setState(() {
      _committing = false;
      _commitError = error;
      if (error == null) _commitMessage.clear();
    });
  }

  Future<void> _showGitError(String message) => showConfirmDialog(
    context,
    title: context.t.cockpit.fileTreePanel.gitErrorTitle,
    message: message,
    confirmLabel: context.t.common.ok,
  );

  /// Cmd+Shift+F: revela a aba de busca (o campo é focado pelo próprio painel).
  void _onSearchFocusRequested() {
    if (widget.searchPanel != null && _tab != SidebarPanel.search) {
      _selectPanel(SidebarPanel.search);
    }
  }

  /// Token efetivo: refresh manual (botão) + revisão externa (VM). Ambos
  /// monotônicos → a soma muda sempre que qualquer um muda.
  int get _refreshToken => _localRefresh + widget.revision;

  bool _isUnder(String path, String root) =>
      path == root || path.startsWith('$root/');

  void _select(String path, [bool isFolder = false]) {
    setState(() {
      _selectedPath = path;
      _selectedIsFolder = isFolder;
    });
    // Pasta não passa pelo `onSelectFile` (que seta o highlight da VM); sem
    // limpar, o `effectiveSelected` ficaria preso no último arquivo aberto e a
    // pasta não acenderia. Limpar deixa o `_selectedPath` (a pasta) virar o
    // highlight efetivo.
    if (isFolder) widget.onClearSelection?.call();
    _treeFocus.requestFocus();
  }

  /// Limpa a seleção — chamado ao clicar numa área vazia da árvore. Zera o alvo
  /// local (→ New file/folder volta a mirar a raiz) e o highlight da VM.
  void _deselect() {
    if (_selectedPath == null && widget.selectedPath == null) return;
    setState(() {
      _selectedPath = null;
      _selectedIsFolder = false;
    });
    widget.onClearSelection?.call();
  }

  /// Pasta-alvo dos botões New file/New folder do **header**: a pasta
  /// selecionada, a pasta-mãe do arquivo selecionado, ou a raiz do workspace
  /// quando nada está selecionado.
  String? _headerCreateTarget() {
    final sel = _selectedPath;
    if (sel == null || sel.isEmpty) return widget.rootPath;
    if (_selectedIsFolder) return sel;
    final i = sel.lastIndexOf('/');
    return i > 0 ? sel.substring(0, i) : widget.rootPath;
  }

  /// Dispara o New file/folder do header no alvo resolvido.
  void _headerCreate(bool isFolder) {
    final target = _headerCreateTarget();
    if (target == null || target.isEmpty) return;
    _startCreate(target, isFolder);
  }

  // ---- criação inline -------------------------------------------------------

  void _startCreate(String parentPath, bool isFolder) {
    setState(() {
      _pending = _PendingCreate(parentPath, isFolder);
      _renaming = null;
    });
  }

  void _cancelCreate() {
    if (_pending != null) setState(() => _pending = null);
  }

  /// Commit do input de criação. Devolve a mensagem de erro (mantém o input) ou
  /// `null` no sucesso (limpa — a árvore recarrega pela revisão da VM).
  Future<String?> _commitCreate(
    String parentPath,
    bool isFolder,
    String name,
  ) async {
    final r = await widget.onCreate(parentPath, name, isFolder);
    if (!mounted) return null;
    return r.fold((_) {
      setState(() => _pending = null);
      return null;
    }, (e) => fileOperationErrorMessage(context, e));
  }

  // ---- rename inline --------------------------------------------------------

  void _startRename(String path) {
    setState(() {
      _renaming = path;
      _pending = null;
    });
  }

  void _cancelRename() {
    if (_renaming != null) setState(() => _renaming = null);
  }

  Future<String?> _commitRename(String path, String newName) async {
    final r = await widget.onRename(path, newName);
    if (!mounted) return null;
    return r.fold((_) {
      {
        // A seleção segue o novo caminho.
        final parent = path.substring(0, path.lastIndexOf('/'));
        final newPath = '$parent/${newName.trim()}';
        setState(() {
          _renaming = null;
          if (_selectedPath != null && _isUnder(_selectedPath!, path)) {
            _selectedPath = newPath;
          }
        });
      }
      return null;
    }, (e) => fileOperationErrorMessage(context, e));
  }

  // ---- deleção --------------------------------------------------------------

  Future<void> _requestDelete(String path) async {
    final name = path.split('/').where((p) => p.isNotEmpty).last;
    final tr = context.t.cockpit.fileTreePanel;
    // Confirma sempre. No macOS o destino é a Lixeira (reversível); nas demais
    // plataformas a deleção é permanente — a mensagem reflete a diferença.
    final ok = await showConfirmDialog(
      context,
      title: tr.deleteQuestionTitle,
      message: Platform.isMacOS
          ? tr.moveToTrash(name: name)
          : tr.permanentlyDelete(name: name),
      confirmLabel: context.t.common.delete,
      danger: true,
    );
    if (!ok || !mounted) return;
    final r = await widget.onDelete(path);
    if (!mounted) return;
    r.fold(
      (_) {
        if (_selectedPath != null && _isUnder(_selectedPath!, path)) {
          setState(() => _selectedPath = null);
        }
      },
      (e) => showInfoDialog(
        context,
        title: tr.couldNotDeleteTitle,
        message: fileOperationErrorMessage(context, e),
      ),
    );
  }

  // ---- mover (drag-and-drop) ------------------------------------------------

  /// Drop de [path] numa pasta [targetDir]: move mantendo o nome. Confirma
  /// sempre antes de tocar o disco. A validação (mesma pasta = no-op, pasta
  /// dentro de si mesma) fica na VM; falha vira dialog. A seleção segue o
  /// novo caminho.
  // ---- drop nativo (desktop_drop) ------------------------------------------

  /// Pasta da árvore sob [globalPosition], via hit-test dos `MetaData` que
  /// cada linha de pasta carrega. `null` = espaço vazio / arquivo (→ raiz).
  String? _nativeDropFolderAt(Offset globalPosition) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      result,
      globalPosition,
      View.of(context).viewId,
    );
    for (final entry in result.path) {
      final target = entry.target;
      if (target is RenderMetaData && target.metaData is _FolderDropMeta) {
        return (target.metaData as _FolderDropMeta).path;
      }
    }
    return null;
  }

  void _setNativeDrop(Offset? globalPosition) {
    final folder = globalPosition == null
        ? null
        : _nativeDropFolderAt(globalPosition);
    final over = globalPosition != null;
    if (folder == _nativeDropFolder && over == _nativeDropOver) return;
    setState(() {
      _nativeDropFolder = folder;
      _nativeDropOver = over;
    });
  }

  Future<void> _onNativeDrop(DropDoneDetails d) async {
    final targetDir = _nativeDropFolderAt(d.globalPosition) ?? widget.rootPath;
    _setNativeDrop(null);
    final import = widget.onImport;
    if (import == null || targetDir.isEmpty) return;
    // `desktop_drop` entrega o caminho nativo (`\` no Windows): canoniza.
    final sources = d.files
        .map((f) => normalizePath(f.path))
        .where((p) => p.isNotEmpty)
        .toList();
    if (sources.isEmpty) return;
    final tr = context.t.cockpit.fileTreePanel;
    // Um item entra direto; vários pedem confirmação (é fácil soltar sem
    // querer uma seleção inteira do Finder).
    if (sources.length > 1) {
      final destName = targetDir.split('/').where((p) => p.isNotEmpty).last;
      final ok = await showConfirmDialog(
        context,
        title: tr.importQuestionTitle,
        message: tr.importMessage(count: sources.length, dest: destName),
        confirmLabel: tr.importAction,
      );
      if (!ok || !mounted) return;
    }
    final r = await import(sources, targetDir);
    if (!mounted) return;
    r.fold(
      (_) {},
      (e) => showInfoDialog(
        context,
        title: tr.couldNotImportTitle,
        message: fileOperationErrorMessage(context, e),
      ),
    );
  }

  Future<void> _requestMove(String path, String targetDir) async {
    // Um drop na pasta atual não move nada (inclusive quando a própria linha
    // recusa o drop e o alvo da raiz o recebe).
    if (p.dirname(path) == targetDir) return;
    final name = path.split('/').where((p) => p.isNotEmpty).last;
    final destName = targetDir.split('/').where((p) => p.isNotEmpty).lastOrNull;
    final tr = context.t.cockpit.fileTreePanel;
    final ok = await showConfirmDialog(
      context,
      title: tr.moveQuestionTitle,
      message: tr.moveMessage(name: name, dest: destName ?? '/'),
      confirmLabel: tr.moveAction,
    );
    if (!ok || !mounted) return;
    final r = await widget.onMove(path, targetDir);
    if (!mounted) return;
    r.fold(
      (_) {
        if (_selectedPath != null && _isUnder(_selectedPath!, path)) {
          setState(() => _selectedPath = '$targetDir/$name');
        }
      },
      (e) => showInfoDialog(
        context,
        title: tr.couldNotMoveTitle,
        message: fileOperationErrorMessage(context, e),
      ),
    );
  }

  // ---- copiar / recortar / colar --------------------------------------------

  /// Cola o clipboard dentro de [targetDir] (menu de pasta, ou resolvido pelo
  /// atalho). Falha vira dialog; a árvore recarrega pela revisão da VM.
  Future<void> _requestPaste(String targetDir) async {
    final r = await widget.onPaste(targetDir);
    if (!mounted) return;
    r.fold(
      (_) {},
      (e) => showInfoDialog(
        context,
        title: context.t.cockpit.fileTreePanel.couldNotPasteTitle,
        message: fileOperationErrorMessage(context, e),
      ),
    );
  }

  /// Pasta-alvo do paste via atalho: a pasta selecionada, a pasta-mãe do arquivo
  /// selecionado, ou a raiz do workspace (mesma lógica do New file/folder).
  String? _pasteTarget() => _headerCreateTarget();

  void _copySelected() {
    final p = _selectedPath;
    if (p != null && !_editing) widget.onCopy(p);
  }

  void _cutSelected() {
    final p = _selectedPath;
    if (p != null && !_editing) widget.onCut(p);
  }

  void _pasteSelected() {
    if (_editing || !widget.canPaste) return;
    final target = _pasteTarget();
    if (target != null && target.isNotEmpty) _requestPaste(target);
  }

  // ---- atalhos de teclado ---------------------------------------------------

  bool get _editing => _pending != null || _renaming != null;

  void _renameSelected() {
    final p = _selectedPath;
    if (p != null && !_editing) _startRename(p);
  }

  void _deleteSelected() {
    final p = _selectedPath;
    if (p != null && !_editing) _requestDelete(p);
  }

  /// Handler de teclado **no próprio nó focado** (mais confiável que depender do
  /// bubbling até um `CallbackShortcuts` ancestral). Delete/Backspace apagam;
  /// Enter (macOS) / F2 (Win/Linux) renomeiam o selecionado.
  KeyEventResult _onTreeKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || _editing) return KeyEventResult.ignored;
    final key = event.logicalKey;

    // Copiar / recortar / colar (Cmd no macOS, Ctrl no resto). Paste dispensa
    // seleção (cai na raiz); copy/cut exigem um item selecionado.
    final mod = HardwareKeyboard.instance;
    final accel = Platform.isMacOS ? mod.isMetaPressed : mod.isControlPressed;
    if (accel) {
      if (key == LogicalKeyboardKey.keyC && _selectedPath != null) {
        _copySelected();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyX && _selectedPath != null) {
        _cutSelected();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyV && widget.canPaste) {
        _pasteSelected();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (_selectedPath == null) return KeyEventResult.ignored;
    final isDelete =
        key == LogicalKeyboardKey.delete ||
        (Platform.isMacOS && key == LogicalKeyboardKey.backspace);
    final isRename = Platform.isMacOS
        ? key == LogicalKeyboardKey.enter ||
              key == LogicalKeyboardKey.numpadEnter
        : key == LogicalKeyboardKey.f2;
    if (isDelete) {
      _deleteSelected();
      return KeyEventResult.handled;
    }
    if (isRename) {
      _renameSelected();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // Usa o selectedPath da VM se disponível, senão o local.
    final effectiveSelected = widget.selectedPath ?? _selectedPath;

    // Compatibilidade com consumidores antigos que ainda fornecem apenas o
    // agregado [changedPaths]. O fluxo atual sempre envia os dois mapas.
    final legacyChanges =
        widget.stagedPaths.isEmpty && widget.unstagedPaths.isEmpty
        ? widget.changedPaths
        : const <String>[];
    final effectiveStaged = legacyChanges.isEmpty
        ? widget.stagedPaths
        : legacyChanges
              .where((path) => widget.gitStatusOf(path) == GitFileStatus.staged)
              .toList();
    final effectiveUnstaged = legacyChanges.isEmpty
        ? widget.unstagedPaths
        : legacyChanges
              .where((path) => widget.gitStatusOf(path) != GitFileStatus.staged)
              .toList();

    final edit = _TreeEdit(
      pending: _pending,
      renaming: _renaming,
      selectedPath: effectiveSelected,
      revealPath: widget.revealPath,
      revealExpand: _revealExpand,
      revealGen: _revealGen,
      collapseGen: _collapseGen,
      fileNestingEnabled: widget.fileNestingEnabled,
      fileNestingAutoExpand: widget.fileNestingAutoExpand,
      fileNestingPatterns: widget.fileNestingPatterns,
      onSelect: _select,
      onOpenFile: widget.onOpenFile,
      onTapFile: widget.onTapFile,
      onSelectFile: widget.onSelectFile,
      onOpenWith: widget.onOpenWith,
      onOpenInWindow: widget.onOpenInWindow,
      onOpenLayout: widget.onOpenLayout,
      onOpenAsSource: widget.onOpenAsSource,
      onCreateInFolder: widget.onCreateInFolder,
      agentLaunchers: widget.agentLaunchers,
      onStartCreate: _startCreate,
      onCancelCreate: _cancelCreate,
      onCommitCreate: _commitCreate,
      onStartRename: _startRename,
      onCancelRename: _cancelRename,
      onCommitRename: _commitRename,
      onRequestDelete: _requestDelete,
      onRequestMove: _requestMove,
      nativeDropFolder: _nativeDropFolder,
      onCopy: widget.onCopy,
      onCut: widget.onCut,
      onRequestPaste: _requestPaste,
      canPaste: widget.canPaste,
      onShowDiff: widget.onOpenDiff,
      gitStatusOf: widget.gitStatusOf,
      listChildren: widget.listChildren,
    );

    // Aba efetiva: source-control só existe em repo git; busca só com projeto.
    // Se a condição da aba ativa sumiu, cai de volta pra Files.
    final hasSearch = widget.searchPanel != null;
    var tab = _tab;
    if (tab == SidebarPanel.sourceControl && !widget.isGitRepo) {
      tab = SidebarPanel.files;
    }
    if (tab == SidebarPanel.search && !hasSearch) {
      tab = SidebarPanel.files;
    }
    final hasDatabase = widget.databasePanel != null;
    if (tab == SidebarPanel.database && !hasDatabase) {
      tab = SidebarPanel.files;
    }
    final hasGallery = widget.galleryPanel != null;
    if (tab == SidebarPanel.gallery && !hasGallery) {
      tab = SidebarPanel.files;
    }
    final hasTelemetry = widget.telemetryPanel != null;
    if (tab == SidebarPanel.telemetry && !hasTelemetry) {
      tab = SidebarPanel.files;
    }
    final scMode = tab == SidebarPanel.sourceControl;
    final searchMode = tab == SidebarPanel.search;
    final dbMode = tab == SidebarPanel.database;
    final galleryMode = tab == SidebarPanel.gallery;
    final telemetryMode = tab == SidebarPanel.telemetry;

    return Container(
      width: widget.width,
      decoration: BoxDecoration(
        color: colors.bg,
        border: Border(left: BorderSide(color: colors.border)),
      ),
      child: Column(
        children: [
          Container(
            height: 40,
            padding: const EdgeInsets.only(left: 14, right: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Row(
              children: [
                _HeaderIcon(
                  icon: Icons.folder_outlined,
                  tooltip: context.t.cockpit.fileTreePanel.filesTooltip,
                  selected: tab == SidebarPanel.files,
                  onTap: () => _selectPanel(SidebarPanel.files),
                ),
                if (hasSearch)
                  _HeaderIcon(
                    icon: Icons.search,
                    tooltip: context.t.cockpit.fileTreePanel.searchTooltip,
                    selected: searchMode,
                    onTap: () => _selectPanel(SidebarPanel.search),
                  ),
                if (widget.isGitRepo)
                  _HeaderIcon(
                    key: const ValueKey('source-control-tab'),
                    icon: Icons.account_tree_outlined,
                    tooltip:
                        context.t.cockpit.fileTreePanel.sourceControlTooltip,
                    selected: scMode,
                    onTap: () => _selectPanel(SidebarPanel.sourceControl),
                  ),
                if (hasDatabase)
                  _HeaderIcon(
                    key: const ValueKey('database-tab'),
                    icon: Icons.storage,
                    tooltip: context.t.cockpit.fileTreePanel.databaseTooltip,
                    selected: dbMode,
                    onTap: () => _selectPanel(SidebarPanel.database),
                  ),
                if (hasTelemetry)
                  _HeaderIcon(
                    key: const ValueKey('telemetry-tab'),
                    icon: Icons.monitor_heart_outlined,
                    tooltip: context.t.cockpit.telemetry.tooltip,
                    selected: telemetryMode,
                    onTap: () => _selectPanel(SidebarPanel.telemetry),
                  ),
                if (hasGallery)
                  _HeaderIcon(
                    key: const ValueKey('gallery-tab'),
                    icon: Icons.auto_awesome_mosaic_outlined,
                    tooltip: context.t.cockpit.fileTreePanel.galleryTooltip,
                    selected: galleryMode,
                    onTap: () => _selectPanel(SidebarPanel.gallery),
                  ),
              ],
            ),
          ),
          // Título da aba ativa + ações contextuais ao lado, no padrão do
          // painel Database (a barra de tabs acima fica só com as tabs).
          if (widget.rootPath.isNotEmpty && tab == SidebarPanel.files)
            _PanelHeader(
              title: context.t.cockpit.fileTreePanel.sectionFiles,
              actions: [
                if (_solutions.isNotEmpty)
                  _PanelHeaderAction(
                    key: const ValueKey('solution-mode-toggle'),
                    mark: (color) => _SolutionMark(color: color),
                    tooltip: _solutionMode
                        ? context.t.cockpit.fileTreePanel.explorerTooltip
                        : context.t.cockpit.fileTreePanel.solutionTooltip,
                    selected: _solutionMode,
                    onTap: _toggleSolutionMode,
                  ),
                if (_solutionMode && _solutions.length > 1)
                  _PanelHeaderAction(
                    key: const ValueKey('solution-switcher'),
                    icon: Icons.swap_horiz,
                    tooltip: context.t.cockpit.fileTreePanel.switchSolution,
                    onTap: () {
                      _showSolutionSwitcher();
                    },
                  ),
                // "New file/folder": pasta/arquivo selecionado, senão a raiz
                // do workspace. No modo Solution a árvore é lógica.
                if (!_solutionMode &&
                    (_headerCreateTarget()?.isNotEmpty ?? false)) ...[
                  _PanelHeaderAction(
                    icon: Icons.note_add_outlined,
                    tooltip: context.t.cockpit.fileTreePanel.newFile,
                    onTap: () => _headerCreate(false),
                  ),
                  _PanelHeaderAction(
                    icon: Icons.create_new_folder_outlined,
                    tooltip: context.t.cockpit.fileTreePanel.newFolder,
                    onTap: () => _headerCreate(true),
                  ),
                ],
                _PanelHeaderAction(
                  icon: Icons.unfold_less,
                  tooltip: context.t.cockpit.fileTreePanel.collapseAll,
                  onTap: () => setState(() => _collapseGen++),
                ),
                _PanelHeaderAction(
                  icon: Icons.refresh,
                  tooltip: context.t.cockpit.fileTreePanel.refreshTooltip,
                  onTap: () {
                    setState(() => _localRefresh++);
                    _detectSolutions();
                    if (_solutionMode) _loadSolution(refresh: true);
                  },
                ),
              ],
            ),
          if (widget.rootPath.isNotEmpty && galleryMode)
            _PanelHeader(title: context.t.cockpit.fileTreePanel.sectionGallery),
          if (widget.rootPath.isNotEmpty && scMode)
            _PanelHeader(
              title: context.t.cockpit.fileTreePanel.sectionSourceControl,
              actions: [
                _PanelHeaderAction(
                  key: const ValueKey('source-control-changes-tab'),
                  icon: Icons.edit_note_outlined,
                  tooltip: context.t.cockpit.fileTreePanel.changes,
                  selected: _sourceControlView == _SourceControlView.changes,
                  onTap: () => setState(
                    () => _sourceControlView = _SourceControlView.changes,
                  ),
                ),
                _PanelHeaderAction(
                  key: const ValueKey('source-control-history-tab'),
                  icon: Icons.history,
                  tooltip: context.t.cockpit.fileTreePanel.history,
                  selected: _sourceControlView == _SourceControlView.history,
                  onTap: () => setState(
                    () => _sourceControlView = _SourceControlView.history,
                  ),
                ),
              ],
            ),
          Expanded(
            child: widget.rootPath.isEmpty
                ? Center(
                    child: Text(
                      context.t.cockpit.fileTreePanel.noFolderMessage,
                      textAlign: TextAlign.center,
                      style: context.typo.label.copyWith(color: colors.text3),
                    ),
                  )
                : searchMode
                ? (widget.searchPanel ?? const SizedBox.shrink())
                : dbMode
                ? (widget.databasePanel ?? const SizedBox.shrink())
                : galleryMode
                ? (widget.galleryPanel ?? const SizedBox.shrink())
                : telemetryMode
                ? (widget.telemetryPanel ?? const SizedBox.shrink())
                : scMode
                ? _sourceControlView == _SourceControlView.history
                      ? GitHistoryPanel(
                          roots: [
                            for (final root in widget.roots)
                              GitHistoryRoot(
                                path: root.path,
                                name: root.name,
                                branch: root.git?.branch,
                              ),
                          ],
                          loadHistory:
                              widget.onLoadGitHistory ??
                              (_) async => const Success([]),
                          loadFiles:
                              widget.onLoadGitHistoryFiles ??
                              (_, _) async => const Success([]),
                          onOpenFileDiff:
                              widget.onOpenGitHistoryDiff ?? (_, _, _) async {},
                          refreshToken: widget.gitHistoryRevision,
                        )
                      : _ChangedTree(
                          rootPath: widget.rootPath,
                          roots: widget.roots,
                          onFileContextMenu: _showChangedFileMenu,
                          onStageToggle: _toggleStage,
                          onStageAll: _toggleStageAll,
                          onDiscard: _discardOne,
                          onDiscardAll: _discardAll,
                          isFolderExpanded: (path, staged) =>
                              _sourceControlFolderExpanded[(staged, path)] ??
                              true,
                          onFolderExpansionChanged: (path, staged, expanded) =>
                              setState(() {
                                _sourceControlFolderExpanded[(staged, path)] =
                                    expanded;
                              }),
                          stagedPaths: effectiveStaged,
                          unstagedPaths: effectiveUnstaged,
                          gitStatusOf: widget.gitStatusOf,
                          selectedPath: effectiveSelected,
                          onOpenDiff: widget.onOpenDiff,
                          viewAsTree: _sourceControlTree,
                          onToggleViewMode: () {
                            final next = !_sourceControlTree;
                            setState(() => _sourceControlTree = next);
                            widget.onSourceControlViewModeChanged?.call(
                              next
                                  ? SourceControlViewMode.tree
                                  : SourceControlViewMode.list,
                            );
                          },
                          onTapDiff: (path) {
                            _select(path);
                            (widget.onTapDiff ?? widget.onOpenDiff)(path);
                          },
                          onOpenFile: (path) {
                            final openChanged = widget.onOpenChangedFile;
                            if (openChanged != null) {
                              openChanged(path);
                            } else {
                              widget.onOpenFile(path);
                            }
                          },
                        )
                : _solutionMode && _solutions.isNotEmpty
                ? _solutionBody()
                : DropTarget(
                    // Drop NATIVO do SO (Finder/Explorer/GTK): a pasta sob o
                    // cursor recebe; o espaço vazio manda pra raiz.
                    enable: widget.onImport != null,
                    onDragEntered: (d) => _setNativeDrop(d.globalPosition),
                    onDragUpdated: (d) => _setNativeDrop(d.globalPosition),
                    onDragExited: (_) => _setNativeDrop(null),
                    onDragDone: (d) => _onNativeDrop(d),
                    child: Focus(
                      focusNode: _treeFocus,
                      onKeyEvent: _onTreeKey,
                      // Soltar no espaço vazio da árvore move pra RAIZ do
                      // workspace (as pastas, mais internas, capturam antes).
                      child: DragTarget<String>(
                        onWillAcceptWithDetails: (d) =>
                            d.data != widget.rootPath,
                        onAcceptWithDetails: (d) =>
                            _requestMove(d.data, widget.rootPath),
                        // Tap na área vazia da árvore → deseleciona (o New file/
                        // folder volta a mirar a raiz). As linhas têm onTap próprio
                        // (descendentes), então o tap nelas não chega aqui.
                        builder: (context, candidates, _) => GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: _deselect,
                          // Botão direito / toque longo no espaço vazio abaixo
                          // da árvore → menu de PASTA mirando a raiz (novo
                          // arquivo/pasta, colar, terminal…). As linhas têm o
                          // gesto próprio (mais interno, vence na arena), então
                          // só o vazio chega aqui.
                          child: ContextMenuGesture(
                            behavior: HitTestBehavior.translucent,
                            onMenu: (pos) => _showNodeMenu(
                              context,
                              pos,
                              _folderMenuSpec(
                                edit,
                                path: widget.rootPath,
                                name: p.basename(widget.rootPath),
                              ),
                            ),
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 6,
                              ),
                              // Árvore única da raiz do workspace, mesmo em
                              // multi-root; a coloração git resolve a root dona
                              // por caminho absoluto, e a divisão por repo vive
                              // no Source Control (lá é onde importa).
                              child: _DirView(
                                path: widget.rootPath,
                                rootPath: widget.rootPath,
                                depth: 0,
                                refreshToken: _refreshToken,
                                edit: edit,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          if (scMode && _sourceControlView == _SourceControlView.changes)
            _CommitComposer(
              controller: _commitMessage,
              height: _commitHeight,
              onResize: (delta) => setState(() {
                _commitHeight = (_commitHeight - delta).clamp(170.0, 520.0);
              }),
              submitting: _committing,
              generating: _generatingCommit,
              amend: _amend,
              amendHash: _amendHash,
              amendSubject: _amendSubject,
              loadCommits: widget.onLoadCommits,
              loadMessage: widget.onLoadCommitMessage,
              onAmendChanged: (value, hash, message, subject) => setState(() {
                _amend = value;
                _amendHash = hash;
                _amendSubject = subject;
                if (message != null) _commitMessage.text = message;
              }),
              error: _commitError,
              onChanged: () => setState(() => _commitError = null),
              onGenerate: widget.onGenerateStagedCommitMessage == null
                  ? null
                  : _generateStagedCommitMessage,
              onCancelGenerate: _cancelStagedCommitGeneration,
              generatorLabel: widget.commitMessageGeneratorLabel,
              onCommit: _commitStaged,
            ),
          if (!scMode) ?widget.tasksPanel,
          ?widget.footer,
        ],
      ),
    );
  }
}

/// Composer fixado no rodapé do Source Control.
class _CommitComposer extends StatelessWidget {
  const _CommitComposer({
    required this.controller,
    required this.height,
    required this.onResize,
    required this.submitting,
    required this.generating,
    required this.amend,
    required this.onAmendChanged,
    required this.onChanged,
    required this.onCancelGenerate,
    required this.onCommit,
    this.amendHash,
    this.amendSubject,
    this.loadCommits,
    this.loadMessage,
    this.onGenerate,
    this.generatorLabel,
    this.error,
  });
  final TextEditingController controller;
  final double height;
  final ValueChanged<double> onResize;
  final bool submitting, generating, amend;
  final String? amendHash, amendSubject, error;
  final Future<List<GitCommit>> Function()? loadCommits;
  final Future<String?> Function(String hash)? loadMessage;
  final void Function(bool, String?, String?, String?) onAmendChanged;
  final VoidCallback onChanged, onCancelGenerate, onCommit;
  final VoidCallback? onGenerate;
  final String? generatorLabel;

  static String _truncate(String value, int max) =>
      value.length > max ? '${value.substring(0, max)}...' : value;

  Future<void> _pickCommit(BuildContext context) async {
    if (loadCommits == null) return;
    final commits = await loadCommits!();
    if (!context.mounted) return;
    final picked = await showAppMenu<GitCommit>(
      context,
      items: [
        for (final (index, commit) in commits.take(5).indexed)
          AppMenuItem(
            value: commit,
            label: commit.subject,
            labelWidget: index == 0
                ? RichText(
                    text: TextSpan(
                      style: context.typo.body.copyWith(
                        fontSize: 13,
                        color: context.colors.text,
                      ),
                      children: [
                        TextSpan(
                          text: 'last commit ',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(text: commit.subject),
                      ],
                    ),
                  )
                : null,
          ),
      ],
    );
    if (picked == null || !context.mounted) return;
    final message = await loadMessage?.call(picked.hash);
    if (!context.mounted) return;
    onAmendChanged(true, picked.hash, message, picked.subject);
  }

  Widget _commitPicker(BuildContext context) {
    final colors = context.colors;
    final label = amendSubject == null
        ? context.t.cockpit.fileTreePanel.lastCommit
        : _truncate(amendSubject!, 20);

    return HoverTap(
      key: const ValueKey('amend-commit-picker'),
      onTap: submitting || generating ? null : () => _pickCommit(context),
      borderRadius: BorderRadius.circular(4),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: context.typo.label.copyWith(
              color: submitting || generating ? colors.text4 : colors.accent,
              fontSize: 11,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(width: 2),
          Icon(
            Icons.keyboard_arrow_down,
            size: 14,
            color: submitting || generating ? colors.text4 : colors.accent,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tr = context.t.cockpit.fileTreePanel;
    return SizedBox(
      height: height,
      child: Container(
        decoration: BoxDecoration(
          color: colors.bg,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PanelResizeHandle(onResizeDelta: onResize),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 12,
                  right: 8,
                  bottom: 16.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 34.0,
                      child: Row(
                        key: const ValueKey('commit-composer-toolbar'),
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 4.0,
                            children: [
                              Checkbox(
                                state: amend
                                    ? CheckboxState.checked
                                    : CheckboxState.unchecked,
                                onChanged: submitting || generating
                                    ? null
                                    : (v) async {
                                        if (v != CheckboxState.checked) {
                                          onAmendChanged(
                                            false,
                                            null,
                                            null,
                                            null,
                                          );
                                          return;
                                        }
                                        final commits =
                                            await loadCommits?.call() ??
                                            const <GitCommit>[];
                                        if (commits.isEmpty ||
                                            !context.mounted) {
                                          return;
                                        }
                                        final first = commits.first;
                                        final message = await loadMessage?.call(
                                          first.hash,
                                        );
                                        if (context.mounted) {
                                          onAmendChanged(
                                            true,
                                            first.hash,
                                            message,
                                            first.subject,
                                          );
                                        }
                                      },
                              ),
                              Text(
                                tr.amend,
                                style: context.typo.label.copyWith(
                                  color: colors.text,
                                  fontSize: 11,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              _commitPicker(context),
                            ],
                          ),
                          AppTooltip(
                            message: amend
                                ? tr.generateUnavailableWhileAmending
                                : generating
                                ? tr.cancelGeneration
                                : generatorLabel == null
                                ? tr.generateCommitMessage
                                : tr.generateWith(harness: generatorLabel!),
                            child: IconButton.outline(
                              key: const ValueKey(
                                'generate-staged-commit-message',
                              ),
                              onPressed: submitting || amend
                                  ? null
                                  : generating
                                  ? onCancelGenerate
                                  : onGenerate,
                              icon: generating
                                  ? const CircularProgressIndicator(size: 14)
                                  : const Icon(Icons.auto_awesome, size: 15),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        enabled: !submitting && !generating,
                        maxLines: null,
                        expands: true,
                        textAlignVertical: TextAlignVertical.top,
                        onChanged: (_) => onChanged(),
                        placeholder: Text(
                          context
                              .t
                              .cockpit
                              .fileTreePanel
                              .commitMessagePlaceholder,
                        ),
                        style: context.typo.mono.copyWith(
                          fontSize: 12,
                          color: colors.text,
                        ),
                        border: Border.all(color: colors.border),
                        borderRadius: BorderRadius.circular(4),
                        padding: const EdgeInsets.all(9),
                      ),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          error!,
                          style: context.typo.label.copyWith(
                            color: colors.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 7),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        PrimaryButton(
                          onPressed: submitting || generating ? null : onCommit,
                          child: submitting
                              ? CircularProgressIndicator(
                                  size: 16,
                                  color: onColor(context.colors.accent),
                                )
                              : Text(amend ? tr.amendCommit : tr.commit),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bundle das interações de edição da árvore — passado de cima a baixo pra evitar
/// explosão de props. Imutável: recriado a cada build do painel.
class _TreeEdit {
  const _TreeEdit({
    required this.pending,
    required this.renaming,
    required this.selectedPath,
    required this.revealPath,
    required this.revealExpand,
    required this.revealGen,
    required this.collapseGen,
    required this.fileNestingEnabled,
    required this.fileNestingAutoExpand,
    required this.fileNestingPatterns,
    required this.onSelect,
    required this.onOpenFile,
    required this.onTapFile,
    required this.onSelectFile,
    required this.onOpenWith,
    this.onOpenInWindow,
    this.onOpenLayout,
    this.onOpenAsSource,
    required this.onCreateInFolder,
    required this.agentLaunchers,
    required this.onStartCreate,
    required this.onCancelCreate,
    required this.onCommitCreate,
    required this.onStartRename,
    required this.onCancelRename,
    required this.onCommitRename,
    required this.onRequestDelete,
    required this.onRequestMove,
    required this.nativeDropFolder,
    required this.onCopy,
    required this.onCut,
    required this.onRequestPaste,
    required this.canPaste,
    required this.onShowDiff,
    required this.gitStatusOf,
    required this.listChildren,
  });

  final _PendingCreate? pending;
  final String? renaming;
  final String? selectedPath;
  final String? revealPath;

  /// Folders (paths) a expandir no reveal atual + a geração (consumida 1× por
  /// [_Folder]). Ver [FileTreePanel.revealPath].
  final Set<String> revealExpand;
  final int revealGen;

  /// Geração do "Collapse all": [_Folder] fecha quando ela avança.
  final int collapseGen;
  final bool fileNestingEnabled;
  final bool fileNestingAutoExpand;
  final Map<String, String> fileNestingPatterns;

  final void Function(String path, bool isFolder) onSelect;
  final ValueChanged<String> onOpenFile;
  final ValueChanged<String>? onTapFile;
  final ValueChanged<String>? onSelectFile;

  /// "Show git diff" (menu de contexto) → abre o diff do arquivo.
  final ValueChanged<String> onShowDiff;
  final ValueChanged<String> onOpenWith;
  final ValueChanged<String>? onOpenInWindow;
  final ValueChanged<String>? onOpenLayout;
  final ValueChanged<String>? onOpenAsSource;
  final void Function(String absolutePath, {String? command}) onCreateInFolder;
  final List<TreeAgentLauncher> agentLaunchers;

  final void Function(String parentPath, bool isFolder) onStartCreate;
  final VoidCallback onCancelCreate;
  final Future<String?> Function(String parentPath, bool isFolder, String name)
  onCommitCreate;

  final ValueChanged<String> onStartRename;
  final VoidCallback onCancelRename;
  final Future<String?> Function(String path, String newName) onCommitRename;

  final ValueChanged<String> onRequestDelete;

  /// Drop de um caminho arrastado numa pasta-alvo → move pra dentro dela.
  final void Function(String path, String targetDir) onRequestMove;

  /// Pasta sob o cursor durante um drop NATIVO (Finder/Explorer); `null` fora
  /// de pasta. Só realce: quem executa é o `DropTarget` do painel.
  final String? nativeDropFolder;

  /// Copiar / recortar o caminho pro clipboard interno da árvore.
  final ValueChanged<String> onCopy;
  final ValueChanged<String> onCut;

  /// Colar o item do clipboard dentro de [targetDir].
  final void Function(String targetDir) onRequestPaste;

  /// Habilita o item "Paste" no menu de contexto.
  final bool canPaste;

  final GitFileStatus? Function(String absolutePath) gitStatusOf;
  final Future<List<FileNode>> Function(String path) listChildren;
}

/// Carrega os filhos de uma pasta e os renderiza. Re-lê quando [refreshToken]
/// muda (Refresh manual ou mutação na VM).
class _DirView extends StatefulWidget {
  const _DirView({
    required this.path,
    required this.rootPath,
    required this.depth,
    required this.refreshToken,
    required this.edit,
  });

  final String path;
  final String rootPath;
  final int depth;
  final int refreshToken;
  final _TreeEdit edit;

  @override
  State<_DirView> createState() => _DirViewState();
}

class _DirViewState extends State<_DirView> {
  List<FileNode>? _children;
  Map<String, List<FileNode>> _groups = const <String, List<FileNode>>{};
  Map<String, Set<String>> _descendantPaths = const <String, Set<String>>{};
  Set<String> _hidden = const <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_DirView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) _load();
    if (oldWidget.edit.fileNestingEnabled != widget.edit.fileNestingEnabled ||
        !identical(
          oldWidget.edit.fileNestingPatterns,
          widget.edit.fileNestingPatterns,
        )) {
      final children = _children;
      if (children != null) _updateNesting(children);
    }
  }

  Future<void> _load() async {
    final children = await widget.edit.listChildren(widget.path);
    if (!mounted) return;
    setState(() {
      _children = children;
      _updateNesting(children);
    });
  }

  void _updateNesting(List<FileNode> children) {
    if (!widget.edit.fileNestingEnabled) {
      _groups = const <String, List<FileNode>>{};
      _descendantPaths = const <String, Set<String>>{};
      _hidden = const <String>{};
      return;
    }
    final groups = nestFiles(children, widget.edit.fileNestingPatterns);
    final descendants = <String, Set<String>>{};
    Set<String> collect(String path) => descendants.putIfAbsent(path, () {
      final paths = <String>{};
      for (final child in groups[path] ?? const <FileNode>[]) {
        paths.add(child.path);
        paths.addAll(collect(child.path));
      }
      return paths;
    });
    for (final path in groups.keys) {
      collect(path);
    }
    _groups = groups;
    _descendantPaths = descendants;
    _hidden = {
      for (final group in groups.values)
        for (final file in group) file.path,
    };
  }

  Widget _nestedFile(
    FileNode node,
    Map<String, List<FileNode>> groups,
    int depth,
  ) {
    final nested = groups[node.path] ?? const <FileNode>[];
    if (nested.isEmpty) return _fileRow(node, depth);
    return _NestedFile(
      key: ValueKey(node.path),
      depth: depth,
      autoExpand: widget.edit.fileNestingAutoExpand,
      collapseGen: widget.edit.collapseGen,
      revealPath: widget.edit.revealPath,
      revealGen: widget.edit.revealGen,
      descendantPaths: _descendantPaths[node.path] ?? const <String>{},
      row: _fileRow(node, depth),
      children: [
        for (final child in nested) _nestedFile(child, groups, depth + 1),
      ],
    );
  }

  Widget _fileRow(FileNode node, int depth) {
    final edit = widget.edit;
    // Arrasta o arquivo até o input (vira `@<rel>`).
    return _NodeDraggable(
      path: node.path,
      name: node.name,
      child: _RevealTarget(
        active: node.path == edit.revealPath,
        generation: edit.revealGen,
        child: _Row(
          depth: depth,
          isFolder: false,
          name: node.name,
          path: node.path,
          rootPath: widget.rootPath,
          selected: node.path == edit.selectedPath,
          renaming: edit.renaming == node.path,
          gitStatus: edit.gitStatusOf(node.path),
          onTap: () {
            edit.onSelect(node.path, false);
            edit.onSelectFile?.call(node.path);
            edit.onTapFile?.call(node.path);
          },
          onDoubleTap: () => edit.onOpenFile(node.path),
          onOpenWith: () => edit.onOpenWith(node.path),
          onOpenInWindow: edit.onOpenInWindow == null
              ? null
              : () => edit.onOpenInWindow!(node.path),
          onOpenLayout:
              edit.onOpenLayout == null ||
                  !node.name.toLowerCase().endsWith('.ckp')
              ? null
              : () => edit.onOpenLayout!(node.path),
          onOpenAsSource:
              edit.onOpenAsSource == null ||
                  !(FileReader.isBoard(node.name) ||
                      node.name.toLowerCase().endsWith('.kanban') ||
                      node.name.toLowerCase().endsWith('.panel') ||
                      OrchestrationDocument.isFilePath(node.path))
              ? null
              : () => edit.onOpenAsSource!(node.path),
          onStartRename: () => edit.onStartRename(node.path),
          onCommitRename: (name) => edit.onCommitRename(node.path, name),
          onCancelRename: edit.onCancelRename,
          onDelete: () => edit.onRequestDelete(node.path),
          onShowDiff: () => edit.onShowDiff(node.path),
          onCopy: () => edit.onCopy(node.path),
          onCut: () => edit.onCut(node.path),
          // Arquivo cola na pasta-mãe.
          onPaste: () => edit.onRequestPaste(widget.path),
          canPaste: edit.canPaste,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final children = _children;
    if (children == null) return const SizedBox.shrink();
    final edit = widget.edit;
    final pending = edit.pending;
    final showCreate = pending != null && pending.parentPath == widget.path;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Input de criação inline (no topo da pasta-alvo).
        if (showCreate)
          _InlineEntry(
            key: ValueKey('create:${widget.path}:${pending.isFolder}'),
            depth: widget.depth,
            isFolder: pending.isFolder,
            onSubmit: (name) =>
                edit.onCommitCreate(widget.path, pending.isFolder, name),
            onCancel: edit.onCancelCreate,
          ),
        // Pasta expandida VAZIA: sem linha filha não haveria onde clicar. Um
        // slot invisível da altura de uma linha recebe o botão direito / toque
        // longo e abre o menu da própria pasta (novo arquivo, colar…).
        if (children.isEmpty && !showCreate)
          ContextMenuGesture(
            behavior: HitTestBehavior.opaque,
            onMenu: (pos) => _showNodeMenu(
              context,
              pos,
              _folderMenuSpec(
                edit,
                path: widget.path,
                name: p.basename(widget.path),
              ),
            ),
            child: const SizedBox(height: 26, width: double.infinity),
          ),
        for (final node in children)
          // Pasta `.notebook` é um documento (caderno): vira linha de arquivo,
          // sem expandir — duplo clique abre a tab. Mesmo espírito do `.app`
          // do Finder (plano 62, passo 4).
          if (node.isDirectory && !isNotebookFolder(node.name))
            // Arrastável (mover pra outra pasta / citar no composer) e também
            // alvo de drop (o DragTarget fica dentro do _Folder, na linha).
            _NodeDraggable(
              path: node.path,
              name: node.name,
              child: _Folder(
                node: node,
                depth: widget.depth,
                refreshToken: widget.refreshToken,
                edit: edit,
              ),
            )
          else if (!_hidden.contains(node.path))
            _nestedFile(node, _groups, widget.depth),
      ],
    );
  }
}

class _NestedFile extends StatefulWidget {
  const _NestedFile({
    super.key,
    required this.depth,
    required this.autoExpand,
    required this.collapseGen,
    required this.revealPath,
    required this.revealGen,
    required this.descendantPaths,
    required this.row,
    required this.children,
  });

  final int depth;
  final bool autoExpand;
  final int collapseGen;
  final String? revealPath;
  final int revealGen;
  final Set<String> descendantPaths;
  final Widget row;
  final List<Widget> children;

  @override
  State<_NestedFile> createState() => _NestedFileState();
}

class _NestedFileState extends State<_NestedFile> {
  late bool _expanded = widget.autoExpand;
  int _collapseGen = -1;
  int _revealGen = -1;

  @override
  void didUpdateWidget(_NestedFile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoExpand != widget.autoExpand) {
      _expanded = widget.autoExpand;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_collapseGen != widget.collapseGen) {
      if (_collapseGen >= 0) _expanded = false;
      _collapseGen = widget.collapseGen;
    }
    if (_revealGen != widget.revealGen) {
      _revealGen = widget.revealGen;
      if (widget.revealPath != null &&
          widget.descendantPaths.contains(widget.revealPath)) {
        _expanded = true;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            widget.row,
            Positioned(
              left: 6 + widget.depth * 14,
              top: 0,
              bottom: 0,
              child: HoverTap(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Icon(
                  _expanded ? Icons.keyboard_arrow_down : Icons.chevron_right,
                  size: 15,
                  color: context.colors.text4,
                ),
              ),
            ),
          ],
        ),
        if (_expanded) ...widget.children,
      ],
    );
  }
}

/// Rola a árvore quando o alvo finalmente é montado. Como os diretórios são
/// lazy, esse momento pode ocorrer vários frames depois do pedido de reveal.
class _RevealTarget extends StatefulWidget {
  const _RevealTarget({
    required this.active,
    required this.generation,
    required this.child,
  });

  final bool active;
  final int generation;
  final Widget child;

  @override
  State<_RevealTarget> createState() => _RevealTargetState();
}

class _RevealTargetState extends State<_RevealTarget> {
  int _handledGeneration = -1;

  @override
  void initState() {
    super.initState();
    _scheduleReveal();
  }

  @override
  void didUpdateWidget(_RevealTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleReveal();
  }

  void _scheduleReveal() {
    if (!widget.active || widget.generation == _handledGeneration) return;
    _handledGeneration = widget.generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.active) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Folder extends StatefulWidget {
  const _Folder({
    required this.node,
    required this.depth,
    required this.refreshToken,
    required this.edit,
  });

  final FileNode node;
  final int depth;
  final int refreshToken;
  final _TreeEdit edit;

  @override
  State<_Folder> createState() => _FolderState();
}

class _FolderState extends State<_Folder> {
  bool _expanded = false;

  /// Última geração de reveal já processada por esta pasta (one-shot: expande no
  /// tick novo se for ancestral do alvo, depois deixa o usuário colapsar).
  int _revealGen = -1;

  /// Última geração de "Collapse all" aplicada por esta pasta.
  int _collapseGen = -1;

  /// Força abrir quando há criação pendente nesta pasta ou em algo abaixo dela
  /// (pra revelar o input inline alvo).
  bool get _forceExpand {
    final p = widget.edit.pending;
    if (p == null) return false;
    final path = widget.node.path;
    return p.parentPath == path || p.parentPath.startsWith('$path/');
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.edit;
    // "Collapse all": geração nova fecha esta pasta. Aplicado ANTES do reveal
    // pra um reveal disparado no mesmo frame ainda vencer (abrir o caminho do
    // arquivo). Só muda campo local, sem setState — estamos no build.
    if (edit.collapseGen != _collapseGen) {
      final first = _collapseGen == -1;
      _collapseGen = edit.collapseGen;
      if (!first) _expanded = false;
    }
    // Reveal one-shot: numa geração nova, se esta pasta é ancestral do arquivo
    // revelado, expande (pós-frame — não dá pra setState no build). Cascateia:
    // ao expandir, o _DirView filho monta, seus _Folder buildam com gen novo e
    // seguem a cadeia até o alvo. Consumido 1× por gen → colapsar depois vale.
    if (edit.revealGen != _revealGen) {
      _revealGen = edit.revealGen;
      if (!_expanded && edit.revealExpand.contains(widget.node.path)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_expanded) setState(() => _expanded = true);
        });
      }
    }
    final expanded = _expanded || _forceExpand;
    // Alvo de drop: soltar um caminho arrastado aqui move-o pra DENTRO da
    // pasta. Recusa a si mesma e descendentes (não dá pra mover pra dentro
    // de si); o highlight de hover indica o alvo válido.
    final row = DragTarget<String>(
      onWillAcceptWithDetails: (d) =>
          d.data != widget.node.path &&
          !widget.node.path.startsWith('${d.data}/'),
      onAcceptWithDetails: (d) => edit.onRequestMove(d.data, widget.node.path),
      builder: (context, candidates, _) => Container(
        decoration:
            candidates.isNotEmpty || edit.nativeDropFolder == widget.node.path
            ? BoxDecoration(
                color: context.colors.panel2,
                borderRadius: BorderRadius.circular(5),
              )
            : null,
        child: _Row(
          depth: widget.depth,
          isFolder: true,
          expanded: expanded,
          name: widget.node.name,
          path: widget.node.path,
          rootPath: widget.node.path, // (não usado em pasta)
          selected: widget.node.path == edit.selectedPath,
          renaming: edit.renaming == widget.node.path,
          gitStatus: edit.gitStatusOf(widget.node.path),
          onCreateInFolder: edit.onCreateInFolder,
          agentLaunchers: edit.agentLaunchers,
          onNewFile: () => edit.onStartCreate(widget.node.path, false),
          onNewFolder: () => edit.onStartCreate(widget.node.path, true),
          onOpenWith: () => edit.onOpenWith(widget.node.path),
          onOpenInWindow: edit.onOpenInWindow == null
              ? null
              : () => edit.onOpenInWindow!(widget.node.path),
          onStartRename: () => edit.onStartRename(widget.node.path),
          onCommitRename: (name) => edit.onCommitRename(widget.node.path, name),
          onCancelRename: edit.onCancelRename,
          onDelete: () => edit.onRequestDelete(widget.node.path),
          onCopy: () => edit.onCopy(widget.node.path),
          onCut: () => edit.onCut(widget.node.path),
          // Pasta cola dentro de si mesma.
          onPaste: () => edit.onRequestPaste(widget.node.path),
          canPaste: edit.canPaste,
          onTap: () {
            edit.onSelect(widget.node.path, true);
            setState(() => _expanded = !_expanded);
          },
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Marca a linha pro hit-test do drop NATIVO (ver `_nativeDropFolderAt`).
        MetaData(
          metaData: _FolderDropMeta(widget.node.path),
          behavior: HitTestBehavior.translucent,
          child: row,
        ),
        if (expanded)
          _DirView(
            path: widget.node.path,
            rootPath: widget.node.path,
            depth: widget.depth + 1,
            refreshToken: widget.refreshToken,
            edit: edit,
          ),
      ],
    );
  }
}

/// Caminho de [widget] relativo à sua root (absoluto se estiver fora dela).
String _relativeOf(_Row widget) {
  final root = widget.rootPath.endsWith('/')
      ? widget.rootPath
      : '${widget.rootPath}/';
  return widget.path.startsWith(root)
      ? widget.path.substring(root.length)
      : widget.path;
}

/// Spec de PASTA pro [_showNodeMenu] fora de uma linha (área vazia da árvore →
/// raiz; pasta expandida vazia → ela mesma). Mesmos callbacks que o [_Folder]
/// liga na sua linha, menos renomear/apagar/copiar/recortar; na raiz eles não
/// se aplicam e, dentro da pasta vazia, o alvo do gesto é o CONTEÚDO dela, não
/// a pasta em si.
_Row _folderMenuSpec(
  _TreeEdit edit, {
  required String path,
  required String name,
}) => _Row(
  depth: 0,
  isFolder: true,
  name: name,
  path: path,
  rootPath: path,
  onCreateInFolder: edit.onCreateInFolder,
  agentLaunchers: edit.agentLaunchers,
  onNewFile: () => edit.onStartCreate(path, false),
  onNewFolder: () => edit.onStartCreate(path, true),
  onOpenWith: () => edit.onOpenWith(path),
  onOpenInWindow: edit.onOpenInWindow == null
      ? null
      : () => edit.onOpenInWindow!(path),
  onPaste: () => edit.onRequestPaste(path),
  canPaste: edit.canPaste,
);

/// Menu de contexto de um nó da árvore. [spec] é um [_Row] usado só como
/// descrição (rótulos + callbacks): as linhas passam o próprio `widget`; a
/// área vazia da árvore e o slot de pasta vazia passam um spec de pasta
/// (ver [_folderMenuSpec]); os itens ficam idênticos aos da linha.
void _showNodeMenu(BuildContext context, Offset globalPosition, _Row widget) {
  final isFolder = widget.isFolder;
  final isFile = !isFolder;
  final tr = context.t.cockpit.fileTreePanel;
  showAppMenu<String>(
    context,
    minWidth: 220,
    globalPosition: globalPosition,
    items: [
      AppMenuItem(
        value: 'open-group',
        label: tr.open,
        icon: Icons.open_in_new,
        children: [
          if (isFile) ...[
            AppMenuItem(
              value: 'open',
              label: 'Cockpit',
              icon: Icons.open_in_new,
            ),
            AppMenuItem(
              value: 'openwith',
              label: tr.openWith,
              icon: Icons.launch_outlined,
            ),
            // Janela de documento própria (a aba, se houver, fica onde está).
            if (widget.onOpenInWindow != null)
              AppMenuItem(
                value: 'open-window',
                label: tr.openInNewWindow,
                icon: Icons.open_in_browser,
              ),
            // Open the source without replacing a specialized app or its terminals.
            if (widget.onOpenAsSource != null)
              AppMenuItem(
                value: 'as-source',
                label: OrchestrationDocument.isFilePath(widget.path)
                    ? 'JSON'
                    : widget.name.toLowerCase().endsWith('.panel')
                    ? 'HTML'
                    : 'Markdown',
                icon: Icons.notes_outlined,
              ),
            // Só arquivos `.ckp`: aplica o layout de orquestração de panes.
            if (widget.onOpenLayout != null)
              AppMenuItem(
                value: 'layout',
                label: tr.openLayout,
                icon: Icons.grid_view_outlined,
              ),
          ] else ...[
            AppMenuItem(
              value: 'terminal',
              label: tr.createTerminal,
              icon: Icons.terminal_outlined,
            ),
            AppMenuItem(
              value: 'reveal',
              label: tr.fileManager,
              icon: Icons.folder_open_outlined,
            ),
            // Pasta `.notebook` é um documento (caderno): também abre solta.
            if (widget.onOpenInWindow != null &&
                widget.name.toLowerCase().endsWith('.notebook'))
              AppMenuItem(
                value: 'open-window',
                label: tr.openInNewWindow,
                icon: Icons.open_in_browser,
              ),
            if (widget.agentLaunchers.isNotEmpty) const AppMenuItem.divider(),
            // Cada agente abre seu CLI no diretório escolhido.
            for (final a in widget.agentLaunchers)
              AppMenuItem(
                value: 'agent:${a.command}',
                label: a.label,
                leading: Center(
                  child: SvgPicture.asset(
                    a.assetPath,
                    width: 15,
                    height: 15,
                    colorFilter: a.monochrome
                        ? ColorFilter.mode(context.colors.text, BlendMode.srcIn)
                        : null,
                  ),
                ),
              ),
          ],
        ],
      ),
      if (isFile) ...[
        // Sempre visível; desabilitado quando o arquivo não tem mudança git.
        AppMenuItem(
          value: 'diff',
          label: tr.showGitDiff,
          icon: Icons.difference_outlined,
          enabled: widget.gitStatus != null,
        ),
      ],
      if (isFolder) ...[
        AppMenuItem(
          value: 'newfile',
          label: tr.newFile,
          icon: Icons.note_add_outlined,
        ),
        AppMenuItem(
          value: 'newfolder',
          label: tr.newFolder,
          icon: Icons.create_new_folder_outlined,
        ),
      ],
      // Sem callback (raiz do workspace via área vazia) o item não aparece:
      // renomear/apagar/recortar a raiz não faz sentido.
      if (widget.onStartRename != null)
        AppMenuItem(
          value: 'rename',
          label: tr.rename,
          icon: Icons.drive_file_rename_outline,
        ),
      if (widget.onDelete != null)
        AppMenuItem(
          value: 'delete',
          label: context.t.common.delete,
          icon: Icons.delete_outline,
        ),
      if (widget.onCopy != null)
        AppMenuItem(
          value: 'copy',
          label: tr.copy,
          icon: Icons.copy_all_outlined,
        ),
      if (widget.onCut != null)
        AppMenuItem(value: 'cut', label: tr.cut, icon: Icons.content_cut),
      AppMenuItem(
        value: 'paste',
        label: tr.paste,
        icon: Icons.content_paste,
        enabled: widget.canPaste,
      ),
      AppMenuItem(
        value: 'rel',
        label: tr.copyRelativePath,
        icon: Icons.content_copy_outlined,
      ),
      AppMenuItem(
        value: 'abs',
        label: tr.copyAbsolutePath,
        icon: Icons.content_copy,
      ),
    ],
  ).then((value) {
    switch (value) {
      case 'open':
        widget.onDoubleTap?.call();
      case 'diff':
        widget.onShowDiff?.call();
      case 'openwith':
      case 'reveal':
        widget.onOpenWith?.call();
      case 'open-window':
        widget.onOpenInWindow?.call();
      case 'layout':
        widget.onOpenLayout?.call();
      case 'as-source':
        widget.onOpenAsSource?.call();
      case 'newfile':
        widget.onNewFile?.call();
      case 'newfolder':
        widget.onNewFolder?.call();
      case 'terminal':
        widget.onCreateInFolder?.call(widget.path);
      case final String v when v.startsWith('agent:'):
        widget.onCreateInFolder?.call(
          widget.path,
          command: v.substring('agent:'.length),
        );
      case 'rename':
        widget.onStartRename?.call();
      case 'delete':
        widget.onDelete?.call();
      case 'copy':
        widget.onCopy?.call();
      case 'cut':
        widget.onCut?.call();
      case 'paste':
        widget.onPaste?.call();
      case 'rel':
        TextClipboardService.instance.write(
          _relativeOf(widget),
          operation: 'file_tree_panel',
        );
      case 'abs':
        TextClipboardService.instance.write(
          widget.path,
          operation: 'file_tree_panel',
        );
    }
  });
}

class _Row extends StatefulWidget {
  const _Row({
    required this.depth,
    required this.isFolder,
    required this.name,
    required this.path,
    required this.rootPath,
    this.gitStatus,
    this.expanded = false,
    this.selected = false,
    this.renaming = false,
    this.onTap,
    this.onDoubleTap,
    this.onOpenWith,
    this.onOpenInWindow,
    this.onOpenLayout,
    this.onOpenAsSource,
    this.onCreateInFolder,
    this.agentLaunchers = const [],
    this.onNewFile,
    this.onNewFolder,
    this.onStartRename,
    this.onCommitRename,
    this.onCancelRename,
    this.onDelete,
    this.onShowDiff,
    this.onCopy,
    this.onCut,
    this.onPaste,
    this.canPaste = false,
  });

  final int depth;
  final bool isFolder;
  final String name;
  final String path;
  final String rootPath;

  final GitFileStatus? gitStatus;
  final bool expanded;
  final bool selected;
  final bool renaming;

  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;

  /// "Open with" (arquivo) / "Open in Finder" (pasta).
  final VoidCallback? onOpenWith;
  final VoidCallback? onOpenInWindow;

  /// "Open layout" (só arquivos `.ckp`). `null` = item não aparece.
  final VoidCallback? onOpenLayout;
  final VoidCallback? onOpenAsSource;

  /// Só pastas: abrir terminal nela (caminho ABSOLUTO); [command] = agente.
  final void Function(String absolutePath, {String? command})? onCreateInFolder;

  /// Só pastas: agentes instalados ("Open in X").
  final List<TreeAgentLauncher> agentLaunchers;

  /// Só pastas: iniciar criação inline de arquivo/pasta dentro dela.
  final VoidCallback? onNewFile;
  final VoidCallback? onNewFolder;

  final VoidCallback? onStartRename;
  final Future<String?> Function(String name)? onCommitRename;
  final VoidCallback? onCancelRename;
  final VoidCallback? onDelete;

  /// "Show git diff" (só arquivos). `null` em pastas.
  final VoidCallback? onShowDiff;

  /// Copiar / recortar este item pro clipboard interno da árvore.
  final VoidCallback? onCopy;
  final VoidCallback? onCut;

  /// Colar o clipboard tendo este item como âncora (pasta → dentro dela;
  /// arquivo → na pasta-mãe). `null` desabilita o item.
  final VoidCallback? onPaste;

  /// Há algo no clipboard — habilita o item "Paste" no menu.
  final bool canPaste;

  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  DateTime? _lastTap;

  void _handleTap() {
    if (widget.onDoubleTap == null) {
      widget.onTap?.call();
      return;
    }
    final now = DateTime.now();
    if (_lastTap != null && now.difference(_lastTap!).inMilliseconds < 350) {
      _lastTap = null;
      widget.onDoubleTap!();
    } else {
      _lastTap = now;
      widget.onTap?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final Widget label = widget.renaming
        ? _NameField(
            initial: widget.name,
            // Arquivos: pré-seleciona o nome sem extensão (estilo VSCode).
            selectBasename: !widget.isFolder,
            onSubmit: (name) async {
              final renameFailed = context.t.cockpit.fileTreePanel.renameFailed;
              return await widget.onCommitRename?.call(name) ?? renameFailed;
            },
            onCancel: () => widget.onCancelRename?.call(),
          )
        : Text(
            widget.name,
            overflow: TextOverflow.ellipsis,
            style: context.typo.body.copyWith(
              fontSize: 13,
              color:
                  _gitColor(colors, widget.gitStatus) ??
                  (widget.selected ? colors.text : colors.text2),
            ),
          );

    final row = HoverTap(
      color: widget.selected ? colors.panel2 : Colors.transparent,
      hoverColor: colors.panel,
      borderRadius: BorderRadius.circular(5),
      onTap: widget.renaming ? null : _handleTap,
      padding: EdgeInsets.only(left: 6 + widget.depth * 14.0, right: 6),
      child: SizedBox(
        // Em rename a linha cresce (campo + erro); fora dela, altura fixa.
        height: widget.renaming ? null : 26,
        child: Row(
          children: [
            SizedBox(
              width: 14,
              child: widget.isFolder
                  ? Icon(
                      widget.expanded
                          ? Icons.keyboard_arrow_down
                          : Icons.chevron_right,
                      size: 15,
                      color: colors.text4,
                    )
                  : null,
            ),
            const SizedBox(width: 2),
            widget.isFolder
                ? FileTypeIcon.folder(
                    widget.name,
                    open: widget.expanded,
                    size: 16,
                  )
                : FileTypeIcon.file(widget.name, size: 16),
            const SizedBox(width: 7),
            Expanded(child: label),
          ],
        ),
      ),
    );

    // Em rename o gesto secundário/seleção fica desligado (o campo manda).
    return ContextMenuGesture(
      enabled: !widget.renaming,
      // A linha usa LongPressDraggable no mobile (arrastar arquivo pra outro
      // painel): o toque longo já está ocupado ali.
      longPressOnMobile: false,
      onMenu: (pos) => _showNodeMenu(context, pos, widget),
      child: row,
    );
  }
}

/// Linha-input de **criação** inline: ícone (arquivo/pasta) + campo de nome,
/// indentado como uma linha normal naquela profundidade.
class _InlineEntry extends StatelessWidget {
  const _InlineEntry({
    super.key,
    required this.depth,
    required this.isFolder,
    required this.onSubmit,
    required this.onCancel,
  });

  final int depth;
  final bool isFolder;
  final Future<String?> Function(String name) onSubmit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 6 + depth * 14.0, right: 6),
      child: Row(
        children: [
          const SizedBox(width: 14), // alinha com o chevron das pastas
          const SizedBox(width: 2),
          isFolder
              ? FileTypeIcon.folder('new', open: false, size: 16)
              : FileTypeIcon.file('new file', size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: _NameField(
              initial: '',
              selectBasename: false,
              onSubmit: onSubmit,
              onCancel: onCancel,
            ),
          ),
        ],
      ),
    );
  }
}

/// Campo de nome compartilhado por criar/renomear: autofoco, Enter confirma,
/// Esc/clique-fora cancela. Erro de validação aparece como linha vermelha abaixo
/// (mantendo o foco pra correção).
class _NameField extends StatefulWidget {
  const _NameField({
    required this.initial,
    required this.selectBasename,
    required this.onSubmit,
    required this.onCancel,
  });

  final String initial;

  /// Pré-seleciona só o nome sem extensão (útil em rename de arquivo).
  final bool selectBasename;

  /// Devolve mensagem de erro (mantém editando) ou `null` no sucesso.
  final Future<String?> Function(String name) onSubmit;
  final VoidCallback onCancel;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final TextEditingController _ctrl;
  final FocusNode _focus = FocusNode();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initial);
    final dot = widget.initial.lastIndexOf('.');
    final end = (widget.selectBasename && dot > 0)
        ? dot
        : widget.initial.length;
    _ctrl.selection = TextSelection(baseOffset: 0, extentOffset: end);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final name = _ctrl.text.trim();
    if (name.isEmpty) {
      widget.onCancel();
      return;
    }
    setState(() => _busy = true);
    final err = await widget.onSubmit(name);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): widget.onCancel,
          },
          child: SizedBox(
            height: 22,
            child: TextField(
              controller: _ctrl,
              focusNode: _focus,
              style: typo.body.copyWith(fontSize: 13, color: colors.text),
              border: Border.all(color: colors.accent),
              borderRadius: BorderRadius.circular(4),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              onSubmitted: (_) => _submit(),
              onTapOutside: (_) => widget.onCancel(),
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 2, left: 2),
            child: Text(
              _error!,
              style: typo.label.copyWith(fontSize: 11, color: colors.error),
            ),
          ),
      ],
    );
  }
}

/// Um arquivo modificado, já quebrado em nome + diretório relativo (pra lista
/// plana do modo Source Control).
class _ChangedFile {
  const _ChangedFile({
    required this.absPath,
    required this.name,
    required this.dir,
  });
  final String absPath;
  final String name;

  /// Diretório relativo à raiz (sem barra final), vazio quando na raiz.
  final String dir;
}

/// Lista **plana** do modo Source Control (estilo VSCode): cada arquivo
/// modificado numa linha, com o nome + o diretório relativo esmaecido ao lado
/// (ex.: `main.dart  lib/app`). Clique abre o diff — só leitura.
class _ChangedTree extends StatelessWidget {
  const _ChangedTree({
    required this.rootPath,
    required this.roots,
    required this.onFileContextMenu,
    required this.onStageToggle,
    required this.onStageAll,
    required this.onDiscard,
    required this.onDiscardAll,
    required this.isFolderExpanded,
    required this.onFolderExpansionChanged,
    required this.stagedPaths,
    required this.unstagedPaths,
    required this.gitStatusOf,
    required this.selectedPath,
    required this.onOpenDiff,
    required this.onTapDiff,
    required this.onOpenFile,
    required this.viewAsTree,
    required this.onToggleViewMode,
  });

  final String rootPath;

  /// Roots do workspace (2+ = seções por root; senão fluxo plano).
  final List<WorkspaceRoot> roots;

  /// Botão-direito num arquivo → menu (stage/unstage/discard).
  final void Function(String absPath, Offset pos, {required bool staged})
  onFileContextMenu;
  final Future<void> Function(String absPath, bool staged) onStageToggle;
  final Future<void> Function(List<String> paths, bool staged) onStageAll;
  final Future<void> Function(String absPath) onDiscard;
  final Future<void> Function(List<String> paths) onDiscardAll;
  final bool Function(String path, bool staged) isFolderExpanded;
  final void Function(String path, bool staged, bool expanded)
  onFolderExpansionChanged;
  final List<String> stagedPaths;
  final List<String> unstagedPaths;
  final GitFileStatus? Function(String absolutePath) gitStatusOf;
  final String? selectedPath;
  final ValueChanged<String> onOpenDiff;
  final ValueChanged<String> onTapDiff;
  final ValueChanged<String> onOpenFile;
  final bool viewAsTree;
  final VoidCallback onToggleViewMode;

  @override
  Widget build(BuildContext context) {
    if (stagedPaths.isEmpty && unstagedPaths.isEmpty) {
      return Center(
        child: Text(
          context.t.cockpit.fileTreePanel.noChanges,
          style: context.typo.label.copyWith(color: context.colors.text3),
        ),
      );
    }

    // Multi-root: agrega as mudanças de todas as roots, **seccionadas por
    // root** — cabeçalho (nome + branch + contagem) e, dentro, a mesma
    // visualização (lista/hierarquia) com paths relativos à root. Roots
    // limpas não têm seção. Single-root cai no fluxo plano (sem cabeçalho).
    if (roots.length > 1) {
      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final root in roots) ...[
              ..._rootSection(
                context,
                root,
                _filesUnder(root.path, stagedPaths),
                true,
              ),
              ..._rootSection(
                context,
                root,
                _filesUnder(root.path, unstagedPaths),
                false,
              ),
            ],
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _changeSection(context, _filesUnder(rootPath, stagedPaths), true),
          _changeSection(context, _filesUnder(rootPath, unstagedPaths), false),
        ],
      ),
    );
  }

  /// Mudanças sob [base], com paths relativos a ela, ordenadas por pasta.
  List<_ChangedFile> _filesUnder(String base, List<String> paths) {
    final normalized = base.endsWith('/') ? base : '$base/';
    final files = <_ChangedFile>[];
    for (final abs in paths) {
      if (!abs.startsWith(normalized)) continue;
      final rel = abs.substring(normalized.length);
      final slash = rel.lastIndexOf('/');
      files.add(
        _ChangedFile(
          absPath: abs,
          name: slash >= 0 ? rel.substring(slash + 1) : rel,
          dir: slash >= 0 ? rel.substring(0, slash) : '',
        ),
      );
    }
    // Ordena pelo caminho relativo completo (agrupa por pasta, estável).
    files.sort((a, b) {
      final ap = a.dir.isEmpty ? a.name : '${a.dir}/${a.name}';
      final bp = b.dir.isEmpty ? b.name : '${b.dir}/${b.name}';
      return ap.toLowerCase().compareTo(bp.toLowerCase());
    });
    return files;
  }

  Widget _changeSection(
    BuildContext context,
    List<_ChangedFile> files,
    bool staged,
  ) {
    if (files.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, right: 2, top: 4, bottom: 4),
          child: Row(
            children: [
              Text(
                staged
                    ? context.t.cockpit.fileTreePanel.stagedChangesHeader(
                        count: files.length,
                      )
                    : context.t.cockpit.fileTreePanel.changesHeader(
                        count: files.length,
                      ),
                style: context.typo.label.copyWith(color: context.colors.text3),
              ),
              const Spacer(),
              _PanelHeaderAction(
                key: ValueKey(
                  staged
                      ? 'source-control-view-toggle-staged'
                      : 'source-control-view-toggle',
                ),
                icon: viewAsTree
                    ? Icons.view_list_outlined
                    : Icons.account_tree_outlined,
                tooltip: viewAsTree
                    ? context.t.cockpit.fileTreePanel.viewAsList
                    : context.t.cockpit.fileTreePanel.viewAsTree,
                onTap: onToggleViewMode,
              ),
              AppTooltip(
                message: context.t.cockpit.fileTreePanel.discardAllChanges,
                child: HoverTap(
                  key: ValueKey(
                    staged ? 'discard-all-staged' : 'discard-all-changes',
                  ),
                  onTap: () =>
                      onDiscardAll(files.map((file) => file.absPath).toList()),
                  borderRadius: BorderRadius.circular(4),
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    Icons.undo,
                    size: 15,
                    color: context.colors.text3,
                  ),
                ),
              ),
              AppTooltip(
                message: staged
                    ? context.t.cockpit.fileTreePanel.unstageAllChanges
                    : context.t.cockpit.fileTreePanel.stageAllChanges,
                child: HoverTap(
                  key: ValueKey(
                    staged ? 'unstage-all-changes' : 'stage-all-changes',
                  ),
                  onTap: () => onStageAll(
                    files.map((file) => file.absPath).toList(),
                    staged,
                  ),
                  borderRadius: BorderRadius.circular(4),
                  padding: const EdgeInsets.all(3),
                  child: Icon(
                    staged ? Icons.remove : Icons.add,
                    size: 15,
                    color: context.colors.text3,
                  ),
                ),
              ),
            ],
          ),
        ),
        viewAsTree
            ? _buildTree(files, staged)
            : Column(children: _buildRows(context, files, staged)),
      ],
    );
  }

  Widget _buildTree(List<_ChangedFile> files, bool staged) {
    final root = _ChangedDirectory('');
    for (final file in files) {
      root.add(file);
    }
    final first = files.first;
    final relative = first.dir.isEmpty
        ? first.name
        : '${first.dir}/${first.name}';
    final rootPath = first.absPath
        .substring(0, first.absPath.length - relative.length)
        .replaceFirst(RegExp(r'/$'), '');
    return _ChangedDirectoryView(
      directory: root,
      path: rootPath,
      gitStatusOf: (path) => staged ? GitFileStatus.staged : gitStatusOf(path),
      selectedPath: selectedPath,
      onOpenDiff: onOpenDiff,
      onTapDiff: onTapDiff,
      onOpenFile: onOpenFile,
      onFileContextMenu: (path, pos) =>
          onFileContextMenu(path, pos, staged: staged),
      onStageToggle: (path) => onStageToggle(path, staged),
      onStageAll: (paths) => onStageAll(paths, staged),
      onDiscard: onDiscard,
      onDiscardAll: onDiscardAll,
      isExpanded: (path) => isFolderExpanded(path, staged),
      onExpansionChanged: (path, expanded) =>
          onFolderExpansionChanged(path, staged, expanded),
      staged: staged,
    );
  }

  List<Widget> _buildRows(
    BuildContext context,
    List<_ChangedFile> files,
    bool staged,
  ) {
    final tr = context.t.cockpit.fileTreePanel;
    return [
      for (final f in files)
        _ChangedRow(
          file: f,
          gitStatus: staged ? GitFileStatus.staged : gitStatusOf(f.absPath),
          selected: f.absPath == selectedPath,
          onTap: () => onTapDiff(f.absPath),
          onDoubleTap: () => onOpenDiff(f.absPath),
          onOpenFileTap: () => onOpenFile(f.absPath),
          onSecondaryTap: (pos) =>
              onFileContextMenu(f.absPath, pos, staged: staged),
          onTrailingTap: () => onStageToggle(f.absPath, staged),
          onDiscardTap: () => onDiscard(f.absPath),
          trailingTooltip: staged ? tr.unstage : tr.stageChanges,
          trailingIcon: staged ? Icons.remove : Icons.add,
        ),
    ];
  }

  /// Seção de uma root no modo multi-root. Root limpa = sem seção.
  List<Widget> _rootSection(
    BuildContext context,
    WorkspaceRoot root,
    List<_ChangedFile> files,
    bool staged,
  ) {
    if (files.isEmpty) return const [];
    return [
      _ScRootSection(
        root: root,
        // O corpo respeita o toggle lista/hierarquia vigente.
        body: _changeSection(context, files, staged),
      ),
    ];
  }
}

/// Seção **colapsável** de uma root no Source Control multi-root: cabeçalho
/// (seta + nome inteiro + branch truncável) e o corpo (lista/hierarquia).
/// O nome da root nunca trunca — quem cede espaço é a branch.
class _ScRootSection extends StatefulWidget {
  const _ScRootSection({required this.root, required this.body});

  final WorkspaceRoot root;
  final Widget body;

  @override
  State<_ScRootSection> createState() => _ScRootSectionState();
}

class _ScRootSectionState extends State<_ScRootSection> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final root = widget.root;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HoverTap(
          hoverColor: colors.panel,
          borderRadius: BorderRadius.circular(5),
          onTap: () => setState(() => _expanded = !_expanded),
          padding: const EdgeInsets.only(left: 2, right: 6),
          child: SizedBox(
            height: 26,
            child: Row(
              children: [
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_down
                      : Icons.keyboard_arrow_right,
                  size: 15,
                  color: colors.text3,
                ),
                const SizedBox(width: 2),
                Text(
                  root.name,
                  style: typo.body.copyWith(
                    fontSize: 12.5,
                    color: colors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (root.git != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.call_split, size: 10, color: colors.warn),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      root.git!.branch,
                      overflow: TextOverflow.ellipsis,
                      style: typo.mono.copyWith(
                        fontSize: 10,
                        color: colors.warn,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (_expanded) widget.body,
        const SizedBox(height: 6),
      ],
    );
  }
}

/// Nó em memória da visualização hierárquica de mudanças.
class _ChangedDirectory {
  _ChangedDirectory(this.name);

  final String name;
  final Map<String, _ChangedDirectory> directories =
      <String, _ChangedDirectory>{};
  final List<_ChangedFile> files = <_ChangedFile>[];

  List<String> get descendantPaths => [
    for (final file in files) file.absPath,
    for (final directory in directories.values) ...directory.descendantPaths,
  ];

  void add(_ChangedFile file) {
    var current = this;
    for (final part in file.dir.split('/').where((part) => part.isNotEmpty)) {
      current = current.directories.putIfAbsent(
        part,
        () => _ChangedDirectory(part),
      );
    }
    current.files.add(file);
  }
}

/// Conteúdo de uma pasta da árvore de Source Control. A raiz não desenha linha;
/// subpastas começam expandidas para a troca de visualização revelar os arquivos.
class _ChangedDirectoryView extends StatefulWidget {
  const _ChangedDirectoryView({
    super.key,
    required this.directory,
    required this.path,
    required this.gitStatusOf,
    required this.selectedPath,
    required this.onOpenDiff,
    required this.onTapDiff,
    required this.onOpenFile,
    required this.onFileContextMenu,
    required this.onStageToggle,
    required this.onStageAll,
    required this.onDiscard,
    required this.onDiscardAll,
    required this.isExpanded,
    required this.onExpansionChanged,
    required this.staged,
    this.depth = 0,
    this.isRoot = true,
  });

  final _ChangedDirectory directory;
  final String path;
  final GitFileStatus? Function(String absolutePath) gitStatusOf;
  final String? selectedPath;
  final ValueChanged<String> onOpenDiff;
  final ValueChanged<String> onTapDiff;
  final ValueChanged<String> onOpenFile;
  final void Function(String absPath, Offset pos) onFileContextMenu;
  final Future<void> Function(String absPath) onStageToggle;
  final Future<void> Function(List<String> paths) onStageAll;
  final Future<void> Function(String absPath) onDiscard;
  final Future<void> Function(List<String> paths) onDiscardAll;
  final bool Function(String path) isExpanded;
  final void Function(String path, bool expanded) onExpansionChanged;
  final bool staged;
  final int depth;
  final bool isRoot;

  @override
  State<_ChangedDirectoryView> createState() => _ChangedDirectoryViewState();
}

class _ChangedDirectoryViewState extends State<_ChangedDirectoryView> {
  bool _hovered = false;

  bool get _expanded => widget.isExpanded(widget.path);

  Widget _folderRow(BuildContext context) {
    final colors = context.colors;
    final paths = widget.directory.descendantPaths;
    final actionKey = widget.path;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: HoverTap(
        key: ValueKey('source-control-folder:$actionKey'),
        hoverColor: colors.panel,
        borderRadius: BorderRadius.circular(5),
        onTap: () => widget.onExpansionChanged(widget.path, !_expanded),
        padding: EdgeInsets.only(left: 6 + widget.depth * 14, right: 6),
        child: SizedBox(
          height: 26,
          child: Stack(
            children: [
              Positioned.fill(
                right: _hovered ? 54 : 0,
                child: Row(
                  children: [
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_down
                          : Icons.keyboard_arrow_right,
                      size: 15,
                      color: colors.text3,
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      _expanded
                          ? Icons.folder_open_outlined
                          : Icons.folder_outlined,
                      size: 16,
                      color: colors.text3,
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        widget.directory.name,
                        overflow: TextOverflow.ellipsis,
                        style: context.typo.body.copyWith(
                          fontSize: 13,
                          color: colors.text2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_hovered) ...[
                Positioned(
                  right: 27,
                  top: 1,
                  bottom: 1,
                  child: AppTooltip(
                    message:
                        context.t.cockpit.fileTreePanel.discardFolderChanges,
                    child: HoverTap(
                      key: ValueKey('discard-folder:$actionKey'),
                      onTap: () => widget.onDiscardAll(paths),
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.undo, size: 15, color: colors.text3),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 1,
                  bottom: 1,
                  child: AppTooltip(
                    message: widget.staged
                        ? context.t.cockpit.fileTreePanel.unstageFolderChanges
                        : context.t.cockpit.fileTreePanel.stageFolderChanges,
                    child: HoverTap(
                      key: ValueKey('toggle-stage-folder:$actionKey'),
                      onTap: () => widget.onStageAll(paths),
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        widget.staged ? Icons.remove : Icons.add,
                        size: 15,
                        color: colors.text3,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final directories = widget.directory.directories.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final files = widget.directory.files.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.isRoot) _folderRow(context),
        if (widget.isRoot || _expanded) ...[
          for (final directory in directories)
            _ChangedDirectoryView(
              key: ValueKey('${widget.path}/${directory.name}'),
              directory: directory,
              path: '${widget.path}/${directory.name}',
              gitStatusOf: widget.gitStatusOf,
              selectedPath: widget.selectedPath,
              onOpenDiff: widget.onOpenDiff,
              onTapDiff: widget.onTapDiff,
              onOpenFile: widget.onOpenFile,
              onFileContextMenu: widget.onFileContextMenu,
              onStageToggle: widget.onStageToggle,
              onStageAll: widget.onStageAll,
              onDiscard: widget.onDiscard,
              onDiscardAll: widget.onDiscardAll,
              isExpanded: widget.isExpanded,
              onExpansionChanged: widget.onExpansionChanged,
              staged: widget.staged,
              depth: widget.isRoot ? 0 : widget.depth + 1,
              isRoot: false,
            ),
          for (final file in files)
            _ChangedRow(
              key: ValueKey('source-control-file:${file.absPath}'),
              file: file,
              gitStatus: widget.gitStatusOf(file.absPath),
              selected: file.absPath == widget.selectedPath,
              depth: widget.isRoot ? 0 : widget.depth + 1,
              showDirectory: false,
              onTap: () => widget.onTapDiff(file.absPath),
              onDoubleTap: () => widget.onOpenDiff(file.absPath),
              onOpenFileTap: () => widget.onOpenFile(file.absPath),
              onSecondaryTap: (pos) =>
                  widget.onFileContextMenu(file.absPath, pos),
              onTrailingTap: () => widget.onStageToggle(file.absPath),
              onDiscardTap: () => widget.onDiscard(file.absPath),
              trailingTooltip: widget.staged
                  ? context.t.cockpit.fileTreePanel.unstage
                  : context.t.cockpit.fileTreePanel.stageChanges,
              trailingIcon: widget.staged ? Icons.remove : Icons.add,
            ),
        ],
      ],
    );
  }
}

/// Uma linha da lista de source control. Clique = diff; botão-direito =
/// menu de contexto (View Diff / Unstage / Discard).
class _ChangedRow extends StatefulWidget {
  const _ChangedRow({
    super.key,
    required this.file,
    required this.gitStatus,
    required this.selected,
    required this.onTap,
    required this.onDoubleTap,
    this.onOpenFileTap,
    this.onSecondaryTap,
    this.onTrailingTap,
    this.onDiscardTap,
    this.trailingTooltip,
    this.trailingIcon,
    this.depth = 0,
    this.showDirectory = true,
  });

  final _ChangedFile file;
  final GitFileStatus? gitStatus;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onOpenFileTap;

  /// Botão-direito (posição global do clique) → menu de contexto.
  final void Function(Offset globalPos)? onSecondaryTap;
  final VoidCallback? onTrailingTap;
  final VoidCallback? onDiscardTap;
  final String? trailingTooltip;
  final IconData? trailingIcon;
  final int depth;
  final bool showDirectory;

  @override
  State<_ChangedRow> createState() => _ChangedRowState();
}

class _ChangedRowState extends State<_ChangedRow> {
  DateTime? _lastTap;
  bool _hovered = false;

  void _handleTap() {
    if (widget.onDoubleTap == null) {
      widget.onTap?.call();
      return;
    }
    final now = DateTime.now();
    if (_lastTap != null && now.difference(_lastTap!).inMilliseconds < 350) {
      _lastTap = null;
      widget.onDoubleTap!();
    } else {
      _lastTap = now;
      widget.onTap?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final file = widget.file;
    final nameColor =
        _gitColor(colors, widget.gitStatus) ??
        (widget.selected ? colors.text : colors.text2);
    final actionWidth = _hovered
        ? (widget.onTrailingTap == null ? 0.0 : 27.0) +
              (widget.onDiscardTap == null ? 0.0 : 27.0) +
              (widget.onOpenFileTap == null ? 0.0 : 27.0)
        : 0.0;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: ContextMenuGesture(
        enabled: widget.onSecondaryTap != null,
        longPressOnMobile: false, // idem: o long-press é o drag do arquivo
        onMenu: (pos) => widget.onSecondaryTap?.call(pos),
        child: HoverTap(
          color: widget.selected ? colors.panel2 : Colors.transparent,
          hoverColor: colors.panel,
          borderRadius: BorderRadius.circular(5),
          onTap: _handleTap,
          padding: EdgeInsets.only(left: 6 + widget.depth * 14, right: 6),
          child: SizedBox(
            height: 26,
            child: Stack(
              children: [
                Positioned.fill(
                  right: actionWidth,
                  child: Row(
                    children: [
                      FileTypeIcon.file(file.name, size: 16),
                      const SizedBox(width: 7),
                      // Nome do arquivo (não encolhe) + diretório esmaecido (trunca).
                      Flexible(
                        child: Text(
                          file.name,
                          overflow: TextOverflow.ellipsis,
                          style: typo.body.copyWith(
                            fontSize: 13,
                            color: nameColor,
                            // Deletado = riscado (strikethrough), além da cor.
                            decoration:
                                widget.gitStatus == GitFileStatus.deleted
                                ? TextDecoration.lineThrough
                                : null,
                            decorationColor: nameColor,
                          ),
                        ),
                      ),
                      if (widget.showDirectory && file.dir.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            file.dir,
                            overflow: TextOverflow.ellipsis,
                            style: typo.label.copyWith(
                              fontSize: 11,
                              color: colors.text4,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Ações posicionadas: a distância da borda não muda quando a
                // largura do painel muda.
                if (_hovered && widget.onOpenFileTap != null)
                  Positioned(
                    right:
                        (widget.onTrailingTap == null ? 0 : 27) +
                        (widget.onDiscardTap == null ? 0 : 27),
                    top: 1,
                    bottom: 1,
                    child: AppTooltip(
                      message: context.t.cockpit.fileTreePanel.open,
                      child: HoverTap(
                        onTap: widget.onOpenFileTap,
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.description_outlined,
                          size: 15,
                          color: colors.text3,
                        ),
                      ),
                    ),
                  ),
                if (_hovered && widget.onDiscardTap != null)
                  Positioned(
                    right: widget.onTrailingTap == null ? 0 : 27,
                    top: 1,
                    bottom: 1,
                    child: AppTooltip(
                      message: context.t.cockpit.fileTreePanel.discardChanges,
                      child: HoverTap(
                        onTap: widget.onDiscardTap,
                        padding: const EdgeInsets.all(4),
                        child: Icon(Icons.undo, size: 15, color: colors.text3),
                      ),
                    ),
                  ),
                if (_hovered && widget.onTrailingTap != null)
                  Positioned(
                    right: 0,
                    top: 1,
                    bottom: 1,
                    child: AppTooltip(
                      message:
                          widget.trailingTooltip ??
                          context.t.cockpit.fileTreePanel.stageChanges,
                      child: HoverTap(
                        onTap: widget.onTrailingTap,
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          widget.trailingIcon ?? Icons.add,
                          size: 15,
                          color: colors.text3,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cor do nome conforme o status git da linha.
Color? _gitColor(AppColors colors, GitFileStatus? status) {
  switch (status) {
    case null:
      return null;
    case GitFileStatus.ignored:
      return colors.text4;
    case GitFileStatus.modified:
      return colors.warn;
    case GitFileStatus.staged:
      return colors.gitStaged;
    case GitFileStatus.untracked:
      return colors.gitUntracked;
    case GitFileStatus.deleted:
      return colors.gitDeleted;
    case GitFileStatus.conflict:
      return colors.gitConflict;
  }
}

/// Cabeçalho de painel no padrão da aba Database: título em caps à esquerda e
/// ações contextuais à direita (Files e Source Control usam este).
class _PanelHeader extends StatelessWidget {
  const _PanelHeader({required this.title, this.actions = const []});
  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 4),
      child: Row(
        children: [
          Text(
            title,
            style: context.typo.label.copyWith(
              fontSize: 10,
              letterSpacing: 1.1,
              color: colors.text3,
            ),
          ),
          const Spacer(),
          ...actions,
        ],
      ),
    );
  }
}

/// Ação de [_PanelHeader]: ícone 14px com hover, no padrão do header Database.
class _PanelHeaderAction extends StatelessWidget {
  const _PanelHeaderAction({
    super.key,
    this.icon,
    required this.tooltip,
    required this.onTap,
    this.selected = false,
    this.mark,
  }) : assert(icon != null || mark != null);
  final IconData? icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool selected;

  /// Desenho no lugar do [icon], na mesma cor de ativo/inativo.
  final Widget Function(Color color)? mark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? colors.text : colors.text3;
    return AppTooltip(
      message: tooltip,
      child: HoverTap(
        onTap: onTap,
        padding: const EdgeInsets.all(3),
        child: mark?.call(color) ?? Icon(icon!, size: 14, color: color),
      ),
    );
  }
}

/// Logo do Visual Studio, na cor do header. O SVG original é roxo.
class _SolutionMark extends StatelessWidget {
  const _SolutionMark({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/file_icons/visualstudio.svg',
      width: 14,
      height: 14,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.selected = false,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  /// Toggle ativo → fundo realçado + ícone em cor primária.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // AppTooltip (não o Tooltip do shadcn): posiciona certo sob o zoom do app.
    return AppTooltip(
      message: tooltip,
      child: HoverTap(
        color: selected ? colors.panel2 : Colors.transparent,
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: SizedBox(
          width: 28,
          height: 28,
          child: Icon(
            icon,
            size: 16,
            color: selected ? colors.text : colors.text3,
          ),
        ),
      ),
    );
  }
}

/// Chip que segue o cursor ao arrastar um arquivo do painel pro input.
/// Torna um nó da árvore arrastável (mover pra outra pasta / citar no
/// composer). No DESKTOP o mouse precisa se deslocar; no MOBILE só após long-press,
/// pra um swipe de scroll por toque não virar drag-drop (plano 60, Wave B1).
class _NodeDraggable extends StatelessWidget {
  const _NodeDraggable({
    required this.path,
    required this.name,
    required this.child,
  });

  final String path;
  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (isMobilePlatform) {
      return LongPressDraggable<String>(
        data: path,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: _FileChip(name: name),
        child: child,
      );
    }
    return _MouseThresholdDraggable(
      data: path,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      feedback: _FileChip(name: name),
      child: child,
    );
  }
}

/// O limiar padrão do Flutter para mouse é só 1 pixel lógico. Uma pequena
/// tremida ao clicar não deve ganhar a arena do tap e virar uma movimentação.
/// Mantém o Draggable (feedback, alvos e payload) e os demais dispositivos;
/// não exige espera por tempo nem acumula distância de movimentos de ida/volta.
class _MouseThresholdDraggable extends Draggable<String> {
  const _MouseThresholdDraggable({
    required super.data,
    required super.dragAnchorStrategy,
    required super.feedback,
    required super.child,
  });

  @override
  ImmediateMultiDragGestureRecognizer createRecognizer(
    GestureMultiDragStartCallback onStart,
  ) => _MouseThresholdDragRecognizer()..onStart = onStart;
}

class _MouseThresholdDragRecognizer
    extends ImmediateMultiDragGestureRecognizer {
  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.mouse) {
      return super.createNewPointerState(event);
    }
    return _MouseThresholdPointerState(
      event.position,
      event.kind,
      gestureSettings,
    );
  }
}

class _MouseThresholdPointerState extends MultiDragPointerState {
  _MouseThresholdPointerState(
    super.initialPosition,
    super.kind,
    super.gestureSettings,
  );

  // Pixels lógicos: tolera jitter sem atrasar arrastes deliberados.
  static const double _dragThreshold = 8;

  @override
  void checkForResolutionAfterMove() {
    if (pendingDelta!.distance > _dragThreshold) {
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void accepted(GestureMultiDragStartCallback starter) {
    starter(initialPosition);
  }
}

class _FileChip extends StatelessWidget {
  const _FileChip({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: colors.panel2,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: colors.accent),
        boxShadow: [
          BoxShadow(color: colors.shadow, blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.alternate_email, size: 13, color: colors.accentText),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
              style: context.typo.body.copyWith(
                fontSize: 12.5,
                color: colors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Marcador de hit-test das linhas de PASTA pro drop nativo: o `DropTarget`
/// do painel só sabe a posição do cursor, então descobre a pasta-alvo
/// procurando este `MetaData` no caminho do hit-test.
class _FolderDropMeta {
  const _FolderDropMeta(this.path);
  final String path;
}
