import 'dart:io' show Platform;

import 'package:cockpit/app/core/utils/text_clipboard.dart';
import 'package:cockpit/app/cockpit/domain/entities/db_connection.dart';
import 'package:cockpit/app/cockpit/domain/services/neo4j_browse_service.dart';
import 'package:cockpit/app/cockpit/domain/entities/db_result.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/cockpit_viewmodel.dart';
import 'package:cockpit/app/cockpit/ui/viewmodels/database_viewmodel.dart';
import 'package:cockpit/app/cockpit/ui/widgets/confirm_dialog.dart';
import 'package:cockpit/app/cockpit/ui/widgets/db_connection_dialog.dart';
import 'package:cockpit/app/cockpit/ui/widgets/db_engine_icon.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/app/core/ui/widgets/app_menu.dart';
import 'package:cockpit/app/core/ui/widgets/app_tooltip.dart';
import 'package:cockpit/app/core/ui/widgets/hover_tap.dart';
import 'package:cockpit/app/cockpit/ui/db_error_message.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Corpo da aba **Database** do painel direito (plano 51, decisão E): conexões
/// do workspace — registradas (`.cockpit/databases.json`), locais e sqlites
/// detectados. "+" abre o popup de engine → dialog; clicar numa conexão edita
/// (o mesmo dialog).
class DbPanel extends StatefulWidget {
  const DbPanel({
    super.key,
    required this.workspaceId,
    required this.workspaceRoot,
  });

  final String workspaceId;
  final String workspaceRoot;

  @override
  State<DbPanel> createState() => _DbPanelState();
}

class _DbPanelState extends State<DbPanel> {
  @override
  void initState() {
    super.initState();
    _syncWorkspace();
  }

  @override
  void didUpdateWidget(DbPanel old) {
    super.didUpdateWidget(old);
    if (old.workspaceId != widget.workspaceId ||
        old.workspaceRoot != widget.workspaceRoot) {
      _syncWorkspace();
    }
  }

  void _syncWorkspace() {
    // Fora do build: setWorkspace notifica listeners ao terminar o load.
    final vm = context.read<DatabaseViewModel>();
    Future.microtask(
      () => vm.setWorkspace(
        widget.workspaceId,
        widget.workspaceRoot,
        force: true,
      ),
    );
  }

  Future<void> _add(BuildContext anchor) async {
    final vm = context.read<DatabaseViewModel>();
    final engine = await showAppMenu<DbEngine>(
      anchor,
      items: [
        for (final e in DbEngine.values)
          // LadybugDB não tem binário Windows na 0.1.0.
          if (e != DbEngine.ladybug || !Platform.isWindows)
            AppMenuItem(
              value: e,
              label: e.label,
              leading: DbEngineIcon(e, size: 15),
            ),
      ],
    );
    if (engine == null || !mounted) return;
    final result = await showDialog<DbConnectionDialogResult>(
      context: context,
      builder: (context) => DbConnectionDialog(engine: engine, viewModel: vm),
    );
    if (result?.connection == null) return;
    await vm.upsert(
      result!.connection!,
      password: result.password,
      sshPassphrase: result.sshPassphrase,
    );
  }

  /// Conexões expandidas (schema visível). Estado local do painel.
  final _expanded = <String>{};

  void _toggle(String name) => setState(() {
    if (!_expanded.remove(name)) _expanded.add(name);
  });

  /// Menu de contexto de uma conexão: Edit · Copy name · New .dbq · Delete
  /// (confirmado).
  Future<void> _contextMenu(BuildContext anchor, DbConnection conn) async {
    final tr = context.t.cockpit.dbPanel;
    final action = await showAppMenu<String>(
      anchor,
      items: [
        AppMenuItem(value: 'edit', label: tr.edit, icon: Icons.edit),
        // O nome é o identificador que a CLI usa (`--db <nome>`): copiar daqui
        // evita transcrever à mão pro prompt do agente.
        AppMenuItem(
          value: 'copy-name',
          label: tr.copyName,
          icon: Icons.content_copy,
        ),
        // "New query" só faz sentido pros SQL (abre tab `.dbq`). Redis abre a
        // tabela de chaves (plano 52); Mongo segue CLI-only.
        if (conn.engine.isSql)
          AppMenuItem(value: 'dbq', label: tr.newQuery, icon: Icons.add),
        if (conn.engine == DbEngine.redis)
          AppMenuItem(
            value: 'redis',
            label: tr.browseKeys,
            icon: Icons.grid_on_outlined,
          ),
        if (conn.engine.isCypher)
          AppMenuItem(
            value: 'neo4j',
            label: tr.openCypher,
            icon: Icons.hub_outlined,
          ),
        const AppMenuItem.divider(),
        AppMenuItem(
          value: 'delete',
          label: context.t.common.delete,
          icon: Icons.delete_outline,
          danger: true,
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'edit':
        await _edit(conn);
      case 'copy-name':
        await TextClipboardService.instance.write(
          conn.name,
          operation: 'db_panel',
        );
      case 'dbq':
        _newDbq(conn);
      case 'redis':
        context.read<CockpitViewModel>().openRedisBrowser(conn.name);
      case 'neo4j':
        context.read<CockpitViewModel>().openScratchCyq(connName: conn.name);
      case 'delete':
        await _delete(conn);
    }
  }

  Future<void> _edit(DbConnection conn) async {
    final vm = context.read<DatabaseViewModel>();
    final result = await showDialog<DbConnectionDialogResult>(
      context: context,
      builder: (context) =>
          DbConnectionDialog(engine: conn.engine, viewModel: vm, initial: conn),
    );
    if (result == null) return;
    if (result.deleted) {
      if (conn.origin == DbConnectionOrigin.registered) await vm.remove(conn);
      return;
    }
    if (result.connection != null) {
      // Editar uma "detected"/"local" salva como registrada (promoção).
      await vm.upsert(
        result.connection!,
        password: result.password,
        sshPassphrase: result.sshPassphrase,
        previousName: conn.name,
      );
    }
  }

  void _newDbq(DbConnection conn, {SchemaTable? table}) {
    // Untitled (VSCode-style): abre um buffer scratch — o arquivo só nasce no
    // primeiro save. Tabela → já preenche o SELECT (qualificada por schema).
    context.read<CockpitViewModel>().openScratchDbq(
      connName: conn.name,
      sql: table == null
          ? null
          : 'SELECT * FROM '
                '${DatabaseViewModel.qualifiedIdent(conn.engine, table.schema, table.name)} '
                'LIMIT 100;',
    );
  }

  Future<void> _delete(DbConnection conn) async {
    if (conn.origin != DbConnectionOrigin.registered) {
      // detected/local não moram no databases.json → nada a excluir.
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: context.t.cockpit.dbPanel.deleteConnectionTitle,
      message: context.t.cockpit.dbPanel.deleteConnectionMessage(
        name: conn.name,
      ),
      confirmLabel: context.t.common.delete,
      danger: true,
    );
    if (!ok || !mounted) return;
    await context.read<DatabaseViewModel>().remove(conn);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final vm = context.watch<DatabaseViewModel>();
    final conns = vm.connections;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 4),
          child: Row(
            children: [
              Text(
                context.t.cockpit.dbPanel.sectionDatabase,
                style: typo.label.copyWith(
                  fontSize: 10,
                  letterSpacing: 1.1,
                  color: colors.text3,
                ),
              ),
              const Spacer(),
              HoverTap(
                onTap: () => context.read<DatabaseViewModel>().reload(),
                padding: const EdgeInsets.all(3),
                child: Icon(Icons.refresh, size: 14, color: colors.text3),
              ),
              const SizedBox(width: 2),
              Builder(
                builder: (anchor) => HoverTap(
                  onTap: () => _add(anchor),
                  padding: const EdgeInsets.all(3),
                  child: Icon(Icons.add, size: 14, color: colors.text3),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: conns.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    context.t.cockpit.dbPanel.noConnections,
                    style: typo.label.copyWith(
                      fontSize: 11.5,
                      color: colors.text3,
                      height: 1.5,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  itemCount: conns.length,
                  itemBuilder: (context, i) => _ConnectionTile(
                    conn: conns[i],
                    expanded: _expanded.contains(conns[i].name),
                    onToggle: () => _toggle(conns[i].name),
                    onContextMenu: _contextMenu,
                    onNewQuery: (table) => _newDbq(conns[i], table: table),
                  ),
                ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.border)),
          ),
          child: Text(
            // Singular/plural em chaves separadas: em pt/es a palavra muda,
            // não só o sufixo.
            conns.length == 1
                ? context.t.cockpit.dbPanel.footerOne
                : context.t.cockpit.dbPanel.footer(n: conns.length),
            style: typo.label.copyWith(fontSize: 10.5, color: colors.text4),
          ),
        ),
      ],
    );
  }
}

/// Linha da conexão + (quando expandida) a árvore de schema lazy embaixo.
class _ConnectionTile extends StatelessWidget {
  const _ConnectionTile({
    required this.conn,
    required this.expanded,
    required this.onToggle,
    required this.onContextMenu,
    required this.onNewQuery,
  });

  final DbConnection conn;
  final bool expanded;
  final VoidCallback onToggle;
  final Future<void> Function(BuildContext anchor, DbConnection conn)
  onContextMenu;

  /// Cria um "New query" com SELECT * FROM <table>.
  final void Function(SchemaTable table) onNewQuery;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    // SQL expande a árvore de schema; Mongo expande as collections (plano
    // 53); Redis abre a tabela de chaves direto (plano 52).
    final browsable = conn.engine.isSql;
    final isRedis = conn.engine == DbEngine.redis;
    final isMongo = conn.engine == DbEngine.mongo;
    final isNeo4j = conn.engine.isCypher;
    final expandable = browsable || isMongo || isNeo4j;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: HoverTap(
            onTap: expandable
                ? onToggle
                : isRedis
                ? () => context.read<CockpitViewModel>().openRedisBrowser(
                    conn.name,
                  )
                : null,
            padding: const EdgeInsets.fromLTRB(4, 5, 6, 5),
            child: Row(
              children: [
                Icon(
                  expandable
                      ? (expanded ? Icons.expand_more : Icons.chevron_right)
                      : Icons.circle,
                  size: expandable ? 15 : 5,
                  color: colors.text4,
                ),
                SizedBox(width: expandable ? 2 : 7),
                DbEngineIcon(conn.engine, size: 13),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              conn.name,
                              overflow: TextOverflow.ellipsis,
                              style: typo.body.copyWith(
                                fontSize: 12.5,
                                color: colors.text2,
                              ),
                            ),
                          ),
                          if (conn.origin == DbConnectionOrigin.detected) ...[
                            const SizedBox(width: 6),
                            const _Chip('detected'),
                          ],
                          if (conn.origin == DbConnectionOrigin.local) ...[
                            const SizedBox(width: 6),
                            const _Chip('local'),
                          ],
                          // Desvios do default (read + visível): só eles
                          // ganham chip, senão vira ruído.
                          if (conn.access == DbAccess.readwrite) ...[
                            const SizedBox(width: 6),
                            const _Chip('rw'),
                          ],
                          if (!conn.agents) ...[
                            const SizedBox(width: 6),
                            const _Chip('no agents'),
                          ],
                        ],
                      ),
                      Text(
                        '${conn.engine.label} · ${conn.displayTarget}',
                        overflow: TextOverflow.ellipsis,
                        style: typo.mono.copyWith(
                          fontSize: 10,
                          color: colors.text4,
                        ),
                      ),
                    ],
                  ),
                ),
                Builder(
                  builder: (anchor) => HoverTap(
                    onTap: () => onContextMenu(anchor, conn),
                    padding: const EdgeInsets.all(3),
                    child: Icon(
                      Icons.more_horiz,
                      size: 14,
                      color: colors.text4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (expanded && browsable)
          _SchemaTree(conn: conn, onNewQuery: onNewQuery),
        if (expanded && isMongo) _MongoCollections(conn: conn),
        if (expanded && isNeo4j) _Neo4jSchema(conn: conn),
      ],
    );
  }
}

/// Árvore de tabelas → colunas de uma conexão, carregada sob demanda.
class _SchemaTree extends StatefulWidget {
  const _SchemaTree({required this.conn, required this.onNewQuery});
  final DbConnection conn;
  final void Function(SchemaTable table) onNewQuery;

  @override
  State<_SchemaTree> createState() => _SchemaTreeState();
}

class _SchemaTreeState extends State<_SchemaTree> {
  late Future<List<SchemaTable>> _tables;

  /// Tabelas abertas (colunas expandidas), chaveadas por schema+nome — nomes
  /// homônimos em schemas distintos não colidem.
  final _openTables = <String>{};

  /// Schemas recolhidos (só relevante quando há mais de um). Ausente = aberto.
  final _collapsedSchemas = <String>{};

  static String _key(SchemaTable t) => '${t.schema ?? ''}.${t.name}';

  @override
  void initState() {
    super.initState();
    _tables = context.read<DatabaseViewModel>().tables(widget.conn);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, bottom: 4),
      child: FutureBuilder<List<SchemaTable>>(
        future: _tables,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return _hint('Loading…');
          }
          if (snap.hasError) {
            return _hint(_errorMessage(context, snap.error), error: true);
          }
          final tables = snap.data ?? const [];
          if (tables.isEmpty) return _hint('No tables.');

          // Agrupa por schema só quando há mais de um distinto — caso comum
          // (public/dbo/database único, ou SQLite) segue lista plana como antes.
          final schemas = <String>{
            for (final t in tables)
              if (t.schema != null) t.schema!,
          };
          if (schemas.length <= 1) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [for (final t in tables) ..._tableRow(t)],
            );
          }

          final bySchema = <String, List<SchemaTable>>{};
          for (final t in tables) {
            bySchema.putIfAbsent(t.schema ?? '', () => []).add(t);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in bySchema.entries) ...[
                _schemaHeader(entry.key, entry.value.length),
                if (!_collapsedSchemas.contains(entry.key))
                  for (final t in entry.value) ..._tableRow(t, indent: true),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _schemaHeader(String schema, int count) {
    final colors = context.colors;
    final typo = context.typo;
    final collapsed = _collapsedSchemas.contains(schema);
    return HoverTap(
      onTap: () => setState(() {
        if (!_collapsedSchemas.remove(schema)) _collapsedSchemas.add(schema);
      }),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: Row(
        children: [
          Icon(
            collapsed ? Icons.chevron_right : Icons.expand_more,
            size: 13,
            color: colors.text4,
          ),
          const SizedBox(width: 3),
          Icon(Icons.folder_outlined, size: 11, color: colors.text4),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              schema.isEmpty ? '(default)' : schema,
              overflow: TextOverflow.ellipsis,
              style: typo.mono.copyWith(
                fontSize: 11,
                color: colors.text3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: typo.label.copyWith(fontSize: 10, color: colors.text4),
          ),
        ],
      ),
    );
  }

  List<Widget> _tableRow(SchemaTable t, {bool indent = false}) {
    final colors = context.colors;
    final typo = context.typo;
    final key = _key(t);
    final open = _openTables.contains(key);
    return [
      Padding(
        padding: EdgeInsets.only(left: indent ? 16 : 0),
        child: HoverTap(
          onTap: () => setState(() {
            if (!_openTables.remove(key)) _openTables.add(key);
          }),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Row(
            children: [
              Icon(
                open ? Icons.expand_more : Icons.chevron_right,
                size: 13,
                color: colors.text4,
              ),
              const SizedBox(width: 3),
              Icon(
                t.isView ? Icons.visibility_outlined : Icons.table_chart,
                size: 11,
                color: colors.text4,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  t.name,
                  overflow: TextOverflow.ellipsis,
                  style: typo.mono.copyWith(
                    fontSize: 11.5,
                    color: colors.text2,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              AppTooltip(
                message: context.t.cockpit.dbPanel.newQuery,
                child: HoverTap(
                  onTap: () => widget.onNewQuery(t),
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.add, size: 12, color: colors.text4),
                ),
              ),
            ],
          ),
        ),
      ),
      if (open)
        Padding(
          padding: EdgeInsets.only(left: indent ? 16 : 0),
          child: _ColumnList(
            conn: widget.conn,
            table: t.name,
            schema: t.schema,
          ),
        ),
    ];
  }

  Widget _hint(String text, {bool error = false}) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
    child: Text(
      text,
      style: context.typo.label.copyWith(
        fontSize: 10.5,
        color: error ? context.colors.error : context.colors.text4,
      ),
    ),
  );
}

/// Árvore Mongo de uma conexão (plano 53) — análogo do `_SchemaTree` SQL.
///
/// Quando a URL da conexão traz database, lista as collections dele direto.
/// Quando não traz (o caso do Atlas, `mongodb+srv://…/?…`), lista **todos** os
/// databases do deployment, cada um expansível nas suas collections: mostrar o
/// que existe é mais direto que pedir uma escolha antes de mostrar qualquer
/// coisa. Abrir uma collection fixa o database daquele ramo como o corrente da
/// conexão — é o que a tab do browser e o `cockpit mongo` do agente usam.
class _MongoCollections extends StatefulWidget {
  const _MongoCollections({required this.conn});
  final DbConnection conn;

  @override
  State<_MongoCollections> createState() => _MongoCollectionsState();
}

class _MongoCollectionsState extends State<_MongoCollections> {
  /// Databases do deployment (só quando a URL não fixa um).
  Future<List<String>>? _databases;

  /// Databases expandidos + suas collections, carregadas sob demanda.
  final _expanded = <String>{};
  final _collections = <String, Future<List<String>>>{};

  @override
  void initState() {
    super.initState();
    final vm = context.read<DatabaseViewModel>();
    if (vm.mongoNeedsDatabase(widget.conn)) {
      _databases = vm.mongoDatabases(widget.conn);
      // O database já escolhido antes nasce aberto: o fluxo de todo dia é
      // voltar na mesma base. Isso custa um `listCollections` especulativo
      // (~1.4s, quase todo em `open`) que entra na fila do engine à frente do
      // próximo clique — aceitável desde que o teardown do driver deixou de
      // cobrar 5s por comando (anaki_mongodb 0.1.7).
      final current = vm.mongoDatabase(widget.conn);
      if (current != null) _toggleDatabase(current);
    } else {
      _collections[''] = vm.collections(widget.conn);
      _expanded.add('');
    }
  }

  void _toggleDatabase(String database) {
    if (_expanded.remove(database)) return;
    _expanded.add(database);
    _collections[database] ??= context.read<DatabaseViewModel>().collections(
      widget.conn,
      database: database.isEmpty ? null : database,
    );
  }

  /// Abrir uma collection fixa o database do ramo: a tab e a CLI resolvem o
  /// alvo pela conexão, não pelo nó clicado.
  Future<void> _open(String database, String collection) async {
    final vm = context.read<DatabaseViewModel>();
    final cockpit = context.read<CockpitViewModel>();
    if (database.isNotEmpty && vm.mongoDatabase(widget.conn) != database) {
      await vm.selectMongoDatabase(widget.conn, database);
    }
    cockpit.openMongoBrowser(widget.conn.name, collection);
  }

  @override
  Widget build(BuildContext context) {
    final databases = _databases;
    return Padding(
      padding: const EdgeInsets.only(left: 20, bottom: 4),
      child: databases == null
          // URL com database: um nível só, como sempre foi.
          ? _collectionList('')
          : FutureBuilder<List<String>>(
              future: databases,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return _hint('Loading…');
                }
                if (snap.hasError) {
                  return _hint(_errorMessage(context, snap.error), error: true);
                }
                final names = snap.data ?? const [];
                if (names.isEmpty) return _hint('No databases.');
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [for (final name in names) _databaseNode(name)],
                );
              },
            ),
    );
  }

  Widget _databaseNode(String database) {
    final colors = context.colors;
    final typo = context.typo;
    final open = _expanded.contains(database);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HoverTap(
          onTap: () => setState(() => _toggleDatabase(database)),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Row(
            children: [
              Icon(
                open ? Icons.expand_more : Icons.chevron_right,
                size: 13,
                color: colors.text4,
              ),
              const SizedBox(width: 2),
              Icon(Icons.storage, size: 11, color: colors.text4),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  database,
                  overflow: TextOverflow.ellipsis,
                  style: typo.mono.copyWith(
                    fontSize: 11.5,
                    color: colors.text2,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.only(left: 15),
            child: _collectionList(database),
          ),
      ],
    );
  }

  Widget _collectionList(String database) {
    final colors = context.colors;
    final typo = context.typo;
    final pending = _collections[database];
    if (pending == null) return const SizedBox.shrink();
    return FutureBuilder<List<String>>(
      future: pending,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return _hint('Loading…');
        }
        if (snap.hasError) {
          return _hint(_errorMessage(context, snap.error), error: true);
        }
        final names = snap.data ?? const [];
        if (names.isEmpty) return _hint('No collections.');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final name in names)
              HoverTap(
                onTap: () => _open(database, name),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                child: Row(
                  children: [
                    Icon(Icons.data_object, size: 11, color: colors.text4),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                        style: typo.mono.copyWith(
                          fontSize: 11.5,
                          color: colors.text2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _hint(String text, {bool error = false}) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
    child: Text(
      text,
      style: context.typo.label.copyWith(
        fontSize: 10.5,
        color: error ? context.colors.error : context.colors.text4,
      ),
    ),
  );
}

/// Árvore Neo4j de uma conexão: labels de nó e tipos de relacionamento, lidos
/// via `CALL db.labels()`/`db.relationshipTypes()`. Clicar abre (ou foca) a
/// tab Cypher da conexão com um `MATCH … LIMIT 25` semeado — mesmo gesto do
/// "New query" SQL.
class _Neo4jSchema extends StatefulWidget {
  const _Neo4jSchema({required this.conn});
  final DbConnection conn;

  @override
  State<_Neo4jSchema> createState() => _Neo4jSchemaState();
}

class _Neo4jSchemaState extends State<_Neo4jSchema> {
  late Future<({List<String> labels, List<String> types})> _schema;

  @override
  void initState() {
    super.initState();
    _schema = context.read<DatabaseViewModel>().neo4jSchema(widget.conn);
  }

  /// Cria um `.cyq` na raiz do workspace com a query semeada e abre. Arquivo,
  /// não buffer: o agente lê/edita o mesmo documento que o humano vê.
  Future<void> _open(String name, String cypher) async {
    final db = context.read<DatabaseViewModel>();
    final cockpit = context.read<CockpitViewModel>();
    final path = await db.createCyq(widget.conn, cypher: cypher, base: name);
    if (path == null || !mounted) return;
    await cockpit.openFile(path, isPreview: false);
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.t.cockpit.dbPanel;
    return Padding(
      padding: const EdgeInsets.only(left: 20, bottom: 4),
      child: FutureBuilder<({List<String> labels, List<String> types})>(
        future: _schema,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return _hint(tr.neo4jLoading);
          }
          if (snap.hasError) {
            return _hint(_errorMessage(context, snap.error), error: true);
          }
          final data = snap.data;
          final labels = data?.labels ?? const <String>[];
          final types = data?.types ?? const <String>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section(tr.neo4jLabels),
              if (labels.isEmpty) _hint(tr.neo4jNoLabels),
              for (final l in labels)
                _node(
                  Icons.label_outline,
                  l,
                  () => _open(l, Neo4jBrowseService.labelQuery(l)),
                ),
              _section(tr.neo4jRelationshipTypes),
              if (types.isEmpty) _hint(tr.neo4jNoRelationshipTypes),
              for (final t in types)
                _node(
                  Icons.arrow_right_alt,
                  t,
                  () => _open(t, Neo4jBrowseService.relationshipQuery(t)),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _section(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 5, 4, 2),
    child: Text(
      text.toUpperCase(),
      style: context.typo.label.copyWith(
        fontSize: 9.5,
        letterSpacing: 0.6,
        color: context.colors.text4,
      ),
    ),
  );

  Widget _node(IconData icon, String name, VoidCallback onTap) {
    final colors = context.colors;
    final typo = context.typo;
    return HoverTap(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 11, color: colors.text4),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
              style: typo.mono.copyWith(fontSize: 11.5, color: colors.text2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hint(String text, {bool error = false}) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
    child: Text(
      text,
      style: context.typo.label.copyWith(
        fontSize: 10.5,
        color: error ? context.colors.error : context.colors.text4,
      ),
    ),
  );
}

class _ColumnList extends StatefulWidget {
  const _ColumnList({required this.conn, required this.table, this.schema});
  final DbConnection conn;
  final String table;
  final String? schema;

  @override
  State<_ColumnList> createState() => _ColumnListState();
}

class _ColumnListState extends State<_ColumnList> {
  late final Future<List<SchemaColumn>> _cols;

  @override
  void initState() {
    super.initState();
    _cols = context.read<DatabaseViewModel>().columns(
      widget.conn,
      widget.table,
      schema: widget.schema,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    return Padding(
      padding: const EdgeInsets.only(left: 22),
      child: FutureBuilder<List<SchemaColumn>>(
        future: _cols,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 6),
              child: Text(
                'Loading…',
                style: typo.label.copyWith(fontSize: 10, color: colors.text4),
              ),
            );
          }
          final cols = snap.data ?? const [];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final c in cols)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 1.5,
                    horizontal: 6,
                  ),
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          c.name,
                          overflow: TextOverflow.ellipsis,
                          style: typo.mono.copyWith(
                            fontSize: 11,
                            color: colors.text2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        c.type,
                        style: typo.mono.copyWith(
                          fontSize: 9.5,
                          color: colors.text4,
                        ),
                      ),
                      if (c.primaryKey) ...[
                        const SizedBox(width: 5),
                        Text(
                          'PK',
                          style: typo.label.copyWith(
                            fontSize: 8.5,
                            color: colors.accent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

String _errorMessage(BuildContext context, Object? e) =>
    e is DbQueryException ? dbErrorMessage(context, e) : e.toString();

class _Chip extends StatelessWidget {
  const _Chip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: colors.border2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: context.typo.label.copyWith(fontSize: 9.5, color: colors.text3),
      ),
    );
  }
}
