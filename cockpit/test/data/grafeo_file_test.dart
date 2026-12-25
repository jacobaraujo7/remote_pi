import 'dart:io';

import 'package:cockpit/app/cockpit/data/db/db_connection_store_impl.dart';
import 'package:cockpit/app/cockpit/data/db/db_driver_registry_impl.dart';
import 'package:cockpit/app/cockpit/data/db/nosql_command_runner.dart';
import 'package:cockpit/app/cockpit/domain/contracts/db_connection_store.dart';
import 'package:cockpit/app/cockpit/domain/entities/db_connection.dart';
import 'package:cockpit/app/cockpit/domain/entities/db_result.dart';
import 'package:cockpit/app/cockpit/domain/services/db_query_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/fakes/mongo_database_store_fake.dart';
import '../domain/fakes/ssh_fakes.dart';

class _UnusedSecrets extends Fake implements DbSecrets {}

void main() {
  test(
    'Grafeo lê por caminho relativo o arquivo aberto pelo caminho absoluto',
    () async {
      final root = await Directory.systemTemp.createTemp('cockpit_grafeo');
      addTearDown(() => root.delete(recursive: true));
      const store = DbConnectionStoreImpl();
      const runner = NoSqlRunnerImpl();
      final service = DbQueryService(
        store,
        _UnusedSecrets(),
        const DbDriverRegistryImpl(),
        runner,
        FakeSshTunnel(),
        FakeSshKeyInspector(),
        FakeMongoDatabaseStore(),
      );
      final path = '${root.path}/test.grafeo';
      final writer = DbConnection.file(
        DbEngine.grafeo,
        'graph',
        path,
        access: DbAccess.readwrite,
      );
      try {
        await runner.neo4j(writer, "CREATE (:Person {name: 'Ada'})", const {});
      } on DbQueryException catch (e) {
        if (e.message.contains('Failed to load native library')) {
          return markTestSkipped(e.message);
        }
        rethrow;
      }
      await store.save(root.path, [
        DbConnection.file(DbEngine.grafeo, 'graph', './test.grafeo'),
      ]);
      final conn = await service.openLocalFile(
        root.path,
        path,
        DbEngine.grafeo,
      );
      expect(conn.name, 'graph');
      final rows = await service.neo4jQuery(
        workspaceRoot: root.path,
        workspaceId: 'test',
        connName: conn.name,
        cypher: 'MATCH (p:Person) RETURN p.name AS name',
      );
      expect(rows, [
        {'name': 'Ada'},
      ]);
    },
  );
}
