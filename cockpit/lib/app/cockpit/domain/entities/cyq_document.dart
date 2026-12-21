/// Um arquivo `.cyq`: frontmatter em comentários Cypher + corpo Cypher puro.
///
/// ```cypher
/// // db: graph
/// // params: {"min": 30}
/// MATCH (p:Person) WHERE p.age > $min RETURN p.name AS name;
/// ```
///
/// Mesmo contrato do `.dbq`: o frontmatter é a **persistência** da tab
/// (conexão escolhida no popup, parâmetros nomeados) e o editor mostra só o
/// [cypher]. Parse conservador — só o bloco inicial de linhas
/// `// <chave-conhecida>: <valor>`; a primeira que não casar já é corpo.
/// Round-trip estável: `parse(serialize(d)) == d`.
class CyqDocument {
  const CyqDocument({this.db, this.params, required this.cypher});

  /// Nome da conexão registrada (`// db: <nome>`); null = tab pede picker.
  final String? db;

  /// JSON (uma linha) dos parâmetros nomeados (`// params: {...}`); null =
  /// sem parâmetros. Guardado como texto: quem valida é quem executa.
  final String? params;

  /// Corpo Cypher, sem o frontmatter.
  final String cypher;

  static final _keyLine = RegExp(r'^//\s*([a-z][a-z0-9-]*)\s*:\s*(.*?)\s*$');
  static const _knownKeys = {'db', 'params'};

  static CyqDocument parse(String content) {
    final lines = content.split('\n');
    String? db;
    String? params;
    var bodyStart = 0;
    for (final line in lines) {
      final m = _keyLine.firstMatch(line);
      if (m == null || !_knownKeys.contains(m.group(1))) break;
      switch (m.group(1)) {
        case 'db':
          db = m.group(2)!.isEmpty ? null : m.group(2);
        case 'params':
          params = m.group(2)!.isEmpty ? null : m.group(2);
      }
      bodyStart++;
    }
    if (bodyStart > 0 && bodyStart < lines.length && lines[bodyStart].isEmpty) {
      bodyStart++;
    }
    return CyqDocument(
      db: db,
      params: params,
      cypher: lines.sublist(bodyStart).join('\n'),
    );
  }

  /// Reconstrói o conteúdo (frontmatter + linha em branco + Cypher).
  String serialize() {
    final head = StringBuffer();
    if (db != null) head.writeln('// db: $db');
    if (params != null) head.writeln('// params: $params');
    if (head.isEmpty) return cypher;
    return '$head\n$cypher';
  }

  @override
  bool operator ==(Object other) =>
      other is CyqDocument &&
      other.db == db &&
      other.params == params &&
      other.cypher == cypher;

  @override
  int get hashCode => Object.hash(db, params, cypher);
}
