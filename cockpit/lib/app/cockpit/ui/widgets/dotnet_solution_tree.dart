import 'package:cockpit/app/cockpit/domain/dotnet/dotnet_solution.dart';
import 'package:cockpit/app/cockpit/domain/dotnet/dotnet_solution_cache.dart';
import 'package:cockpit/app/cockpit/domain/entities/file_node.dart';
import 'package:cockpit/app/cockpit/domain/entities/git_file_status.dart';
import 'package:cockpit/app/cockpit/ui/widgets/git_status_style.dart';
import 'package:cockpit/app/core/ui/file_icons/file_icons.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/app/core/ui/widgets/context_menu_gesture.dart';
import 'package:cockpit/app/core/ui/widgets/hover_tap.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

typedef DotnetNodeMenu =
    void Function(
      BuildContext context,
      Offset position,
      String path,
      String name,
      bool isFolder,
    );

/// Árvore lógica da solução. A lista é virtualizada; pastas de projeto
/// carregam filhos do disco só quando expandidas.
class DotnetSolutionTree extends StatefulWidget {
  const DotnetSolutionTree({
    super.key,
    required this.snapshot,
    required this.gitStatusOf,
    required this.changedPaths,
    required this.onOpenDiff,
    required this.refreshToken,
    required this.collapseGen,
    required this.listChildren,
    required this.onOpenFile,
    this.selectedPath,
    this.onTapFile,
    this.onSelectFile,
    this.onNodeMenu,
  });

  final DotnetSolutionSnapshot snapshot;
  final GitFileStatus? Function(String path) gitStatusOf;
  final List<String> changedPaths;
  final ValueChanged<String> onOpenDiff;
  final int refreshToken;
  final int collapseGen;
  final String? selectedPath;
  final Future<List<FileNode>> Function(String path) listChildren;
  final ValueChanged<String> onOpenFile;
  final ValueChanged<String>? onTapFile;
  final ValueChanged<String>? onSelectFile;
  final DotnetNodeMenu? onNodeMenu;

  @override
  State<DotnetSolutionTree> createState() => _DotnetSolutionTreeState();
}

class _DotnetSolutionTreeState extends State<DotnetSolutionTree> {
  final Map<String, List<FileNode>> _disk = {};
  final _loading = <String, Object>{};
  final _stale = <String>{};
  Set<String> _changed = {};
  Set<String> _deleted = {};
  final _removedChildren = <String, Map<String, FileNode>>{};
  late int _seenCollapse = widget.collapseGen;
  DateTime? _lastTap;
  String? _lastId;

  DotnetSolutionCache get _cache => DotnetSolutionCache.instance;

  @override
  void initState() {
    super.initState();
    _seed();
    _syncGit();
  }

  @override
  void didUpdateWidget(DotnetSolutionTree oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.snapshot.path != widget.snapshot.path) {
      _disk.clear();
      _loading.clear();
      _stale.clear();
      _seed();
    }
    if (oldWidget.refreshToken != widget.refreshToken) {
      _loading.clear();
      _stale.addAll(_disk.keys);
    }
    if (widget.collapseGen != _seenCollapse) {
      _seenCollapse = widget.collapseGen;
      _cache.collapse(widget.snapshot.path);
    }
    if (oldWidget.selectedPath != widget.selectedPath) {
      _cache.setSelectedNode(widget.snapshot.path, null);
    }
    _syncGit();
  }

  void _seed() {
    final path = widget.snapshot.path;
    if (_cache.hasExpansion(path)) return;
    final ids = <String>{};
    void walk(DotnetNode node) {
      if (node.kind == DotnetNodeKind.solution ||
          node.kind == DotnetNodeKind.solutionFolder) {
        ids.add(node.id);
        for (final child in node.children) {
          walk(child);
        }
      }
    }

    walk(widget.snapshot.root);
    _cache.seedExpansion(path, ids);
  }

  // O Git também avisa sobre arquivos criados/renomeados fora do app.
  // Stage/unstage sem mudança de caminhos só precisa repintar as linhas.
  void _syncGit() {
    final changed = widget.changedPaths.toSet();
    final deleted = changed
        .where((path) => widget.gitStatusOf(path) == GitFileStatus.deleted)
        .toSet();
    for (final path in {
      ...changed.difference(_changed),
      ..._changed.difference(changed),
      ...deleted.difference(_deleted),
      ..._deleted.difference(deleted),
    }) {
      var dir = path;
      while (dir.lastIndexOf('/') > 0) {
        dir = dir.substring(0, dir.lastIndexOf('/'));
        if (_disk.containsKey(dir) || _loading.containsKey(dir)) {
          _loading.remove(dir);
          _stale.add(dir);
          break;
        }
      }
    }
    _changed = changed;
    if (deleted.length == _deleted.length && deleted.containsAll(_deleted)) {
      return;
    }
    _deleted = deleted;
    // Uma pasta inteira pode ter sumido do disco. Reconstrói apenas os
    // caminhos removidos, mesclando-os com a listagem real ao expandir.
    _removedChildren.clear();
    for (var path in deleted) {
      var folder = false;
      while (path.lastIndexOf('/') > 0) {
        final parent = path.substring(0, path.lastIndexOf('/'));
        final children = _removedChildren[parent] ??= {};
        if (children.containsKey(path)) break;
        children[path] = FileNode(
          name: _base(path),
          path: path,
          isDirectory: folder,
        );
        folder = true;
        path = parent;
      }
    }
  }

  // A própria montagem das linhas visita só as pastas abertas. Mantém a
  // listagem anterior durante a leitura para não encolher a área rolável.
  Iterable<FileNode> _children(String dir) {
    if ((!_disk.containsKey(dir) || _stale.contains(dir)) &&
        !_loading.containsKey(dir)) {
      final token = Object();
      _loading[dir] = token;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || _loading[dir] != token) return;
        List<FileNode> files;
        try {
          files = await widget.listChildren(dir);
        } on Object {
          files = _disk[dir] ?? const [];
        }
        if (!mounted || _loading[dir] != token) return;
        setState(() {
          _loading.remove(dir);
          _stale.remove(dir);
          _disk[dir] = files;
        });
      });
    }
    final files = _disk[dir] ?? const <FileNode>[];
    final removed = _removedChildren[dir];
    if (removed == null) return files;
    return {...removed, for (final file in files) file.path: file}.values;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _flatten(context);
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      itemExtent: 26,
      itemCount: rows.length,
      itemBuilder: (context, index) => _buildRow(context, rows[index]),
    );
  }

  List<_SolutionRow> _flatten(BuildContext context) {
    final tr = context.t;
    final rows = <_SolutionRow>[];
    final expanded = _cache.expansion(widget.snapshot.path);
    // Pastas virtuais e links podem apontar para fora do projeto. Agrega
    // também os nós fechados sem precisar listar seus diretórios no disco.
    final statuses = <DotnetNode, GitFileStatus?>{};
    GitFileStatus? collect(DotnetNode node) {
      final path = node.kind == DotnetNodeKind.solution
          ? widget.snapshot.path
          : node.path;
      var status = path == null ? null : widget.gitStatusOf(path);
      if (node.directory != null) {
        status = GitFileStatus.strongest(
          status,
          widget.gitStatusOf(node.directory!),
        );
      }
      for (final child in node.children) {
        final value = collect(child);
        if (value != null && value != GitFileStatus.ignored) {
          status = GitFileStatus.strongestForFolder(status, value);
        }
      }
      return statuses[node] = status;
    }

    collect(widget.snapshot.root);

    void addNode(DotnetNode node, int depth) {
      final open = expanded.contains(node.id);
      final expandable = _expandable(node);
      rows.add(
        _SolutionRow(
          id: node.id,
          status: statuses[node],
          depth: depth,
          kind: node.kind,
          label: node.name,
          suffix: _suffix(node, tr),
          expandable: expandable,
          expanded: open,
          openPath: node.path,
          menuPath: _menuPath(node),
          menuIsFolder: _menuIsFolder(node),
          menuName: node.name,
          fileName: _iconName(node),
        ),
      );
      if (!expandable || !open) return;
      final directory = node.directory;
      final taken = directory == null ? const <String>{} : _takenNames(node);
      final disk = <FileNode>[
        if (directory != null)
          for (final file in _children(directory))
            if (!_skipDisk(file.name, node) &&
                !taken.contains(file.name.toLowerCase()))
              file,
      ];
      final siblings =
          <_Sibling>[
            for (final child in node.children) _Sibling.logical(child),
            for (final file in disk) _Sibling.disk(file),
          ]..sort(
            (a, b) => compareSolutionNames(
              aIsFile: a.isFile,
              aName: a.name,
              bIsFile: b.isFile,
              bName: b.name,
            ),
          );
      for (final sibling in siblings) {
        final child = sibling.node;
        if (child != null) {
          addNode(child, depth + 1);
          continue;
        }
        _addDisk(sibling.file!, depth + 1, rows, expanded);
      }
    }

    addNode(widget.snapshot.root, 0);
    return rows;
  }

  void _addDisk(
    FileNode file,
    int depth,
    List<_SolutionRow> rows,
    Set<String> expanded,
  ) {
    if (_skipName(file.name)) return;
    if (file.isDirectory) {
      final id = 'disk:${file.path}';
      final open = expanded.contains(id);
      rows.add(
        _SolutionRow(
          id: id,
          status: widget.gitStatusOf(file.path),
          depth: depth,
          kind: DotnetNodeKind.folder,
          label: file.name,
          expandable: true,
          expanded: open,
          menuPath: file.path,
          menuIsFolder: true,
          menuName: file.name,
          fileName: file.name,
        ),
      );
      if (!open) return;
      final children = [..._children(file.path)]
        ..sort(
          (a, b) => compareSolutionNames(
            aIsFile: !a.isDirectory,
            aName: a.name,
            bIsFile: !b.isDirectory,
            bName: b.name,
          ),
        );
      for (final child in children) {
        _addDisk(child, depth + 1, rows, expanded);
      }
      return;
    }
    rows.add(
      _SolutionRow(
        id: 'disk:${file.path}',
        status: widget.gitStatusOf(file.path),
        depth: depth,
        kind: DotnetNodeKind.file,
        label: file.name,
        expandable: false,
        expanded: false,
        openPath: file.path,
        menuPath: file.path,
        menuName: file.name,
        fileName: file.name,
      ),
    );
  }

  Widget _buildRow(BuildContext context, _SolutionRow row) {
    final colors = context.colors;
    final selectedId = _cache.selectedNode(widget.snapshot.path);
    final selected = selectedId != null
        ? selectedId == row.id
        : row.openPath != null && row.openPath == widget.selectedPath;
    final icon = row.kind == DotnetNodeKind.folder || _groupFolder(row.kind)
        ? FileTypeIcon.folder(row.fileName ?? row.label, open: row.expanded)
        : FileTypeIcon.file(row.fileName ?? row.label);
    final line = HoverTap(
      color: selected ? colors.panel2 : Colors.transparent,
      hoverColor: colors.panel,
      borderRadius: BorderRadius.circular(5),
      onTap: () => _handleTap(row),
      padding: EdgeInsets.only(left: 6 + row.depth * 14.0, right: 6),
      child: SizedBox(
        height: 26,
        child: Row(
          children: [
            SizedBox(
              width: 14,
              child: row.expandable
                  ? Icon(
                      row.expanded
                          ? Icons.keyboard_arrow_down
                          : Icons.chevron_right,
                      size: 15,
                      color: colors.text4,
                    )
                  : null,
            ),
            const SizedBox(width: 2),
            icon,
            const SizedBox(width: 7),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      row.label,
                      overflow: TextOverflow.ellipsis,
                      style: gitStatusStyle(
                        context,
                        row.status,
                        selected: selected,
                      ),
                    ),
                  ),
                  if (row.suffix != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      row.suffix!,
                      overflow: TextOverflow.ellipsis,
                      style: context.typo.body.copyWith(
                        fontSize: 12,
                        color: colors.text4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final menuPath = row.menuPath;
    final onMenu = widget.onNodeMenu;
    if (menuPath == null || onMenu == null) return line;
    return ContextMenuGesture(
      longPressOnMobile: false,
      onMenu: (position) => onMenu(
        context,
        position,
        menuPath,
        row.menuName ?? row.label,
        row.menuIsFolder,
      ),
      child: line,
    );
  }

  void _handleTap(_SolutionRow row) {
    final path = widget.snapshot.path;
    final now = DateTime.now();
    final doubleTap =
        _lastId == row.id &&
        _lastTap != null &&
        now.difference(_lastTap!).inMilliseconds < 350;
    _lastTap = now;
    _lastId = row.id;
    if (row.expandable) {
      if (doubleTap &&
          row.openPath != null &&
          row.kind == DotnetNodeKind.project) {
        widget.onOpenFile(row.openPath!);
        return;
      }
      _cache.toggleExpanded(path, row.id);
      _cache.setSelectedNode(path, row.id);
      setState(() {});
      return;
    }
    final openPath = row.openPath;
    if (openPath == null) {
      _cache.setSelectedNode(path, row.id);
      setState(() {});
      return;
    }
    if (row.status == GitFileStatus.deleted) {
      _cache.setSelectedNode(path, null);
      widget.onSelectFile?.call(openPath);
      widget.onOpenDiff(openPath);
      return;
    }
    if (doubleTap) {
      widget.onOpenFile(openPath);
      return;
    }
    _cache.setSelectedNode(path, null);
    widget.onSelectFile?.call(openPath);
    widget.onTapFile?.call(openPath);
  }

  bool _expandable(DotnetNode node) => node.showsChevron;

  bool _groupFolder(DotnetNodeKind kind) {
    return kind == DotnetNodeKind.solution ||
        kind == DotnetNodeKind.solutionFolder;
  }

  String? _suffix(DotnetNode node, Translations tr) {
    if (node.projectCount <= 0) return null;
    if (node.kind != DotnetNodeKind.solution &&
        node.kind != DotnetNodeKind.solutionFolder) {
      return null;
    }
    return tr.cockpit.fileTreePanel.projectCount(n: node.projectCount);
  }

  String? _menuPath(DotnetNode node) {
    if (node.kind == DotnetNodeKind.project) return node.directory ?? node.path;
    if (node.kind == DotnetNodeKind.folder) return node.directory ?? node.path;
    if (node.kind == DotnetNodeKind.file) return node.path;
    return null;
  }

  bool _menuIsFolder(DotnetNode node) {
    if (node.kind == DotnetNodeKind.project) return node.directory != null;
    if (node.kind == DotnetNodeKind.folder) {
      return node.directory != null || node.path == null;
    }
    return false;
  }

  String _iconName(DotnetNode node) {
    final path = node.path;
    if (path != null && path.isNotEmpty) return _base(path);
    return node.name;
  }

  Set<String> _takenNames(DotnetNode node) {
    return {for (final child in node.children) child.name.toLowerCase()};
  }

  bool _skipDisk(String name, DotnetNode node) {
    if (_skipName(name)) return true;
    if (node.kind != DotnetNodeKind.project) return false;
    final path = node.path;
    if (path == null) return false;
    return name.toLowerCase() == _base(path).toLowerCase();
  }

  bool _skipName(String name) {
    final lower = name.toLowerCase();
    return lower == 'bin' || lower == 'obj';
  }
}

class _Sibling {
  const _Sibling.logical(this.node) : file = null;
  const _Sibling.disk(this.file) : node = null;

  final DotnetNode? node;
  final FileNode? file;

  bool get isFile =>
      node != null ? node!.kind == DotnetNodeKind.file : !file!.isDirectory;

  String get name => node?.name ?? file!.name;
}

class _SolutionRow {
  const _SolutionRow({
    required this.id,
    required this.depth,
    required this.status,
    required this.kind,
    required this.label,
    required this.expandable,
    required this.expanded,
    this.suffix,
    this.openPath,
    this.menuPath,
    this.menuIsFolder = false,
    this.menuName,
    this.fileName,
  });

  final String id;
  final int depth;
  final GitFileStatus? status;
  final DotnetNodeKind kind;
  final String label;
  final String? suffix;
  final bool expandable;
  final bool expanded;
  final String? openPath;
  final String? menuPath;
  final bool menuIsFolder;
  final String? menuName;
  final String? fileName;
}

String _base(String path) {
  final slash = path.lastIndexOf('/');
  if (slash < 0) return path;
  return path.substring(slash + 1);
}
