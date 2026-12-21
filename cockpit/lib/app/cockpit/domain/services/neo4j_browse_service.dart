import 'dart:convert';

import 'package:cockpit/app/cockpit/domain/entities/db_connection.dart';
import 'package:cockpit/app/cockpit/domain/entities/db_result.dart';
import 'package:cockpit/app/cockpit/domain/entities/graph_result.dart';
import 'package:cockpit/app/cockpit/domain/services/db_query_service.dart';

/// Resultado de um statement Cypher já em forma tabular: [columns] na ordem
/// de exibição e [rows] posicionais (mesmo contrato do grid SQL). As células
/// são JSON puro — valores de grafo vêm como mapas marcados (`$type`).
class Neo4jQueryResult {
  const Neo4jQueryResult({
    required this.columns,
    required this.rows,
    required this.elapsed,
  });

  final List<String> columns;
  final List<List<Object?>> rows;
  final Duration elapsed;

  /// Forma JSON da CLI (`{"ok": …}` por conta do chamador).
  Map<String, Object?> toJson() => {
    'columns': columns,
    'rows': rows,
    'rowCount': rows.length,
    'elapsedMs': elapsed.inMilliseconds,
  };
}

/// Operações da tab Cypher (Neo4j) sobre o [DbQueryService.neo4jQuery] —
/// o mesmo caminho que o `cockpit neo4j` do agente usa (paridade agent-first,
/// como no Mongo). Também as leituras de schema do painel (labels, tipos de
/// relacionamento, chaves de propriedade).
class Neo4jBrowseService {
  Neo4jBrowseService(this._db);

  final DbQueryService _db;

  /// `LIMIT` sugerido nas queries semeadas pelo painel.
  static const seedLimit = 25;

  ({String root, String id, String conn})? _target;
  DbEngine _engine = DbEngine.neo4j;

  /// Engine da conexão alvo (Neo4j, LadybugDB, Grafeo): muda o schema, a ordem das
  /// colunas e o formato dos ids.
  DbEngine get engine => _engine;

  /// Aponta o serviço pra conexão da tab. Chamado pelo widget no mount/update.
  void target({
    required String workspaceRoot,
    required String workspaceId,
    required String connName,
    DbEngine engine = DbEngine.neo4j,
  }) {
    _target = (root: workspaceRoot, id: workspaceId, conn: connName);
    _engine = engine;
  }

  Future<List<Object?>> _rows(
    String cypher, [
    Map<String, dynamic> params = const {},
  ]) {
    final t = _target;
    if (t == null) {
      throw const DbQueryException('query_failed', 'No connection targeted.');
    }
    return _db.neo4jQuery(
      workspaceRoot: t.root,
      workspaceId: t.id,
      connName: t.conn,
      cypher: cypher,
      params: params,
    );
  }

  /// Roda [cypher] e devolve o resultado tabular. [paramsJson] é o JSON do
  /// editor de parâmetros (vazio = sem parâmetros); inválido lança **antes**
  /// de tocar o servidor.
  Future<Neo4jQueryResult> run(String cypher, {String paramsJson = ''}) async {
    final params = parseParams(paramsJson);
    final watch = Stopwatch()..start();
    final rows = await _rows(cypher, params);
    return tabulate(cypher, rows, elapsed: watch.elapsed, engine: _engine);
  }

  /// Relacionamentos entre os nós de [ids] (qualquer direção/tipo), para a
  /// view de grafo "conectar nós do resultado" como o Neo4j Browser faz quando
  /// a query devolve só nós. Devolve a extração crua: quem junta ao grafo da
  /// tab é [GraphResult.withRelationships].
  Future<List<GraphRelationship>> relationshipsBetween(List<Object> ids) async {
    if (ids.length < 2) return const [];
    // LadybugDB: `id(n)` é um internalId; o parâmetro vai no mesmo formato
    // marcado que o conector devolve.
    final param = _engine == DbEngine.ladybug
        ? [
            for (final id in ids) {r'$type': 'internalId', 'value': '$id'},
          ]
        : ids;
    final rows = await _rows(
      'MATCH (a)-[r]->(b) WHERE id(a) IN \$ids AND id(b) IN \$ids RETURN r',
      {'ids': param},
    );
    final g = GraphResult.extract(rows);
    return [...g.relationships, ...g.danglingRelationships];
  }

  /// Labels de nó do database, ordenados. No LadybugDB são as node tables.
  Future<List<String>> labels() async => _engine == DbEngine.ladybug
      ? _tables('NODE')
      : _names(await _rows('CALL db.labels()'), 'label');

  /// Tipos de relacionamento, ordenados. No LadybugDB são as rel tables.
  Future<List<String>> relationshipTypes() async => _engine == DbEngine.ladybug
      ? _tables('REL')
      : _names(await _rows('CALL db.relationshipTypes()'), 'relationshipType');

  /// Chaves de propriedade usadas no database, ordenadas (Neo4j; no
  /// LadybugDB, a união das colunas de todas as tabelas).
  Future<List<String>> propertyKeys() async {
    if (_engine != DbEngine.ladybug) {
      return _names(await _rows('CALL db.propertyKeys()'), 'propertyKey');
    }
    final keys = <String>{};
    for (final t in [...await _tables('NODE'), ...await _tables('REL')]) {
      final quoted = t.replaceAll("'", "''");
      keys.addAll(
        _names(await _rows("CALL table_info('$quoted') RETURN *"), 'name'),
      );
    }
    return keys.toList()..sort();
  }

  /// `CALL show_tables()` do LadybugDB filtrado por [type] (`NODE`/`REL`).
  Future<List<String>> _tables(String type) async {
    final rows = await _rows('CALL show_tables() RETURN *');
    return [
      for (final r in rows)
        if (r is Map && r['type'] == type && r['name'] is String)
          r['name'] as String,
    ]..sort();
  }

  static List<String> _names(List<Object?> rows, String column) => [
    for (final r in rows)
      if (r is Map && r[column] is String) r[column] as String,
  ]..sort();

  /// Query semeada ao abrir um label pelo painel.
  static String labelQuery(String label) =>
      'MATCH (n:${escapeName(label)}) RETURN n LIMIT $seedLimit';

  /// Query semeada ao abrir um tipo de relacionamento pelo painel.
  static String relationshipQuery(String type) =>
      'MATCH (a)-[r:${escapeName(type)}]->(b) RETURN a, r, b LIMIT $seedLimit';

  /// Nome de label/tipo pronto pra interpolar: identificador simples vai cru,
  /// o resto vai entre crases (escapando crases internas), como o Cypher pede.
  static String escapeName(String name) {
    if (RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(name)) return name;
    return '`${name.replaceAll('`', '``')}`';
  }

  /// Transforma as linhas-mapa do conector em tabela. As chaves chegam em
  /// ordem alfabética (limitação do conector), então a ordem das colunas é
  /// recuperada do próprio texto do `RETURN` quando ele é simples
  /// (`RETURN a, r.name AS name, count(*) AS total`); quando a cláusula não
  /// dá pra ler, fica a alfabética — nunca se presume a ordem escrita.
  static Neo4jQueryResult tabulate(
    String cypher,
    List<Object?> rows, {
    Duration elapsed = Duration.zero,
    DbEngine engine = DbEngine.neo4j,
  }) {
    final seen = <String>{};
    for (final r in rows) {
      if (r is Map) {
        for (final k in r.keys) {
          seen.add('$k');
        }
      }
    }
    // LadybugDB e Grafeo preservam a ordem do RETURN nas chaves; só o Neo4j
    // precisa da recuperação pelo texto.
    final columns = engine == DbEngine.neo4j
        ? orderColumns(cypher, seen.toList()..sort())
        : seen.toList();
    return Neo4jQueryResult(
      columns: columns,
      rows: [
        for (final r in rows) [for (final c in columns) r is Map ? r[c] : null],
      ],
      elapsed: elapsed,
    );
  }

  /// Reordena [columns] (alfabéticas) pela ordem dos itens do último `RETURN`
  /// de [cypher], quando cada item resolve pra um nome presente em [columns]
  /// (alias `AS x`, ou a expressão inteira quando não há alias). Qualquer
  /// item que não bata devolve a lista como veio.
  static List<String> orderColumns(String cypher, List<String> columns) {
    if (columns.length < 2) return columns;
    final clause = _lastReturnClause(cypher);
    if (clause == null) return columns;
    final items = _splitTopLevel(clause);
    if (items.length != columns.length) return columns;
    final ordered = <String>[];
    for (final raw in items) {
      final item = raw.trim();
      if (item.isEmpty) return columns;
      final name = _aliasOf(item);
      if (!columns.contains(name) || ordered.contains(name)) return columns;
      ordered.add(name);
    }
    return ordered;
  }

  /// Texto entre o último `RETURN` e o fim (ou `ORDER BY`/`SKIP`/`LIMIT`).
  /// `RETURN *` e `DISTINCT` não resolvem — devolve `null`.
  static String? _lastReturnClause(String cypher) {
    final re = RegExp(r'\breturn\b', caseSensitive: false);
    final matches = re.allMatches(cypher).toList();
    if (matches.isEmpty) return null;
    var tail = cypher.substring(matches.last.end);
    final stop = RegExp(
      r'\b(order\s+by|skip|limit|union)\b',
      caseSensitive: false,
    ).firstMatch(tail);
    if (stop != null) tail = tail.substring(0, stop.start);
    tail = tail.replaceFirst(
      RegExp(r'^\s*distinct\b', caseSensitive: false),
      '',
    );
    tail = tail.trim();
    if (tail.isEmpty || tail == '*' || tail.endsWith(';')) {
      tail = tail.replaceAll(';', '').trim();
      if (tail.isEmpty || tail == '*') return null;
    }
    return tail;
  }

  /// Divide por vírgula fora de parênteses/colchetes/chaves/strings/crases.
  static List<String> _splitTopLevel(String text) {
    final parts = <String>[];
    final buf = StringBuffer();
    var depth = 0;
    String? quote;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (quote != null) {
        buf.write(ch);
        if (ch == quote) quote = null;
        continue;
      }
      if (ch == "'" || ch == '"' || ch == '`') {
        quote = ch;
        buf.write(ch);
        continue;
      }
      if (ch == '(' || ch == '[' || ch == '{') depth++;
      if (ch == ')' || ch == ']' || ch == '}') depth--;
      if (ch == ',' && depth == 0) {
        parts.add(buf.toString());
        buf.clear();
        continue;
      }
      buf.write(ch);
    }
    parts.add(buf.toString());
    return parts;
  }

  /// Nome da coluna de um item do `RETURN`: o alias após o último `AS` de
  /// nível zero, senão a expressão inteira (é assim que o servidor nomeia).
  /// Crases do alias são removidas.
  static String _aliasOf(String item) {
    final m = RegExp(
      r'\s+as\s+(`(?:[^`]|``)*`|[A-Za-z_][A-Za-z0-9_]*)\s*$',
      caseSensitive: false,
    ).firstMatch(item);
    final name = m == null ? item : m.group(1)!;
    if (name.startsWith('`') && name.endsWith('`') && name.length >= 2) {
      return name.substring(1, name.length - 1).replaceAll('``', '`');
    }
    return name;
  }

  /// Editor de parâmetros → mapa. Vazio = `{}`. Erros viram
  /// [DbQueryException] `query_failed` apontando o problema.
  static Map<String, dynamic> parseParams(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const {};
    final Object? decoded;
    try {
      decoded = jsonDecode(trimmed);
    } on FormatException catch (e) {
      throw DbQueryException(
        'query_failed',
        'Invalid parameters JSON: ${e.message}',
      );
    }
    if (decoded is! Map) {
      throw const DbQueryException(
        'query_failed',
        'Parameters must be a JSON object, e.g. {"name": "Ana"}.',
      );
    }
    return Map<String, dynamic>.from(decoded);
  }

  /// Rótulo compacto de uma célula pro grid: nó vira `(:Label {k: v})`,
  /// relacionamento `[:TYPE {k: v}]`, caminho `(a)-[r]->(b)` com o total de
  /// saltos, temporais/espaciais mostram o valor marcado; primitivos e
  /// coleções viram JSON de uma linha.
  static String cellLabel(Object? v) {
    if (v == null) return 'null';
    if (v is String) return v;
    if (v is num || v is bool) return '$v';
    if (v is Map) {
      final type = v[r'$type'];
      switch (type) {
        case 'node':
          final labels = (v['labels'] as List? ?? const [])
              .map((l) => ':$l')
              .join('');
          return '($labels ${_props(v['properties'])})'.replaceAll('( ', '(');
        case 'relationship':
          return '[:${v['type']} ${_props(v['properties'])}]'.replaceAll(
            ' ]',
            ']',
          );
        case 'path':
          final nodes = v['nodes'] as List? ?? const [];
          final rels = v['relationships'] as List? ?? const [];
          return 'path · ${nodes.length} nodes, ${rels.length} rels';
        case String():
          // Temporais/espaciais (`date`, `duration`, `point`…): o valor cru.
          final value = v['value'] ?? v['iso'] ?? v['text'];
          if (value != null) return '$value';
          final copy = Map<String, dynamic>.from(v)..remove(r'$type');
          return '$type ${jsonEncode(copy)}';
      }
    }
    return jsonEncode(v);
  }

  static String _props(Object? props) {
    if (props is! Map || props.isEmpty) return '';
    final inner = props.entries
        .map((e) => '${e.key}: ${jsonEncode(e.value)}')
        .join(', ');
    return '{$inner}';
  }
}
