import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:cockpit/app/cockpit/domain/contracts/terminal_status_server.dart';
import 'package:cockpit/app/core/domain/entities/harness.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:yaml/yaml.dart';

const agentSessionLimit = 7;

String agentTitle(String? raw, HarnessKind kind) {
  final text = raw ?? '';
  final query = RegExp(
    r'<user_query>(.*?)(?:</user_query>|$)',
    dotAll: true,
    caseSensitive: false,
  ).firstMatch(text);
  final clean = (query?.group(1) ?? text)
      .replaceAll(
        RegExp(
          r'<(manually_attached_skills|timestamp|image_files|project_context|cursor_commands|rules|environment_context|system-reminder|context)\b[^>]*>.*?(?:</\1>|$)',
          dotAll: true,
          caseSensitive: false,
        ),
        ' ',
      )
      .replaceAll(RegExp(r'</?[a-zA-Z_][\w:-]*(?:\s[^>]*)?/?>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (clean.isEmpty) return HarnessCatalog.specs[kind]!.label;
  return String.fromCharCodes(clean.runes.take(160));
}

typedef RecentAgentSession = ({
  String id,
  HarnessKind harness,
  String title,
  String cwd,
  String? tabId,
  DateTime activity,
});

extension AgentHistoryKind on AgentHarness {
  HarnessKind get kind => switch (this) {
    AgentHarness.codex => HarnessKind.codex,
    AgentHarness.claude => HarnessKind.claudeCode,
    AgentHarness.pi => HarnessKind.pi,
  };
}

extension AgentResume on HarnessKind {
  AgentHarness? get hook =>
      AgentHarness.values.where((a) => a.kind == this).firstOrNull;

  String? resume(String id) {
    if (!RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9_-]*$').hasMatch(id)) return null;
    return switch (this) {
      HarnessKind.cursor => 'cursor-agent --resume $id',
      HarnessKind.gitHubCopilot => 'copilot --resume=$id',
      HarnessKind.openCode => 'opencode --session $id',
      HarnessKind.antigravity => 'agy --conversation $id',
      _ => hook!.resumeCommand(id),
    };
  }
}

/// Read only local history metadata, off the Flutter thread. Each source can
/// be missing, locked, or from a different version of the corresponding CLI.
Future<List<RecentAgentSession>> readAgentHistory(
  Set<String> roots, {
  Map<String, String>? environment,
}) => Isolate.run(() {
  final env = environment ?? Platform.environment;
  final home = env['HOME'] ?? env['USERPROFILE'];
  if (home == null) return <RecentAgentSession>[];
  final result = <RecentAgentSession>[];
  final paths = roots.map(p.normalize).toSet();
  void add(
    HarnessKind kind,
    String id,
    String cwd,
    String? title,
    DateTime? time,
  ) {
    if (time == null ||
        !paths.contains(p.normalize(cwd)) ||
        kind.resume(id) == null) {
      return;
    }
    if (result.length == agentSessionLimit &&
        !time.isAfter(result.last.activity)) {
      return;
    }
    result.add((
      id: id,
      harness: kind,
      cwd: cwd,
      activity: time,
      tabId: null,
      title: agentTitle(title, kind),
    ));
    result.sort((a, b) => b.activity.compareTo(a.activity));
    if (result.length > agentSessionLimit) result.removeLast();
  }

  void query(
    String file,
    String sql,
    void Function(Row) visit, [
    List<Object?> params = const [],
  ]) {
    if (!File(file).existsSync()) return;
    try {
      final db = sqlite3.open(file, mode: OpenMode.readOnly);
      try {
        for (final row in db.select(sql, params)) {
          try {
            visit(row);
          } catch (_) {
            continue;
          }
        }
      } finally {
        db.close();
      }
    } on SqliteException {
      return;
    }
  }

  final codex = env['CODEX_HOME'] ?? p.join(home, '.codex');
  final placeholders = List.filled(paths.length, '?').join(',');
  query(
    p.join(codex, 'state_5.sqlite'),
    'SELECT id,cwd,title,updated_at FROM threads WHERE archived=0 AND cwd IN ($placeholders) ORDER BY updated_at DESC LIMIT $agentSessionLimit',
    (r) => add(
      HarnessKind.codex,
      r['id'],
      r['cwd'],
      r['title'],
      DateTime.fromMillisecondsSinceEpoch((r['updated_at'] as int) * 1000),
    ),
    paths.toList(),
  );
  final data = env['XDG_DATA_HOME'] ?? p.join(home, '.local', 'share');
  query(
    p.join(data, 'opencode', 'opencode.db'),
    'SELECT id,directory,title,time_updated FROM session WHERE parent_id IS NULL AND time_archived IS NULL AND directory IN ($placeholders) ORDER BY time_updated DESC LIMIT $agentSessionLimit',
    (r) => add(
      HarnessKind.openCode,
      r['id'],
      r['directory'],
      r['title'],
      DateTime.fromMillisecondsSinceEpoch(r['time_updated']),
    ),
    paths.toList(),
  );
  query(
    p.join(home, '.gemini', 'antigravity-cli', 'conversation_summaries.db'),
    'SELECT conversation_id,title,last_modified_time,workspace_uris '
    'FROM conversation_summaries WHERE json_valid(workspace_uris) AND EXISTS '
    '(SELECT 1 FROM json_each(workspace_uris) WHERE value IN ($placeholders)) '
    'ORDER BY last_modified_time DESC LIMIT $agentSessionLimit',
    (r) {
      for (final uri in jsonDecode(r['workspace_uris']) as List) {
        final cwd = Uri.parse(uri).toFilePath();
        if (!paths.contains(p.normalize(cwd))) continue;
        add(
          HarnessKind.antigravity,
          r['conversation_id'],
          cwd,
          r['title'],
          DateTime.tryParse(r['last_modified_time']),
        );
        break;
      }
    },
    paths.map((path) => Uri.file(path).toString()).toList(),
  );

  final files =
      <({File file, HarnessKind kind, String root, DateTime modified})>[];
  for (final root in paths) {
    final slug = root.replaceAll(RegExp('[^a-zA-Z0-9-]'), '-');
    final claude = env['CLAUDE_CONFIG_DIR'] ?? p.join(home, '.claude');
    final pi = env['PI_CODING_AGENT_DIR'] ?? p.join(home, '.pi', 'agent');
    final piSlug = root
        .replaceFirst(RegExp(r'^[/\\]'), '')
        .replaceAll(RegExp(r'[/\\:]'), '-');
    final cursor = p.join(
      home,
      '.cursor',
      'projects',
      slug.replaceAll(RegExp('-+'), '-').replaceAll(RegExp(r'^-|-$'), ''),
      'agent-transcripts',
    );
    final sources = {
      HarnessKind.claudeCode: p.join(claude, 'projects', slug),
      HarnessKind.pi: p.join(pi, 'sessions', '--$piSlug--'),
      HarnessKind.cursor: cursor,
    };
    for (final source in sources.entries) {
      for (final file in _transcripts(source.value, source.key)) {
        try {
          final modified = file.lastModifiedSync();
          if (result.length < agentSessionLimit ||
              modified.isAfter(result.last.activity)) {
            files.add((
              file: file,
              kind: source.key,
              root: root,
              modified: modified,
            ));
          }
        } catch (_) {
          continue;
        }
      }
    }
  }
  final copilot = env['COPILOT_HOME'] ?? p.join(home, '.copilot');
  for (final dir in _entries(
    p.join(copilot, 'session-state'),
  ).whereType<Directory>()) {
    try {
      final meta = loadYaml(
        File(p.join(dir.path, 'workspace.yaml')).readAsStringSync(),
      );
      final events = File(p.join(dir.path, 'events.jsonl'));
      if (!events.existsSync()) continue;
      add(
        HarnessKind.gitHubCopilot,
        meta['id'],
        meta['cwd'],
        meta['summary'],
        DateTime.tryParse(meta['updated_at'].toString()) ??
            events.lastModifiedSync(),
      );
    } catch (_) {
      continue;
    }
  }
  // Compare timestamps before opening any transcript. Stop as soon as
  // no remaining file can displace the seventh result across all agents.
  files.sort((a, b) => b.modified.compareTo(a.modified));
  for (final (:file, :kind, :root, :modified) in files) {
    if (result.length == agentSessionLimit &&
        !modified.isAfter(result.last.activity)) {
      break;
    }
    try {
      final records = _header(file);
      final session = records.where((r) => r['cwd'] is String).firstOrNull;
      if (session != null && p.normalize(session['cwd'] as String) != root) {
        continue;
      }
      final id = kind == HarnessKind.pi
          ? (session?['id'])
          : p.basenameWithoutExtension(file.path);
      if (id is! String) continue;
      String? title;
      for (final record in records) {
        final message = record['message'];
        if (message is! Map || (record['role'] ?? message['role']) != 'user') {
          continue;
        }
        final content = message['content'];
        title = content is String
            ? content
            : content is List
            ? content
                  .whereType<Map>()
                  .map((part) => part['text'])
                  .whereType<String>()
                  .join(' ')
            : null;
        if (agentTitle(title, kind) != HarnessCatalog.specs[kind]!.label) break;
      }
      add(kind, id, root, title, modified);
    } on FileSystemException {
      continue;
    }
  }
  return result;
});

List<FileSystemEntity> _entries(String path) {
  try {
    return Directory(path).listSync(followLinks: false);
  } on FileSystemException {
    return const [];
  }
}

Iterable<File> _transcripts(String path, HarnessKind kind) sync* {
  for (final item in _entries(path)) {
    if (item is File && item.path.endsWith('.jsonl')) yield item;
    if (kind == HarnessKind.cursor && item is Directory) {
      yield File(p.join(item.path, '${p.basename(item.path)}.jsonl'));
    }
  }
}

// Never load a full conversation just to obtain the first user message.
List<Map> _header(File file) {
  final input = file.openSync();
  try {
    final bytes = input.readSync(32768);
    final records = <Map>[];
    for (final line in const LineSplitter().convert(
      utf8.decode(bytes, allowMalformed: true),
    )) {
      try {
        final value = jsonDecode(line);
        if (value is Map) records.add(value);
      } on FormatException {
        continue;
      }
    }
    return records;
  } finally {
    input.closeSync();
  }
}
