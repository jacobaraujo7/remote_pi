/// Nó, relacionamento e grafo extraídos de um resultado Cypher.
///
/// Os conectores (`anaki_neo4j`, `anaki_ladybug`) devolvem valores de grafo
/// como mapas marcados com `$type` (`node`, `relationship`, `path`). Este
/// arquivo achata qualquer resultado tabular nesse grafo: percorre colunas,
/// listas, mapas e caminhos, deduplicando por id. É puro (sem Flutter): a view
/// de grafo e a CLI consomem a mesma extração.
///
/// Ids são `Object` de propósito: no Neo4j (Bolt 4.4) são `int`; no LadybugDB
/// são a string `"table:offset"`. Só se exige igualdade entre `node.id` e os
/// `startNodeId`/`endNodeId` das arestas.
library;

class GraphNode {
  const GraphNode({
    required this.id,
    required this.labels,
    required this.properties,
  });

  final Object id;
  final List<String> labels;
  final Map<String, Object?> properties;

  /// Legenda do nó: a primeira propriedade "nomeável" (name, nome, title…),
  /// senão a primeira string, senão o id.
  String get caption {
    for (final key in captionKeys) {
      final v = properties[key];
      if (v != null && v is! Map && v is! List) return '$v';
    }
    for (final e in properties.entries) {
      if (e.value is String) return e.value as String;
    }
    return '#$id';
  }

  static const captionKeys = [
    'name',
    'nome',
    'title',
    'titulo',
    'título',
    'label',
    'key',
    'id',
    'code',
    'codigo',
    'email',
    'username',
  ];
}

class GraphRelationship {
  const GraphRelationship({
    required this.id,
    required this.type,
    required this.startId,
    required this.endId,
    required this.properties,
  });

  final Object id;
  final String type;
  final Object startId;
  final Object endId;
  final Map<String, Object?> properties;
}

/// Grafo deduplicado de um resultado. [relationships] cujo nó de ponta não
/// veio no resultado ficam em [danglingRelationships] (a view não os desenha,
/// mas a contagem aparece).
class GraphResult {
  const GraphResult({
    required this.nodes,
    required this.relationships,
    this.danglingRelationships = const [],
  });

  static const empty = GraphResult(nodes: [], relationships: []);

  final List<GraphNode> nodes;
  final List<GraphRelationship> relationships;
  final List<GraphRelationship> danglingRelationships;

  bool get isEmpty => nodes.isEmpty;

  /// Labels distintos na ordem de primeira aparição.
  List<String> get labels {
    final seen = <String>{};
    for (final n in nodes) {
      seen.addAll(n.labels);
    }
    return seen.toList();
  }

  /// Tipos de relacionamento distintos na ordem de primeira aparição.
  List<String> get types {
    final seen = <String>{};
    for (final r in relationships) {
      seen.add(r.type);
    }
    return seen.toList();
  }

  /// Varre [rows] (células JSON do conector) e monta o grafo.
  static GraphResult extract(Iterable<Object?> rows) {
    final nodes = <Object, GraphNode>{};
    final rels = <Object, GraphRelationship>{};
    var anonymous = 0;
    void visit(Object? v) {
      if (v is List) {
        for (final e in v) {
          visit(e);
        }
        return;
      }
      if (v is! Map) return;
      final type = v[r'$type'];
      switch (type) {
        case 'node':
          final id = _id(v['id']);
          if (id == null) return;
          nodes.putIfAbsent(
            id,
            () => GraphNode(
              id: id,
              labels: [for (final l in v['labels'] as List? ?? const []) '$l'],
              properties: _props(v['properties']),
            ),
          );
        case 'relationship':
          final start = _id(v['startNodeId'] ?? v['start']);
          final end = _id(v['endNodeId'] ?? v['end']);
          if (start == null || end == null) return;
          // Conector sem id de aresta (LadybugDB): chave sintética estável
          // dentro do resultado.
          final id =
              _id(v['id']) ?? '$start>$end:${v['type'] ?? ''}#${anonymous++}';
          rels.putIfAbsent(
            id,
            () => GraphRelationship(
              id: id,
              type: '${v['type'] ?? ''}',
              startId: start,
              endId: end,
              properties: _props(v['properties']),
            ),
          );
        case 'path':
          visit(v['nodes']);
          visit(v['relationships']);
        case null:
          // Mapa comum (ex.: `RETURN {a: n}`): desce nos valores.
          for (final e in v.values) {
            visit(e);
          }
        default:
          return; // temporal/espacial: não é grafo
      }
    }

    for (final row in rows) {
      visit(row);
    }
    final attached = <GraphRelationship>[];
    final dangling = <GraphRelationship>[];
    for (final r in rels.values) {
      (nodes.containsKey(r.startId) && nodes.containsKey(r.endId)
              ? attached
              : dangling)
          .add(r);
    }
    return GraphResult(
      nodes: nodes.values.toList(),
      relationships: attached,
      danglingRelationships: dangling,
    );
  }

  /// Junta [extra] relacionamentos (ex.: os buscados entre os nós do
  /// resultado) sem duplicar ids.
  GraphResult withRelationships(Iterable<GraphRelationship> extra) {
    final ids = {for (final r in relationships) r.id};
    final nodeIds = {for (final n in nodes) n.id};
    final merged = [...relationships];
    for (final r in extra) {
      if (ids.contains(r.id)) continue;
      if (!nodeIds.contains(r.startId) || !nodeIds.contains(r.endId)) continue;
      ids.add(r.id);
      merged.add(r);
    }
    return GraphResult(
      nodes: nodes,
      relationships: merged,
      danglingRelationships: danglingRelationships,
    );
  }

  static Object? _id(Object? v) {
    if (v is int || v is String) return v;
    if (v is num) return v.toInt();
    return null;
  }

  /// Propriedades sem os `null`: o Neo4j não guarda null, e o LadybugDB
  /// devolve as colunas das outras tabelas como null em padrões sem label.
  static Map<String, Object?> _props(Object? v) => v is Map
      ? {
          for (final e in v.entries)
            if (e.value != null) '${e.key}': e.value,
        }
      : const {};
}
