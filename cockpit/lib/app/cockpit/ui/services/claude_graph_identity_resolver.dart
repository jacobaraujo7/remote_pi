import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show visibleForTesting;

/// Recovers a Claude session's own address from its ListAgents result.
/// Message text and the other agents in that result are never returned.
class ClaudeGraphIdentityResolver {
  const ClaudeGraphIdentityResolver() : _localReader = _readInWorker;

  @visibleForTesting
  const ClaudeGraphIdentityResolver.withLocalReaderForTesting(
    this._localReader,
  );

  final Future<Set<String>?> Function(String path, int size) _localReader;

  static const _maxTranscriptBytes = 32 * 1024 * 1024;
  static const _maxCachedTranscripts = 64;
  static final _localReads = <_TranscriptVersion, Future<Set<String>?>>{};
  static Future<void> _localReadTail = Future<void>.value();

  Future<Set<String>> readAliases(String path) async {
    final FileStat stat;
    try {
      stat = await File(path).stat();
    } on FileSystemException {
      return {};
    }
    if (stat.type != FileSystemEntityType.file ||
        stat.size > _maxTranscriptBytes) {
      return {};
    }
    final version = (
      path: path,
      modified: stat.modified,
      changed: stat.changed,
      size: stat.size,
    );
    // Keep only parsed aliases and one in-flight read for an unchanged file.
    // A growing transcript gets a fresh pass, including earlier tool use IDs.
    final read =
        _localReads.remove(version) ?? _enqueueLocalRead(path, stat.size);
    _localReads[version] = read;
    if (_localReads.length > _maxCachedTranscripts) {
      _localReads.remove(_localReads.keys.first);
    }
    Set<String>? aliases;
    try {
      aliases = await read;
      return aliases ?? {};
    } finally {
      if (aliases == null && identical(_localReads[version], read)) {
        _localReads.remove(version);
      }
    }
  }

  Future<Set<String>?> _enqueueLocalRead(String path, int size) {
    // One parser across workspaces. Queued reads retain a path and size
    // until their turn, keeping file buffers and isolates off the queue.
    final read = _localReadTail.then((_) => _localReader(path, size));
    _localReadTail = read.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return read;
  }

  static Future<Set<String>?> _readInWorker(String path, int size) =>
      Isolate.run(() => _readAliases(path, size));

  static Future<Set<String>?> _readAliases(String path, int size) async {
    final aliases = <String>{};
    final uses = <String>{};
    try {
      final file = File(path);
      await for (final line
          in file
              .openRead(0, size)
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        _collectLine(line, uses, aliases);
      }
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
    return Set<String>.unmodifiable(aliases);
  }

  Future<Set<String>> readAliasesBytes(List<int> bytes) async {
    if (bytes.length > _maxTranscriptBytes) return {};
    return Isolate.run(() {
      final aliases = <String>{}, uses = <String>{};
      for (final line in const LineSplitter().convert(
        utf8.decode(bytes, allowMalformed: true),
      )) {
        _collectLine(line, uses, aliases);
      }
      return aliases;
    });
  }

  static void _collectLine(String line, Set<String> uses, Set<String> aliases) {
    if (!line.contains('ListAgents') && !line.contains('tool_result')) return;
    final Object? decoded;
    try {
      decoded = jsonDecode(line);
    } on FormatException {
      return;
    }
    if (decoded is! Map) return;
    final message = decoded['message'];
    if (message is! Map) return;
    final content = message['content'];
    if (content is! List) return;
    for (final part in content) {
      if (part is! Map) continue;
      if (part['type'] == 'tool_use' && part['name'] == 'ListAgents') {
        final id = part['id'];
        if (id is String) uses.add(id);
      } else if (part['type'] == 'tool_result' &&
          uses.contains(part['tool_use_id'])) {
        final value = part['content'];
        final text = value is String ? value : jsonEncode(value);
        final match = RegExp(
          r'This session is ([A-Za-z0-9_-]{1,128})',
        ).firstMatch(text);
        if (match != null) aliases.add(match.group(1)!.toLowerCase());
      }
    }
  }

  /// Restored tabs persist the Claude session ID, while the transcript path
  /// arrives later via hooks. Locate that exact session file when needed.
  Future<Map<String, String>> findTranscripts(
    String home,
    Set<String> sessionIds,
  ) async {
    final found = <String, String>{};
    if (sessionIds.isEmpty) return found;
    final root = Directory(
      '$home${Platform.pathSeparator}.claude${Platform.pathSeparator}projects',
    );
    if (!await root.exists()) return found;
    try {
      await for (final entity in root.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is! File || !entity.path.endsWith('.jsonl')) continue;
        final name = entity.uri.pathSegments.last;
        final sid = name.substring(0, name.length - '.jsonl'.length);
        if (sessionIds.contains(sid)) {
          found[sid] = entity.path;
          if (found.length == sessionIds.length) break;
        }
      }
    } on FileSystemException {
      return found;
    }
    return found;
  }
}

typedef _TranscriptVersion = ({
  String path,
  DateTime modified,
  DateTime changed,
  int size,
});
