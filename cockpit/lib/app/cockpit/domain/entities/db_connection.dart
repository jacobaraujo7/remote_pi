import 'package:cockpit_core/cockpit_core.dart';

/// Engine de banco suportado pela DB tab (plano 51). A ordem é a do popup do
/// "+" no painel Database; novos engines (MSSQL…) entram aqui + no registry.
enum DbEngine {
  sqlite,
  postgres,
  mysql,
  mssql,
  redis,
  mongo,
  neo4j,
  ladybug,
  grafeo;

  /// Label user-facing (inglês, regra do app).
  String get label => switch (this) {
    DbEngine.sqlite => 'SQLite',
    DbEngine.postgres => 'Postgres',
    DbEngine.mysql => 'MySQL',
    DbEngine.mssql => 'SQL Server',
    DbEngine.redis => 'Redis',
    DbEngine.mongo => 'MongoDB',
    DbEngine.neo4j => 'Neo4j',
    DbEngine.ladybug => 'LadybugDB',
    DbEngine.grafeo => 'Grafeo',
  };

  /// Porta default do engine (0 = não se aplica).
  int get defaultPort => switch (this) {
    DbEngine.sqlite => 0,
    DbEngine.postgres => 5432,
    DbEngine.mysql => 3306,
    DbEngine.mssql => 1433,
    DbEngine.redis => 6379,
    DbEngine.mongo => 27017,
    DbEngine.neo4j => 7687,
    DbEngine.ladybug => 0,
    DbEngine.grafeo => 0,
  };

  /// Engines SQL (query tabular + `.dbq` + árvore de schema no painel). Os
  /// não-SQL têm tab própria: tabela de chaves (Redis), collection browser
  /// (Mongo) e query Cypher (Neo4j).
  bool get isSql => switch (this) {
    DbEngine.sqlite ||
    DbEngine.postgres ||
    DbEngine.mysql ||
    DbEngine.mssql => true,
    DbEngine.redis ||
    DbEngine.mongo ||
    DbEngine.neo4j ||
    DbEngine.ladybug ||
    DbEngine.grafeo => false,
  };

  /// Engines de arquivo local (sem host/porta/senha): o dialog pede um path,
  /// relativo à raiz do workspace quando dentro dela.
  bool get isFile =>
      this == DbEngine.sqlite ||
      this == DbEngine.ladybug ||
      this == DbEngine.grafeo;

  /// Engines que falam Cypher (tab `.cyq`, `cockpit neo4j`, view de grafo).
  bool get isCypher =>
      this == DbEngine.neo4j ||
      this == DbEngine.ladybug ||
      this == DbEngine.grafeo;

  /// Engines que aceitam túnel SSH (plano 54): todos menos SQLite, que é
  /// arquivo local — "SQLite remoto" seria sshfs, explicitamente não-objetivo.
  bool get supportsSshTunnel => !isFile;

  /// Scheme da URL (difere do [name] no Mongo: `mongodb://`; no Neo4j é o
  /// `bolt://` do protocolo, não o nome do produto).
  String get scheme => switch (this) {
    DbEngine.mongo => 'mongodb',
    DbEngine.neo4j => 'bolt',
    _ => name,
  };

  /// Schemes do Neo4j: `bolt`/`neo4j` crus, `+s` (TLS) e `+ssc` (TLS sem
  /// verificar o certificado). `neo4j://` é roteado (cluster) — o driver
  /// aceita, mas o conector não cobre com testes.
  static const neo4jSchemes = {
    'bolt',
    'bolt+s',
    'bolt+ssc',
    'neo4j',
    'neo4j+s',
    'neo4j+ssc',
  };

  static DbEngine? fromScheme(String scheme) {
    // Atlas/SRV: variante oficial do scheme Mongo (DNS seed list).
    if (scheme == 'mongodb+srv') return DbEngine.mongo;
    // Redis sobre TLS: o "liga TLS" do Redis é o scheme, não query param.
    if (scheme == 'rediss') return DbEngine.redis;
    // Neo4j liga TLS pelo scheme também (`bolt+s`, `bolt+ssc`, …).
    if (neo4jSchemes.contains(scheme)) return DbEngine.neo4j;
    for (final e in DbEngine.values) {
      if (e.scheme == scheme) return e;
    }
    return null;
  }
}

/// Modo de acesso da conexão pro caminho **dos agentes (CLI)** — a GUI não é
/// gated (humano clicando é intencional). `read` é o default: escrever via
/// `cockpit db execute` exige opt-in explícito no cadastro.
enum DbAccess {
  /// Só leitura via CLI: `db execute` recusado e `db query`/`db run` passam
  /// pelo gate de statement (SELECT-like apenas).
  read,

  /// Leitura e escrita liberadas via CLI.
  readwrite;

  static DbAccess fromName(String? name) =>
      name == 'readwrite' ? DbAccess.readwrite : DbAccess.read;
}

/// De onde a conexão veio — decide o que o `save()` do store persiste e o
/// chip do painel ("local"). Não há detecção automática de arquivos no
/// workspace (removida em 2026-12-21): toda conexão é cadastrada.
enum DbConnectionOrigin {
  /// `.cockpit/databases.json` (versionado).
  registered,

  /// `.cockpit/databases.local.json` (gitignored, merge por cima).
  local,
}

/// Sentinela do [DbConnection.copyWith] pra distinguir "não mexe no túnel" de
/// "remove o túnel" (`null` explícito) num parâmetro nullable.
const Object _unset = Object();

/// Uma conexão de banco do workspace. A forma canônica de armazenamento é a
/// **URL** (`sqlite:./app.db`, `postgres://user@host:5432/db?sslmode=require`)
/// — particularidades por engine viajam como query params. **Nunca** carrega
/// senha: o valor mora no cofre do SO (`DbSecrets`), aqui só o flag
/// [savePassword].
class DbConnection {
  const DbConnection({
    required this.name,
    required this.engine,
    required this.url,
    this.savePassword = false,
    this.origin = DbConnectionOrigin.registered,
    this.access = DbAccess.read,
    this.agents = true,
    this.ssh,
  });

  /// Ordem canônica de uma lista de conexões: alfabética por nome, insensível
  /// a caixa.
  ///
  /// A lista NÃO segue ordem de gravação: salvar uma conexão fazia ela pular de
  /// lugar (ou ir pro fim), e o painel inteiro parecia embaralhar sozinho. Como
  /// a origem (registrada/local/detectada) só vira um selo na linha, e não uma
  /// seção, alfabética é a única ordem estável e previsível aqui.
  ///
  /// Desempate pelo nome cru: dois nomes que só diferem na caixa precisam de
  /// ordem determinística, senão a lista muda entre execuções.
  static int compareByName(DbConnection a, DbConnection b) {
    final byLower = a.name.toLowerCase().compareTo(b.name.toLowerCase());
    return byLower != 0 ? byLower : a.name.compareTo(b.name);
  }

  /// Conexão sqlite a partir de um path (registrada ou detectada).
  factory DbConnection.sqlite(
    String name,
    String path, {
    DbConnectionOrigin origin = DbConnectionOrigin.registered,
    DbAccess access = DbAccess.read,
    bool agents = true,
  }) => DbConnection.file(
    DbEngine.sqlite,
    name,
    path,
    origin: origin,
    access: access,
    agents: agents,
  );

  /// Conexão de engine de arquivo ([DbEngine.isFile]) a partir de um path:
  /// URL `<scheme>:<path>` (`sqlite:./app.db`, `ladybug:./graph.lbug`,
  /// `grafeo:./graph.grafeo`).
  factory DbConnection.file(
    DbEngine engine,
    String name,
    String path, {
    DbConnectionOrigin origin = DbConnectionOrigin.registered,
    DbAccess access = DbAccess.read,
    bool agents = true,
  }) {
    assert(engine.isFile);
    return DbConnection(
      name: name,
      engine: engine,
      url: '${engine.scheme}:$path',
      origin: origin,
      access: access,
      agents: agents,
    );
  }

  /// Conexão de rede (postgres/mysql) a partir dos campos do dialog.
  /// [password] embute `user:senha@` na URL — o caminho de quem NÃO usa o
  /// cofre (savePassword off): a senha vive em texto plano no
  /// `databases.json`, escolha consciente do usuário.
  factory DbConnection.network({
    required String name,
    required DbEngine engine,
    required String host,
    int? port,
    required String database,
    String user = '',
    String? password,
    bool savePassword = false,
    DbConnectionOrigin origin = DbConnectionOrigin.registered,
    DbAccess access = DbAccess.read,
    bool agents = true,
    bool srv = false,
    String query = '',
    bool tls = false,
    SshTunnelConfig? ssh,
  }) {
    // SRV (Atlas): scheme `mongodb+srv` e URL sem porta (proibida no formato).
    // Redis (`rediss://`) e Neo4j (`bolt+s://`) ligam TLS pelo scheme, os
    // demais por query param.
    final scheme = srv
        ? 'mongodb+srv'
        : switch (engine) {
            DbEngine.redis when tls => 'rediss',
            DbEngine.neo4j when tls => 'bolt+s',
            _ => engine.scheme,
          };
    final p = srv ? '' : ':${port ?? engine.defaultPort}';
    final q = _mergeTlsQuery(engine, query, tls: tls, srv: srv);
    final hasPass = password != null && password.isNotEmpty;
    final auth = user.isEmpty && !hasPass
        ? ''
        : '${Uri.encodeComponent(user)}'
              '${hasPass ? ':${Uri.encodeComponent(password)}' : ''}@';
    return DbConnection(
      name: name,
      engine: engine,
      url: '$scheme://$auth$host$p/${Uri.encodeComponent(database)}$q',
      savePassword: savePassword,
      origin: origin,
      access: access,
      agents: agents,
      ssh: ssh,
    );
  }

  /// Reconstrói do JSON do `databases.json` (`{name, url, savePassword?}`).
  /// Lança [FormatException] em URL de engine desconhecido.
  factory DbConnection.fromJson(
    Map<String, Object?> json, {
    DbConnectionOrigin origin = DbConnectionOrigin.registered,
  }) {
    final url = _normalizeUrl(json['url'] as String? ?? '');
    return DbConnection(
      name: json['name'] as String? ?? '',
      engine: _engineFromUrl(url),
      url: url,
      savePassword: json['savePassword'] as bool? ?? false,
      origin: origin,
      // Ausente no JSON legado → read (seguro por padrão; escrever é opt-in).
      access: DbAccess.fromName(json['access'] as String?),
      agents: json['agents'] as bool? ?? true,
      // Ausente (todo databases.json pré-plano 54) → conexão TCP direta.
      ssh: SshTunnelConfig.fromJson(json['ssh']),
    );
  }

  final String name;
  final DbEngine engine;
  final String url;
  final bool savePassword;
  final DbConnectionOrigin origin;

  /// Modo de acesso do caminho dos agentes (CLI). Ver [DbAccess].
  final DbAccess access;

  /// `false` = invisível/recusada na CLI (`db list` omite, comandos falham);
  /// GUI (painel, tab `.dbq`, browsers) segue vendo normalmente.
  final bool agents;

  /// Túnel SSH opcional (plano 54). `null` = TCP direto. Quando presente,
  /// [host]/[port] passam a ser resolvidos **a partir do bastion** — é por
  /// isso que `localhost` numa conexão tunelada significa o localhost *do
  /// servidor SSH*, não o da máquina do usuário.
  final SshTunnelConfig? ssh;

  bool get hasSshTunnel => ssh != null;

  /// Path do arquivo sqlite (só [DbEngine.sqlite]); relativo à raiz do
  /// workspace quando registrado assim.
  String get sqlitePath => filePath;

  /// Path do arquivo de um engine de arquivo ([DbEngine.isFile]); relativo à
  /// raiz do workspace quando registrado assim.
  String get filePath {
    final prefix = '${engine.scheme}:';
    return url.startsWith(prefix) ? url.substring(prefix.length) : url;
  }

  Uri get _uri => Uri.parse(url);
  String get host => _uri.host;
  int get port => _uri.hasPort ? _uri.port : engine.defaultPort;
  String get database => _uri.pathSegments.isEmpty
      ? ''
      : Uri.decodeComponent(_uri.pathSegments.first);

  /// Só a parte de usuário do userinfo — NUNCA o trecho `:senha` (URLs
  /// editadas na mão podem trazê-lo; incluí-lo aqui gerava username com senha
  /// embutida e senha com `:` extra no wire — handoff 2026-07-18).
  String get user {
    final ui = _uri.userInfo;
    if (ui.isEmpty) return '';
    final ix = ui.indexOf(':');
    return Uri.decodeComponent(ix < 0 ? ui : ui.substring(0, ix));
  }

  /// Senha embutida na URL (`user:senha@`), se houver — fallback de resolução
  /// quando não há senha no cofre. Nunca escrita de volta pelo app.
  String? get urlPassword {
    final ui = _uri.userInfo;
    final ix = ui.indexOf(':');
    return ix < 0 ? null : Uri.decodeComponent(ui.substring(ix + 1));
  }

  /// URL Mongo em formato SRV (Atlas, `mongodb+srv://`) — sem porta na URL e
  /// resolução por DNS seed list. Preservado no round-trip do dialog.
  bool get isSrv => url.startsWith('mongodb+srv://');

  /// Query string da URL (`retryWrites=true&...`) — preservada na edição.
  String get urlQuery => _uri.query;

  /// Se a conexão está configurada com TLS — o que o switch "Use SSL/TLS" do
  /// dialog lê/escreve. A representação é por engine: query param (Postgres/
  /// MySQL/MSSQL/Mongo) ou scheme (`rediss://`); SRV implica TLS.
  bool get useTls => switch (engine) {
    DbEngine.sqlite || DbEngine.ladybug || DbEngine.grafeo => false,
    DbEngine.redis => url.startsWith('rediss://'),
    DbEngine.neo4j =>
      _uri.scheme.endsWith('+s') || _uri.scheme.endsWith('+ssc'),
    DbEngine.mongo =>
      isSrv ||
          _uri.queryParameters['tls'] == 'true' ||
          _uri.queryParameters['ssl'] == 'true',
    DbEngine.postgres => const {
      'require',
      'verify-ca',
      'verify-full',
    }.contains(_uri.queryParameters['sslmode']),
    DbEngine.mysql => const {
      'REQUIRED',
      'VERIFY_CA',
      'VERIFY_IDENTITY',
    }.contains((_uri.queryParameters['ssl-mode'] ?? '').toUpperCase()),
    DbEngine.mssql => _uri.queryParameters['encrypt'] == 'true',
  };

  /// Alvo curto pra exibição na lista do painel (path ou host:porta; SRV não
  /// tem porta).
  String get displayTarget =>
      engine.isFile ? filePath : (isSrv ? host : '$host:$port');

  Map<String, Object?> toJson() => {
    'name': name,
    'url': url,
    // Sempre explícito (true E false): omitir no false deixava o arquivo com
    // o `savePassword: true` antigo quando o usuário desligava o switch.
    // Mesma regra pra access/agents.
    'savePassword': savePassword,
    'access': access.name,
    'agents': agents,
    // Chave ausente (e não `null`) quando não há túnel: `save()` reescreve a
    // entrada inteira, então remover o túnel remove o bloco do arquivo.
    if (ssh != null) 'ssh': ssh!.toJson(),
  };

  /// [ssh] segue a sentinela [_unset]: omitido preserva o túnel atual, `null`
  /// explícito remove.
  DbConnection copyWith({
    String? name,
    String? url,
    bool? savePassword,
    DbAccess? access,
    bool? agents,
    Object? ssh = _unset,
  }) => DbConnection(
    name: name ?? this.name,
    engine: url == null ? engine : _engineFromUrl(url),
    url: url ?? this.url,
    savePassword: savePassword ?? this.savePassword,
    origin: origin,
    access: access ?? this.access,
    agents: agents ?? this.agents,
    ssh: identical(ssh, _unset) ? this.ssh : ssh as SshTunnelConfig?,
  );

  /// Cópia que roteia o driver por um **proxy SOCKS5** local, preservando a
  /// URL original — host, SRV e todo o resto ficam como estão.
  ///
  /// É o caminho do Mongo: como o driver descobre os membros do replica set
  /// pelo `hello` e passa a discar os hostnames reais, redirecionar host/port
  /// (o [withEndpoint]) não alcança os outros nós. Com proxy, é o driver que
  /// escolhe o destino e o túnel só roteia — `mongodb+srv://` inclusive.
  ///
  /// Requer o driver com suporte a SOCKS5 (`proxyHost`/`proxyPort` da spec dos
  /// drivers MongoDB). Sem ele, o próprio driver recusa a opção — falha alta,
  /// nunca conexão direta silenciosa.
  DbConnection withSocksProxy(String proxyHost, int proxyPort) {
    final uri = _uri;
    final params = Map<String, String>.of(uri.queryParameters)
      ..['proxyHost'] = proxyHost
      ..['proxyPort'] = '$proxyPort';
    return DbConnection(
      name: name,
      engine: engine,
      url: uri.replace(queryParameters: params).toString(),
      savePassword: savePassword,
      origin: origin,
      access: access,
      agents: agents,
    );
  }

  /// Cópia apontando pra outro endpoint TCP, preservando scheme, userinfo,
  /// database e query params. É o que o [DbQueryService] usa pra redirecionar
  /// a conexão à ponta local do túnel — o driver recebe uma URL normal e não
  /// sabe que há SSH no caminho.
  ///
  /// O túnel **não** viaja na cópia: a conexão redirecionada já *está* dentro
  /// dele, e carregá-lo adiante convidaria a tunelar o túnel.
  DbConnection withEndpoint(String host, int port) {
    final rebuilt = _uri.replace(host: host, port: port).toString();
    return DbConnection(
      name: name,
      engine: engine,
      url: rebuilt,
      savePassword: savePassword,
      origin: origin,
      access: access,
      agents: agents,
    );
  }

  /// Query param que liga TLS por engine (`null` = não é por query: Redis é
  /// pelo scheme `rediss://`, Neo4j pelo `bolt+s://`, sqlite não tem TLS).
  static (String, String)? _tlsParam(DbEngine engine) => switch (engine) {
    DbEngine.postgres => ('sslmode', 'require'),
    DbEngine.mysql => ('ssl-mode', 'REQUIRED'),
    DbEngine.mssql => ('encrypt', 'true'),
    DbEngine.mongo => ('tls', 'true'),
    DbEngine.sqlite ||
    DbEngine.redis ||
    DbEngine.neo4j ||
    DbEngine.ladybug ||
    DbEngine.grafeo => null,
  };

  /// Reconstrói a query string preservando os params existentes e aplicando o
  /// switch de TLS: ON grava o param do engine, OFF o remove (default do
  /// driver). SRV já implica TLS — não escreve param redundante.
  static String _mergeTlsQuery(
    DbEngine engine,
    String query, {
    required bool tls,
    required bool srv,
  }) {
    final map = query.isEmpty
        ? <String, String>{}
        : Map.of(Uri.splitQueryString(query));
    final param = _tlsParam(engine);
    if (param != null) map.remove(param.$1);
    if (engine == DbEngine.mongo) map.remove('ssl'); // alias legado do tls
    if (tls && !srv && param != null) map[param.$1] = param.$2;
    if (map.isEmpty) return '';
    final pairs = map.entries.map(
      (e) =>
          '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
    );
    return '?${pairs.join('&')}';
  }

  /// Torna parseável uma URL editada na mão com senha SEM percent-encoding
  /// (`user:8nJM9g8%?FC(@host` → o `Uri.parse` lê a senha como porta e
  /// estoura). Se o parse estrito falha, re-encoda o userinfo (trecho até o
  /// último `@` da authority) e revalida; ainda inválida → o
  /// [FormatException] sobe e a entrada é pulada pelo store.
  static String _normalizeUrl(String url) {
    try {
      Uri.parse(url);
      return url;
    } on FormatException {
      final sep = url.indexOf('://');
      if (sep < 0) rethrow;
      final start = sep + 3;
      final pathIx = url.indexOf('/', start);
      final authority = pathIx < 0
          ? url.substring(start)
          : url.substring(start, pathIx);
      final at = authority.lastIndexOf('@');
      if (at < 0) rethrow; // sem userinfo — o problema é outro
      final userinfo = authority.substring(0, at);
      final colon = userinfo.indexOf(':');
      final user = colon < 0 ? userinfo : userinfo.substring(0, colon);
      final pass = colon < 0 ? null : userinfo.substring(colon + 1);
      final enc = pass == null
          ? Uri.encodeComponent(user)
          : '${Uri.encodeComponent(user)}:${Uri.encodeComponent(pass)}';
      final rebuilt =
          url.substring(0, start) +
          enc +
          authority.substring(at) +
          (pathIx < 0 ? '' : url.substring(pathIx));
      Uri.parse(rebuilt); // valida; inválida ainda → FormatException sobe
      return rebuilt;
    }
  }

  static DbEngine _engineFromUrl(String url) {
    if (url.startsWith('sqlite:')) return DbEngine.sqlite;
    if (url.startsWith('ladybug:')) return DbEngine.ladybug;
    if (url.startsWith('grafeo:')) return DbEngine.grafeo;
    final engine = DbEngine.fromScheme(Uri.parse(url).scheme);
    if (engine == null) {
      throw FormatException('Unsupported database URL: $url');
    }
    return engine;
  }
}
