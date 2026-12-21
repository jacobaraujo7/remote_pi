import 'dart:convert';
import 'dart:io';

import 'package:cockpit/app/cockpit/domain/contracts/db_connection_store.dart';
import 'package:cockpit/app/cockpit/domain/entities/db_connection.dart';

/// Conexões do workspace em `.cockpit/databases.json` (versionado) +
/// `.cockpit/databases.local.json` (gitignored, override por nome). Sem
/// varredura do repo: toda conexão é cadastrada (decisão de 2026-12-21).
class DbConnectionStoreImpl implements DbConnectionStore {
  const DbConnectionStoreImpl();

  static const _dirName = '.cockpit';
  static const _fileName = 'databases.json';
  static const _localFileName = 'databases.local.json';

  @override
  Future<List<DbConnection>> load(String workspaceRoot) async {
    final registered = await _readFile(
      File('$workspaceRoot/$_dirName/$_fileName'),
      DbConnectionOrigin.registered,
    );
    final local = await _readFile(
      File('$workspaceRoot/$_dirName/$_localFileName'),
      DbConnectionOrigin.local,
    );

    // Merge por nome: local sobrepõe registrado.
    final byName = <String, DbConnection>{
      for (final c in registered) c.name: c,
      for (final c in local) c.name: c,
    };
    // Alfabética, sempre: a ordem do arquivo não deve
    // definir a ordem da tela. Ver DbConnection.compareByName.
    return byName.values.toList()..sort(DbConnection.compareByName);
  }

  @override
  Future<void> save(
    String workspaceRoot,
    List<DbConnection> connections,
  ) async {
    final file = File('$workspaceRoot/$_dirName/$_fileName');
    await file.parent.create(recursive: true);
    await file.writeAsString(encodeDatabasesJson(connections));
  }

  /// Caminho do `databases.json` relativo à raiz do workspace. O writer remoto
  /// (plano 62) monta o caminho no HOST com isto, em vez de repetir a string.
  static const String databasesRelativePath = '$_dirName/$_fileName';

  /// Conteúdo do `databases.json` a partir de [connections]. Extraído do
  /// [save] para que o caminho remoto grave **byte a byte** o mesmo arquivo —
  /// duas serializações divergindo produziriam diff espúrio conforme o
  /// workspace fosse editado do cliente ou do host.
  static String encodeDatabasesJson(List<DbConnection> connections) {
    final registered =
        connections
            .where((c) => c.origin == DbConnectionOrigin.registered)
            .toList()
          // O arquivo também sai ordenado: ele é versionado, e gravar na ordem
          // da memória produzia diff de reordenação a cada salvamento.
          ..sort(DbConnection.compareByName);
    const encoder = JsonEncoder.withIndent('  ');
    return '${encoder.convert({
      'databases': [for (final c in registered) c.toJson()],
    })}\n';
  }

  Future<List<DbConnection>> _readFile(
    File file,
    DbConnectionOrigin origin,
  ) async {
    if (!await file.exists()) return const [];
    return parseDatabasesJson(await file.readAsString(), origin);
  }

  /// Parseia o conteúdo de um `databases.json` (`{databases:[...]}` ou lista
  /// crua) em conexões. Reusado pela leitura local e pela remota (plano 58,
  /// Wave 4: o arquivo vive no host).
  static List<DbConnection> parseDatabasesJson(
    String content,
    DbConnectionOrigin origin,
  ) {
    try {
      final decoded = jsonDecode(content);
      final list = decoded is Map ? decoded['databases'] : decoded;
      if (list is! List) return const [];
      final out = <DbConnection>[];
      for (final e in list) {
        if (e is! Map) continue;
        try {
          out.add(
            DbConnection.fromJson(Map<String, Object?>.from(e), origin: origin),
          );
        } on FormatException {
          continue; // entrada inválida não derruba as demais.
        }
      }
      return out;
    } on FormatException {
      return const []; // JSON quebrado → vazio; o usuário corrige no editor.
    }
  }
}
