import 'dart:convert';

import 'package:cockpit/app/cockpit/domain/entities/cyq_document.dart';
import 'package:cockpit/app/cockpit/domain/entities/db_connection.dart';
import 'package:cockpit/app/cockpit/domain/entities/db_result.dart';
import 'package:cockpit/app/cockpit/domain/entities/file_view.dart';
import 'package:cockpit/app/cockpit/domain/entities/graph_result.dart';
import 'package:cockpit/app/cockpit/domain/services/neo4j_browse_service.dart';
import 'package:cockpit/app/cockpit/ui/db_error_message.dart';
import 'package:cockpit/app/cockpit/ui/session/file_viewer_session.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/cockpit_viewmodel.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/database_viewmodel.dart';
import 'package:cockpit/app/cockpit/ui/widgets/code_editor.dart';
import 'package:cockpit/app/cockpit/ui/widgets/db_engine_icon.dart';
import 'package:cockpit/app/cockpit/ui/widgets/neo4j_graph_view.dart';
import 'package:cockpit/app/core/ui/file_operation_error_message.dart';
import 'package:cockpit/app/core/ui/menu/editor_menu_bridge.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/app/core/ui/widgets/app_menu.dart';
import 'package:cockpit/app/core/ui/widgets/app_tooltip.dart';
import 'package:cockpit/app/core/ui/widgets/code_editing_controller.dart';
import 'package:cockpit/app/core/ui/widgets/code_highlight.dart';
import 'package:cockpit/app/core/ui/widgets/hover_tap.dart';
import 'package:cockpit/app/core/utils/text_clipboard.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_modular/flutter_modular.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Tab de um arquivo `.cyq` (Neo4j): editor Cypher em cima, grid (ou JSON)
/// embaixo, split arrastável — a mesma anatomia da `.dbq`. O arquivo persiste
/// conexão e parâmetros como frontmatter (`// db:` / `// params:`); o editor
/// mostra **só o Cypher**. Save externo (agente) re-executa automaticamente.
/// Roda pelo mesmo [Neo4jBrowseService] que o `cockpit cypher` usa.
class Neo4jQueryView extends StatefulWidget {
  const Neo4jQueryView({
    super.key,
    required this.session,
    required this.active,
    required this.focused,
    required this.workspaceRoot,
    required this.onSave,
  });

  final FileViewerSession session;
  final bool active;
  final bool focused;
  final String workspaceRoot;

  /// Grava o conteúdo completo (frontmatter + Cypher) no disco.
  final Future<bool> Function(String content) onSave;

  @override
  State<Neo4jQueryView> createState() => _Neo4jQueryViewState();
}

class _Neo4jQueryViewState extends State<Neo4jQueryView> {
  late final Neo4jTabState _view;
  late final CodeEditingController _cypher;
  late final CodeEditingController _params;
  final _focus = FocusNode();
  EditorMenuBridge? _menuBridge;

  /// Conteúdo do disco como o conhecemos (baseline de dirty/discard).
  late String _baseline;
  String? _connName;

  /// Ver `DbQueryView._lastLoading`: a chegada do conteúdo não é save externo.
  late bool _lastLoading;

  bool _running = false;
  bool _copied = false;

  static const _encoder = JsonEncoder.withIndent('  ');

  @override
  void initState() {
    super.initState();
    final vm = context.read<DatabaseViewModel>();
    _view = vm.neo4jStateFor(widget.session.id);
    _lastLoading = widget.session.loading;
    _baseline = _diskText();
    final doc = CyqDocument.parse(_baseline);
    _connName = doc.db;
    // Sem gramática Cypher no highlight — editor mono sem realce.
    _cypher = CodeEditingController(text: doc.cypher, language: 'cypher');
    _params = CodeEditingController(text: doc.params ?? '', language: 'json');
    if ((doc.params ?? '').isNotEmpty) _view.paramsOpen = true;
    _cypher.addListener(_syncDirty);
    _params.addListener(_syncDirty);
    widget.session.addListener(_onSession);
    widget.session.saveDraft = _save;
    if (widget.session.scratch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.session.setDirty(true);
      });
    }
    _retarget();
    Future.microtask(
      () => vm.setWorkspace(widget.session.projectId, widget.workspaceRoot),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _menuBridge = context.read<EditorMenuBridge>();
  }

  @override
  void dispose() {
    _menuBridge?.clear(this);
    widget.session.removeListener(_onSession);
    if (widget.session.saveDraft == _save) widget.session.saveDraft = null;
    _cypher.dispose();
    _params.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _retarget() {
    final conn = _connName;
    if (conn == null) return;
    _view.service.target(
      workspaceRoot: widget.workspaceRoot,
      workspaceId: widget.session.projectId,
      connName: conn,
      engine: _engineOf(conn),
    );
  }

  /// Engine da conexão pelo nome (Neo4j se a conexão sumiu do workspace).
  DbEngine _engineOf(String connName) {
    for (final c in context.read<DatabaseViewModel>().connections) {
      if (c.name == connName) return c.engine;
    }
    return DbEngine.neo4j;
  }

  String _diskText() => switch (widget.session.view) {
    FileViewText(:final text) => text,
    FileViewMarkdown(:final text) => text,
    _ => '',
  };

  CyqDocument get _current => CyqDocument(
    db: _connName,
    params: _params.text.trim().isEmpty ? null : _params.text.trim(),
    cypher: _cypher.text,
  );

  bool get _dirty {
    if (widget.session.scratch) return true;
    return CyqDocument.parse(_baseline) != _current;
  }

  void _syncDirty() {
    widget.session.setDirty(_dirty);
    if (mounted) setState(() {});
  }

  /// Mudança vinda do disco: adota se o buffer está limpo e **re-executa**
  /// (o agente salvou; o humano vê o resultado novo). Abrir nunca executa.
  void _onSession() {
    if (widget.session.scratch) return;
    final text = _diskText();
    if (_lastLoading && !widget.session.loading) {
      _lastLoading = false;
      _adopt(text);
      return;
    }
    _lastLoading = widget.session.loading;
    if (text == _baseline) return;
    if (widget.session.dirty) return;
    _adopt(text);
    if (_connName != null) _run();
  }

  void _adopt(String text) {
    final doc = CyqDocument.parse(text);
    setState(() {
      _baseline = text;
      _connName = doc.db;
      if (_cypher.text != doc.cypher) _cypher.text = doc.cypher;
      final p = doc.params ?? '';
      if (_params.text != p) _params.text = p;
    });
    _retarget();
  }

  Future<bool> _save() async {
    if (!_dirty) return true;
    final content = _current.serialize();
    if (widget.session.scratch) {
      final name = await _promptName();
      if (name == null || !mounted) return false;
      final result = await context.read<CockpitViewModel>().saveScratchAs(
        widget.session.id,
        name,
        content,
      );
      if (!mounted) return false;
      final error = result.fold((_) => null, (f) => f);
      if (error != null) {
        _showSaveError(fileOperationErrorMessage(context, error));
        return false;
      }
      setState(() => _baseline = content);
      _syncDirty();
      return true;
    }
    final ok = await widget.onSave(content);
    if (!mounted) return ok;
    if (ok) {
      _baseline = content;
      _syncDirty();
    }
    return ok;
  }

  Future<String?> _promptName() {
    final ctrl = TextEditingController(text: 'graph.cyq');
    return showDialog<String>(
      context: context,
      builder: (context) {
        final colors = context.colors;
        return AlertDialog(
          title: Text(
            context.t.cockpit.dbNeo4jView.saveQueryAs,
            style: context.typo.title.copyWith(
              fontSize: 15,
              color: colors.text,
            ),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: TextField(
              controller: ctrl,
              autofocus: true,
              style: context.typo.mono.copyWith(
                fontSize: 12.5,
                color: colors.text,
              ),
              border: Border.all(color: colors.border),
              borderRadius: BorderRadius.circular(6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              onSubmitted: (v) => Navigator.of(context).pop(v),
            ),
          ),
          actions: [
            GhostButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.t.common.cancel),
            ),
            PrimaryButton(
              onPressed: () => Navigator.of(context).pop(ctrl.text),
              child: Text(context.t.common.save),
            ),
          ],
        );
      },
    );
  }

  void _showSaveError(String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.t.cockpit.dbQueryView.couldNotSave,
          style: context.typo.title.copyWith(
            fontSize: 15,
            color: context.colors.text,
          ),
        ),
        content: Text(
          message,
          style: context.typo.body.copyWith(
            fontSize: 13,
            color: context.colors.text2,
          ),
        ),
        actions: [
          PrimaryButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t.common.ok),
          ),
        ],
      ),
    );
  }

  void _discard() {
    _adopt(_baseline);
    _syncDirty();
  }

  Future<void> _run() async {
    if (_running || _connName == null) return;
    // Arquivo real: Run salva antes (o arquivo é a fonte de verdade que o
    // agente lê). Untitled executa o buffer sem forçar save.
    if (!widget.session.scratch) {
      if (_dirty && !await _save()) return;
      if (!mounted) return;
    }
    final cypher = _cypher.text.trim();
    if (cypher.isEmpty) return;
    _retarget();
    setState(() {
      _running = true;
      _view.error = null;
    });
    try {
      final result = await _view.service.run(cypher, paramsJson: _params.text);
      if (!mounted) return;
      var graph = GraphResult.extract(result.rows);
      setState(() {
        _view.result = result;
        _view.graph = graph;
        _view.selected = null;
        _view.positions.clear();
        // Grafo quando há nós; senão JSON (leitura íntegra de escalares).
        _view.mode = graph.isEmpty
            ? Neo4jResultMode.json
            : Neo4jResultMode.graph;
      });
      // Como o Neo4j Browser: se a query devolveu nós sem as arestas entre
      // eles, busca-as numa segunda consulta (best-effort, só leitura).
      if (_view.connectNodes && graph.nodes.length > 1) {
        try {
          final extra = await _view.service.relationshipsBetween([
            for (final n in graph.nodes) n.id,
          ]);
          if (!mounted || !identical(_view.result, result)) return;
          graph = graph.withRelationships(extra);
          setState(() => _view.graph = graph);
        } on DbQueryException {
          // sem arestas extras: o grafo fica como a query devolveu
        }
      }
    } on DbQueryException catch (e) {
      if (!mounted) return;
      setState(() => _view.error = dbErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _pickConnection(BuildContext anchor) async {
    final vm = context.read<DatabaseViewModel>();
    final conns = [
      for (final c in vm.connections)
        if (c.engine.isCypher) c,
    ];
    final picked = await showAppMenu<String>(
      anchor,
      items: [
        for (final c in conns)
          AppMenuItem(
            value: c.name,
            label: c.name,
            leading: DbEngineIcon(c.engine, size: 15),
            selected: c.name == _connName,
          ),
        if (conns.isEmpty)
          AppMenuItem(
            value: '',
            label: context.t.cockpit.dbNeo4jView.noConnections,
            enabled: false,
          ),
      ],
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() => _connName = picked);
    _retarget();
    if (await _save()) await _run();
  }

  Future<void> _copy() async {
    final r = _view.result;
    if (r == null) return;
    final result = await TextClipboardService.instance.write(
      _json(r),
      operation: 'neo4j_view',
    );
    if (result != TextClipboardResult.copied || !mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (mounted) setState(() => _copied = false);
  }

  static String _json(Neo4jQueryResult r) => _encoder.convert([
    for (final row in r.rows)
      {for (var i = 0; i < r.columns.length; i++) r.columns[i]: row[i]},
  ]);

  void _syncMenuBridge() {
    final bridge = _menuBridge;
    if (bridge == null) return;
    if (widget.focused) {
      bridge.publish(
        owner: this,
        canSave: _dirty,
        canDiscard: _dirty,
        canFormat: false,
        onSave: _save,
        onDiscard: _discard,
        onFormat: () {},
      );
    } else {
      bridge.clear(this);
    }
  }

  // ── build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    context.watch<DatabaseViewModel>(); // conexões do picker ao vivo
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncMenuBridge();
    });
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): _save,
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): _run,
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _run,
      },
      child: ColoredBox(
        color: colors.panel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topBar(context),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final editorH = (box.maxHeight * _view.split).clamp(
                    90.0,
                    box.maxHeight - 110,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: editorH,
                        child: CodeEditor(
                          controller: _cypher,
                          focusNode: _focus,
                        ),
                      ),
                      if (_view.paramsOpen) _paramsEditor(context),
                      MouseRegion(
                        cursor: SystemMouseCursors.resizeUpDown,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onVerticalDragUpdate: (d) => setState(() {
                            _view.split =
                                ((editorH + d.delta.dy) / box.maxHeight).clamp(
                                  0.12,
                                  0.85,
                                );
                          }),
                          child: SizedBox(
                            height: 7,
                            child: Center(
                              child: Container(
                                height: 1,
                                color: colors.border2,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_view.error != null)
                        _errorBanner(context, _view.error!),
                      Expanded(child: _results(context)),
                    ],
                  );
                },
              ),
            ),
            _footer(context),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final tr = context.t.cockpit.dbNeo4jView;
    final canRun = _connName != null && !_running;
    final runBg = _connName == null ? colors.panel3 : colors.accent;
    final runFg = onColor(runBg);
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          DbEngineIcon(
            _connName == null ? DbEngine.neo4j : _engineOf(_connName!),
            size: 14,
          ),
          const SizedBox(width: 8),
          Builder(
            builder: (anchor) => HoverTap(
              onTap: () => _pickConnection(anchor),
              color: colors.panel3,
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _connName ?? tr.selectConnection,
                    style: typo.label.copyWith(
                      fontSize: 11,
                      color: _connName == null ? colors.warn : colors.text2,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.keyboard_arrow_down,
                    size: 12,
                    color: colors.text3,
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          AppTooltip(
            message: tr.parameters,
            child: HoverTap(
              onTap: () => setState(() => _view.paramsOpen = !_view.paramsOpen),
              padding: const EdgeInsets.all(4),
              color: _view.paramsOpen ? colors.panel3 : null,
              borderRadius: const BorderRadius.all(Radius.circular(4)),
              child: Icon(
                Icons.data_object,
                size: 15,
                color: _view.paramsOpen ? colors.text : colors.text3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          AppTooltip(
            message: tr.runHint,
            child: HoverTap(
              onTap: canRun ? _run : null,
              color: runBg,
              hoverColor: colors.accent.withValues(alpha: 0.85),
              borderRadius: const BorderRadius.all(Radius.circular(5)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _running ? Icons.hourglass_top : Icons.play_arrow,
                    size: 13,
                    color: runFg,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    tr.run,
                    style: typo.label.copyWith(fontSize: 11.5, color: runFg),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paramsEditor(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final tr = context.t.cockpit.dbNeo4jView;
    return Container(
      decoration: BoxDecoration(
        color: colors.panel2,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.parameters,
            style: typo.label.copyWith(fontSize: 10.5, color: colors.text4),
          ),
          const SizedBox(height: 3),
          TextField(
            controller: _params,
            maxLines: 4,
            minLines: 1,
            style: typo.mono.copyWith(fontSize: 11.5, color: colors.text),
            placeholder: Text(
              tr.parametersHint,
              style: typo.mono.copyWith(fontSize: 11.5, color: colors.text4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(BuildContext context, String message) {
    final colors = context.colors;
    final typo = context.typo;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      color: colors.error.withValues(alpha: 0.12),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 13, color: colors.error),
          const SizedBox(width: 6),
          Expanded(
            child: SelectableText(
              message,
              maxLines: 4,
              style: typo.mono.copyWith(fontSize: 11, color: colors.error),
            ),
          ),
          HoverTap(
            onTap: () => setState(() => _view.error = null),
            padding: const EdgeInsets.all(2),
            child: Icon(Icons.close, size: 13, color: colors.error),
          ),
        ],
      ),
    );
  }

  Widget _results(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final tr = context.t.cockpit.dbNeo4jView;
    final r = _view.result;
    if (r == null) {
      return Center(
        child: Text(
          _connName == null ? tr.selectConnection : tr.notRun,
          style: typo.label.copyWith(fontSize: 11.5, color: colors.text4),
        ),
      );
    }
    if (r.rows.isEmpty) {
      return Center(
        child: Text(
          tr.noRows,
          style: typo.label.copyWith(fontSize: 11.5, color: colors.text3),
        ),
      );
    }
    if (_view.mode == Neo4jResultMode.graph) {
      return Neo4jGraphView(
        graph: _view.graph,
        positions: _view.positions,
        selected: _view.selected,
        onSelected: (sel) => setState(() => _view.selected = sel),
      );
    }
    if (_view.mode == Neo4jResultMode.json) {
      final json = _json(r);
      final style = typo.mono.copyWith(
        fontSize: 11.5,
        height: 1.4,
        color: colors.text2,
      );
      final span = buildCodeSpan(
        context,
        source: json,
        language: 'json',
        baseStyle: style,
      );
      return SingleChildScrollView(
        padding: const EdgeInsets.all(10),
        child: span == null
            ? SelectableText(json, style: style)
            : SelectableText.rich(span, style: style),
      );
    }
    return _Neo4jGrid(result: r);
  }

  Widget _footer(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final tr = context.t.cockpit.dbNeo4jView;
    final r = _view.result;
    return Container(
      height: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          if (r != null) ...[
            Text(
              _view.mode == Neo4jResultMode.graph && !_view.graph.isEmpty
                  ? '${tr.nodeCount(n: _view.graph.nodes.length)} · '
                        '${tr.relCount(n: _view.graph.relationships.length)} · '
                        '${tr.elapsed(ms: r.elapsed.inMilliseconds)}'
                  : '${tr.rowCount(n: r.rows.length)} · '
                        '${tr.elapsed(ms: r.elapsed.inMilliseconds)}',
              style: typo.label.copyWith(fontSize: 10.5, color: colors.text3),
            ),
            if (_view.mode == Neo4jResultMode.graph) ...[
              const SizedBox(width: 8),
              AppTooltip(
                message: tr.connectNodesHint,
                child: _toggle(tr.connectNodes, _view.connectNodes, () {
                  setState(() => _view.connectNodes = !_view.connectNodes);
                  if (_view.connectNodes) _run();
                }),
              ),
            ],
            const SizedBox(width: 8),
            if (r.columns.length > 1 && _view.service.engine == DbEngine.neo4j)
              AppTooltip(
                message: tr.columnsAlphabetical,
                child: Icon(Icons.info_outline, size: 12, color: colors.text4),
              ),
          ],
          const Spacer(),
          if (r != null && r.rows.isNotEmpty) ...[
            _toggle(_copied ? tr.copied : tr.copy, false, _copy),
            const SizedBox(width: 4),
            _toggle(tr.graph, _view.mode == Neo4jResultMode.graph, () {
              setState(() => _view.mode = Neo4jResultMode.graph);
            }),
            _toggle(tr.table, _view.mode == Neo4jResultMode.table, () {
              setState(() => _view.mode = Neo4jResultMode.table);
            }),
            _toggle(tr.json, _view.mode == Neo4jResultMode.json, () {
              setState(() => _view.mode = Neo4jResultMode.json);
            }),
            const SizedBox(width: 10),
          ],
          Text(
            _dirty ? tr.unsaved : tr.saved,
            style: typo.label.copyWith(
              fontSize: 10.5,
              color: _dirty ? colors.warn : colors.text4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggle(String label, bool active, VoidCallback onTap) {
    final colors = context.colors;
    return HoverTap(
      onTap: onTap,
      color: active ? colors.panel3 : null,
      borderRadius: const BorderRadius.all(Radius.circular(4)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(
        label,
        style: context.typo.label.copyWith(
          fontSize: 10.5,
          color: active ? colors.text : colors.text4,
        ),
      ),
    );
  }
}

/// Grid simples do resultado Cypher: header + linhas com gutter de índice,
/// rolagem nos dois eixos, largura de coluna derivada do conteúdo (limitada).
/// Sem redimensionar/ordenar — o modo JSON cobre a leitura íntegra.
class _Neo4jGrid extends StatefulWidget {
  const _Neo4jGrid({required this.result});
  final Neo4jQueryResult result;

  @override
  State<_Neo4jGrid> createState() => _Neo4jGridState();
}

class _Neo4jGridState extends State<_Neo4jGrid> {
  final _h = ScrollController();
  static const _indexWidth = 40.0;
  static const _rowHeight = 26.0;
  static const _minCol = 80.0;
  static const _maxCol = 420.0;

  late List<String> _labels; // célula já formatada, row-major
  late List<double> _widths;

  @override
  void initState() {
    super.initState();
    _measure();
  }

  @override
  void didUpdateWidget(covariant _Neo4jGrid old) {
    super.didUpdateWidget(old);
    if (old.result != widget.result) _measure();
  }

  void _measure() {
    final r = widget.result;
    final cols = r.columns.length;
    _labels = [
      for (final row in r.rows)
        for (final cell in row) Neo4jBrowseService.cellLabel(cell),
    ];
    // ~7px por caractere mono 11.5 + padding; mede só as 200 primeiras linhas.
    final maxLen = [for (final c in r.columns) c.length];
    final sample = r.rows.length < 200 ? r.rows.length : 200;
    for (var i = 0; i < sample; i++) {
      for (var c = 0; c < cols; c++) {
        final len = _labels[i * cols + c].length;
        if (len > maxLen[c]) maxLen[c] = len;
      }
    }
    _widths = [
      for (final len in maxLen) (len * 7.0 + 18).clamp(_minCol, _maxCol),
    ];
  }

  @override
  void dispose() {
    _h.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final r = widget.result;
    final cols = r.columns.length;
    final total = _indexWidth + _widths.fold(0.0, (a, b) => a + b);
    return Scrollbar(
      controller: _h,
      thumbVisibility: true,
      child: SingleChildScrollView(
        controller: _h,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: total,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: _rowHeight,
                decoration: BoxDecoration(
                  color: colors.panel2,
                  border: Border(bottom: BorderSide(color: colors.border)),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: _indexWidth),
                    for (var c = 0; c < cols; c++)
                      SizedBox(
                        width: _widths[c],
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              r.columns[c],
                              overflow: TextOverflow.ellipsis,
                              style: typo.label.copyWith(
                                fontSize: 10.5,
                                color: colors.text3,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemExtent: _rowHeight,
                  itemCount: r.rows.length,
                  itemBuilder: (context, i) => Container(
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(color: colors.border)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: _indexWidth,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.panel2,
                            border: Border(
                              right: BorderSide(color: colors.border),
                            ),
                          ),
                          child: Text(
                            '${i + 1}',
                            style: typo.mono.copyWith(
                              fontSize: 10,
                              color: colors.text4,
                            ),
                          ),
                        ),
                        for (var c = 0; c < cols; c++)
                          SizedBox(
                            width: _widths[c],
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _cell(
                                  context,
                                  r.rows[i][c],
                                  _labels[i * cols + c],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, Object? raw, String label) {
    final colors = context.colors;
    final base = context.typo.mono.copyWith(
      fontSize: 11.5,
      color: colors.text2,
    );
    if (raw == null) {
      return Text(
        'null',
        style: base.copyWith(color: colors.text4, fontStyle: FontStyle.italic),
      );
    }
    if (raw is num) {
      return Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: base.copyWith(color: colors.text),
      );
    }
    final isGraph = raw is Map && raw.containsKey(r'$type');
    if (isGraph) {
      final type = raw[r'$type'];
      // Nó e relacionamento como no Table do Neo4j Browser: chip do label /
      // tipo + propriedades; o tooltip traz o JSON íntegro.
      final dark = colors.bg.computeLuminance() < 0.5;
      final List<Widget> chips;
      final Object? props;
      if (type == 'node') {
        final labels = raw['labels'] as List? ?? const [];
        chips = [
          for (final l in labels)
            _chip('$l', graphLabelColor('$l', dark: dark), filled: true),
        ];
        props = raw['properties'];
      } else if (type == 'relationship') {
        chips = [_chip('${raw['type']}', colors.text3, filled: false)];
        props = raw['properties'];
      } else {
        chips = const [];
        props = null;
      }
      if (chips.isNotEmpty) {
        final propsText = props is Map && props.isNotEmpty
            ? props.entries
                  .map((e) => '${e.key}: ${jsonEncode(e.value)}')
                  .join('  ')
            : '';
        return AppTooltip(
          message: _encoder.convert(raw),
          child: Row(
            children: [
              ...chips.expand((c) => [c, const SizedBox(width: 4)]),
              if (propsText.isNotEmpty)
                Flexible(
                  child: Text(
                    propsText,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: base,
                  ),
                ),
            ],
          ),
        );
      }
    }
    return AppTooltip(
      message: isGraph ? _encoder.convert(raw) : label,
      child: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: isGraph ? base.copyWith(color: colors.accentText) : base,
      ),
    );
  }

  Widget _chip(String text, Color color, {required bool filled}) {
    final on = color.computeLuminance() > 0.5
        ? const Color(0xFF111111)
        : const Color(0xFFFFFFFF);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: filled ? color : null,
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: context.typo.label.copyWith(
          fontSize: 10,
          color: filled ? on : color,
        ),
      ),
    );
  }

  static const _encoder = JsonEncoder.withIndent('  ');
}
