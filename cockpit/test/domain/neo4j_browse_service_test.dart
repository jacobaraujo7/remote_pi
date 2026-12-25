import 'package:cockpit/app/cockpit/domain/entities/db_result.dart';
import 'package:cockpit/app/cockpit/domain/entities/db_connection.dart';
import 'package:cockpit/app/cockpit/domain/services/neo4j_browse_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('orderColumns', () {
    test('recupera a ordem do RETURN com aliases', () {
      final cols = Neo4jBrowseService.orderColumns(
        'MATCH (p:Person) RETURN p.name AS name, count(*) AS total, p AS node',
        ['name', 'node', 'total'],
      );
      expect(cols, ['name', 'total', 'node']);
    });

    test('expressões sem alias usam o texto inteiro', () {
      final cols = Neo4jBrowseService.orderColumns(
        'MATCH (a)-[r]->(b) RETURN b, r, a ORDER BY a.name LIMIT 5',
        ['a', 'b', 'r'],
      );
      expect(cols, ['b', 'r', 'a']);
    });

    test('RETURN * ou cláusula que não bate mantém alfabética', () {
      expect(
        Neo4jBrowseService.orderColumns('MATCH (n) RETURN *', ['a', 'b']),
        ['a', 'b'],
      );
      expect(
        Neo4jBrowseService.orderColumns('MATCH (n) RETURN n, m', ['x', 'y']),
        ['x', 'y'],
      );
      expect(Neo4jBrowseService.orderColumns('CALL db.labels()', ['label']), [
        'label',
      ]);
    });

    test('vírgula dentro de função/mapa não divide o item', () {
      final cols = Neo4jBrowseService.orderColumns(
        'RETURN coalesce(a, b) AS v, {x: 1, y: 2} AS m, "a,b" AS s',
        ['m', 's', 'v'],
      );
      expect(cols, ['v', 'm', 's']);
    });
  });

  test('tabulate monta linhas posicionais e preenche ausências com null', () {
    final r = Neo4jBrowseService.tabulate('RETURN b, a', [
      {'a': 1, 'b': 2},
      {'a': 3},
    ]);
    expect(r.columns, ['b', 'a']);
    expect(r.rows, [
      [2, 1],
      [null, 3],
    ]);
    expect(r.toJson()['rowCount'], 2);
  });

  test('cellLabel compacta nó, relacionamento e caminho', () {
    expect(
      Neo4jBrowseService.cellLabel({
        r'$type': 'node',
        'id': 1,
        'labels': ['Person'],
        'properties': {'name': 'Ana'},
      }),
      '(:Person {name: "Ana"})',
    );
    expect(
      Neo4jBrowseService.cellLabel({
        r'$type': 'relationship',
        'id': 2,
        'type': 'FOLLOWS',
        'properties': {},
      }),
      '[:FOLLOWS]',
    );
    expect(
      Neo4jBrowseService.cellLabel({
        r'$type': 'path',
        'nodes': [1, 2],
        'relationships': [1],
      }),
      'path · 2 nodes, 1 rels',
    );
    expect(Neo4jBrowseService.cellLabel(null), 'null');
    expect(Neo4jBrowseService.cellLabel([1, 'x']), '[1,"x"]');
  });

  test('parseParams exige objeto JSON', () {
    expect(Neo4jBrowseService.parseParams(''), isEmpty);
    expect(Neo4jBrowseService.parseParams('{"a": 1}'), {'a': 1});
    expect(
      () => Neo4jBrowseService.parseParams('[1]'),
      throwsA(isA<DbQueryException>()),
    );
    expect(
      () => Neo4jBrowseService.parseParams('{bad'),
      throwsA(isA<DbQueryException>()),
    );
  });

  test('escapeName usa crases fora de identificador simples', () {
    expect(Neo4jBrowseService.escapeName('Person'), 'Person');
    expect(Neo4jBrowseService.escapeName('My Label'), '`My Label`');
    expect(Neo4jBrowseService.labelQuery('Person'), contains('(n:Person)'));
  });

  test('tabulate preserva a ordem das chaves para o Grafeo', () {
    final rows = [
      {'z': 1, 'a': 2},
      {'z': 3, 'a': 4},
    ];
    final neo = Neo4jBrowseService.tabulate('RETURN z, a', rows);
    expect(neo.columns, ['z', 'a']); // recuperada do texto do RETURN
    final grafeo = Neo4jBrowseService.tabulate(
      'MATCH (n) RETURN *',
      rows,
      engine: DbEngine.grafeo,
    );
    expect(grafeo.columns, ['z', 'a']); // ordem das chaves, sem reordenar
    expect(grafeo.rows, [
      [1, 2],
      [3, 4],
    ]);
  });

  test('tabulate preserva a ordem das chaves para o Grafeo', () {
    final rows = [
      {'z': 1, 'a': 2},
    ];
    final g = Neo4jBrowseService.tabulate(
      'MATCH (n) RETURN *',
      rows,
      engine: DbEngine.grafeo,
    );
    expect(g.columns, ['z', 'a']);
  });
}
