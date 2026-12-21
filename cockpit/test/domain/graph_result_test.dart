import 'package:cockpit/app/cockpit/domain/entities/graph_result.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> node(
  Object id,
  List<String> labels, [
  Map<String, Object?>? p,
]) => {r'$type': 'node', 'id': id, 'labels': labels, 'properties': p ?? {}};

Map<String, Object?> rel(int id, String type, int s, int e) => {
  r'$type': 'relationship',
  'id': id,
  'type': type,
  'startNodeId': s,
  'endNodeId': e,
  'properties': {},
};

void main() {
  test(
    'extrai nós e relacionamentos de colunas, listas e paths, sem duplicar',
    () {
      final rows = [
        [
          node(1, ['Person'], {'name': 'Ana'}),
          rel(10, 'KNOWS', 1, 2),
          node(2, ['Person']),
        ],
        [
          node(1, ['Person']),
          [
            node(3, ['City'], {'nome': 'Recife'}),
          ],
        ],
        [
          {
            r'$type': 'path',
            'nodes': [
              node(2, ['Person']),
              node(3, ['City']),
            ],
            'relationships': [rel(11, 'LIVES_IN', 2, 3)],
          },
        ],
        [rel(12, 'DANGLING', 3, 99)],
        [
          {r'$type': 'date', 'value': '2024-01-01'},
          {
            'wrapped': node(4, ['Tag']),
          },
          42,
          'x',
          null,
        ],
      ];
      final g = GraphResult.extract(rows);
      expect(g.nodes.map((n) => n.id), [1, 2, 3, 4]);
      expect(g.relationships.map((r) => r.id), [10, 11]);
      expect(g.danglingRelationships.map((r) => r.id), [12]);
      expect(g.labels, ['Person', 'City', 'Tag']);
      expect(g.types, ['KNOWS', 'LIVES_IN']);
      expect(g.nodes[0].caption, 'Ana');
      expect(g.nodes[2].caption, 'Recife');
      expect(g.nodes[1].caption, '#2');
    },
  );

  test('withRelationships junta sem duplicar e ignora pontas ausentes', () {
    final g = GraphResult.extract([
      [
        node(1, ['A']),
        node(2, ['A']),
      ],
    ]);
    expect(g.relationships, isEmpty);
    final extra = GraphResult.extract([
      [rel(5, 'R', 1, 2), rel(6, 'R', 1, 7)],
    ]).danglingRelationships;
    final merged = g.withRelationships(extra).withRelationships(extra);
    expect(merged.relationships.map((r) => r.id), [5]);
  });

  test('ids string (LadybugDB) e aresta sem id ganham chave sintética', () {
    final g = GraphResult.extract([
      [
        node('0:1', ['A']),
        node('0:2', ['A']),
        {
          r'$type': 'relationship',
          'id': null,
          'type': 'R',
          'startNodeId': '0:1',
          'endNodeId': '0:2',
          'properties': {},
        },
        {
          r'$type': 'relationship',
          'type': 'R',
          'startNodeId': '0:1',
          'endNodeId': '0:2',
          'properties': {},
        },
      ],
    ]);
    expect(g.nodes.map((n) => n.id), ['0:1', '0:2']);
    expect(g.relationships.length, 2);
    expect(g.relationships[0].id, isNot(g.relationships[1].id));
    expect(g.nodes[0].caption, '#0:1');
  });

  test('caption prefere name/nome/title antes de outra string', () {
    final n = GraphResult.extract([
      [
        node(1, ['X'], {'desc': 'zzz', 'title': 'T'}),
      ],
    ]).nodes.single;
    expect(n.caption, 'T');
    expect(n.properties['desc'], 'zzz');
  });
}
