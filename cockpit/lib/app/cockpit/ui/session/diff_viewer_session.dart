import 'package:cockpit/app/cockpit/domain/entities/file_diff.dart';
import 'package:cockpit/app/cockpit/domain/contracts/git_diff_reader.dart';
import 'package:cockpit/app/cockpit/ui/session/pane_item.dart';
import 'package:path/path.dart' as p;

enum DiffViewMode { sideBySide, inline, modifiedContent }

const kDiffViewModeKey = 'diffViewMode';

DiffViewMode diffViewModeOf(Map<String, dynamic>? layout) =>
    layout?[kDiffViewModeKey] == DiffViewMode.inline.name
    ? DiffViewMode.inline
    : DiffViewMode.sideBySide;

/// Diff de trabalho editável ou comparação histórica somente para leitura.
class DiffViewerSession extends PaneItem {
  DiffViewerSession({
    required this.id,
    required this.projectId,
    required this.path,
    required this.diff,
    this.commitHash,
    this.repoRoot,
    this.previousRelativePath,
    this.isPreview = false,
    this.viewMode = DiffViewMode.sideBySide,
    this.onViewModeSelected,
  });

  @override
  final String id;
  @override
  final String projectId;

  /// Caminho absoluto do arquivo comparado. **Mutável** pra reutilizar a aba de
  /// preview (a VM re-lê o diff e reatribui).
  String path;

  /// O diff parseado — **mutável** (preview reuse).
  FileDiff diff;

  /// `null` para mudancas no working tree; hash para um diff historico.
  String? commitHash;

  /// Raiz da worktree do diff historico - necessaria para restaura-lo fielmente.
  String? repoRoot;

  /// Caminho anterior de um rename/copy, relativo a [repoRoot].
  String? previousRelativePath;

  // `package:path`, não corte no `/`: no Windows o path pode vir com `\`.
  @override
  String get title => '${p.basename(path)} (diff)';

  @override
  String get workingDirectory => p.dirname(path);

  /// `true` se é aba de preview (sobrescrita ao abrir outro diff; duplo-clique
  /// fixa).
  bool isPreview;

  bool dirty = false;
  Future<bool> Function()? saveDraft;
  void markDirty(bool value) {
    if (_disposed || dirty == value) return;
    dirty = value;
    if (value) isPreview = false;
    notifyListeners();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  DiffViewMode viewMode;
  final void Function(String projectId, DiffViewMode mode)? onViewModeSelected;
  String? modifiedContent;
  String? modifiedContentError;
  bool loadingModifiedContent = false;

  void setViewMode(DiffViewMode mode, {bool remember = true}) {
    if (_disposed) return;
    // Outra aba pode ter mudado a preferência desde a abertura desta.
    if (remember && mode != DiffViewMode.modifiedContent) {
      onViewModeSelected?.call(projectId, mode);
    }
    if (viewMode == mode) return;
    viewMode = mode;
    notifyListeners();
  }

  void replaceDiff(FileDiff nextDiff, String nextPath) {
    path = nextPath;
    diff = nextDiff;
    modifiedContent = null;
    modifiedContentError = null;
    loadingModifiedContent = false;
    notifyListeners();
  }

  void startModifiedContentLoad() {
    loadingModifiedContent = true;
    modifiedContentError = null;
    notifyListeners();
  }

  void completeModifiedContentLoad(FileDiff expectedDiff, String content) {
    if (_disposed || !identical(diff, expectedDiff)) return;
    modifiedContent = content;
    loadingModifiedContent = false;
    notifyListeners();
  }

  void failModifiedContentLoad(FileDiff expectedDiff, Object error) {
    if (_disposed || !identical(diff, expectedDiff)) return;
    modifiedContentError = error is GitContentException ? error.detail : '';
    loadingModifiedContent = false;
    notifyListeners();
  }

  Future<void> ensureModifiedContent(
    Future<String> Function(DiffViewerSession) load,
  ) async {
    if (_disposed ||
        viewMode != DiffViewMode.modifiedContent ||
        diff.kind == FileDiffKind.deleted ||
        diff.kind == FileDiffKind.binary ||
        diff.kind == FileDiffKind.error ||
        diff.kind == FileDiffKind.unchanged ||
        modifiedContent != null ||
        loadingModifiedContent) {
      return;
    }
    final expected = diff;
    startModifiedContentLoad();
    try {
      completeModifiedContentLoad(expected, await load(this));
    } catch (error) {
      failModifiedContentLoad(expected, error);
    }
  }

  void pin() {
    if (!isPreview) return;
    isPreview = false;
    notifyListeners();
  }
}
