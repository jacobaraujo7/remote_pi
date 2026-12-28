import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/contracts/terminal_status_server.dart';

typedef ReviewNote = Map<String, dynamic>;

class ReviewStore extends ChangeNotifier {
  static final _stores = <String, ReviewStore>{};
  static ReviewStore of(String project) =>
      _stores.putIfAbsent(project, () => ReviewStore(project));
  ReviewStore(this.project, {this.directory});
  final Directory? directory;
  final String project;
  final notes = <ReviewNote>[];
  late final loaded = _load();
  late File file;
  Future<void> _load() async {
    final dir = directory ?? await getApplicationSupportDirectory();
    file = File(
      '${dir.path}/reviews-${base64Url.encode(utf8.encode(project))}.json',
    );
    if (await file.exists()) {
      notes.addAll(
        (jsonDecode(await file.readAsString()) as List).cast<ReviewNote>(),
      );
    }
    notifyListeners();
  }

  void reanchor(String root, String file, String content) {
    final next = List<ReviewNote>.of(notes);
    late final lines = content.split('\n');
    late final positions = <String, List<int>>{};
    bool indexed = false, changed = false;
    for (var index = 0; index < notes.length; index++) {
      final n = notes[index];
      if (n['root'] != root ||
          n['file'] != file ||
          n['side'] != 'new' ||
          !['HEAD', 'Changes'].contains(n['revision'])) {
        continue;
      }
      final snippet = (n['snippet'] as String).split('\n');
      final original = n['startLine'] as int;
      bool matches(int at) {
        if (at < 0 || at + snippet.length > lines.length) return false;
        for (int j = 0; j < snippet.length; j++) {
          if (lines[at + j] != snippet[j]) return false;
        }
        return true;
      }

      int? found;
      if (matches(original - 1)) {
        found = original;
      } else {
        if (!indexed) {
          for (int i = 0; i < lines.length; i++) {
            (positions[lines[i]] ??= []).add(i);
          }
          indexed = true;
        }
        for (final at in positions[snippet.first] ?? const <int>[]) {
          if (!matches(at)) continue;
          if (found != null) {
            found = null;
            break;
          }
          found = at + 1;
        }
      }
      final start = found ?? original;
      if (n['unsaved'] != true &&
          start == original &&
          (n['outdated'] == true) == (found == null)) {
        continue;
      }
      changed = true;
      next[index] = {
        ...n,
        'startLine': start,
        'endLine': start + snippet.length - 1,
        'outdated': found == null,
        'unsaved': false,
      };
    }
    if (changed) _commit(next);
  }

  void put(ReviewNote n, {bool delete = false}) {
    final now = DateTime.now();
    final next = [
      for (final item in notes)
        if (item['id'] != n['id']) item,
      if (!delete)
        {
          'id': 'rv_${now.microsecondsSinceEpoch}',
          'created': now.toIso8601String(),
          'status': 'open',
          ...n,
          'updated': now.toIso8601String(),
        },
    ];
    _commit(next);
  }

  void _commit(List<ReviewNote> next) {
    File('${file.path}.tmp')
      ..writeAsStringSync(jsonEncode(next), flush: true)
      ..renameSync(file.path);
    notes
      ..clear()
      ..addAll(next);
    notifyListeners();
  }

  Future<CockpitCommandResult> handle(CockpitCommand c) async {
    try {
      await loaded;
      final a = c.args;
      Iterable<ReviewNote> matches() => notes.where(
        (n) =>
            (a['all'] == true || n['status'] == 'open') &&
            (a['file'] == null || n['file'] == a['file']),
      );
      if (c.cmd == 'review-wait') {
        final seconds =
            int.tryParse('${a['timeout']}'.replaceFirst(RegExp(r's$'), '')) ??
            60;
        final end = DateTime.now().add(
          Duration(seconds: seconds.clamp(0, 600)),
        );
        while (matches().isEmpty && DateTime.now().isBefore(end)) {
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }
      }
      if (c.cmd == 'review-list' || c.cmd == 'review-wait') {
        final offset = int.tryParse('${a['offset']}') ?? 0;
        final rows = matches().skip(offset).take(20).toList();
        return CockpitCommandResult.ok({
          'notes': [
            for (final n in rows) {...n}..remove('snippet'),
          ],
          'truncated': matches().length > offset + rows.length,
          'nextOffset': offset + rows.length,
        });
      }
      final n = notes.where((n) => n['id'] == a['id']).firstOrNull;
      if (n == null) {
        return const CockpitCommandResult.fail('Unknown review id');
      }
      if (c.cmd == 'review-show') return CockpitCommandResult.ok(n);
      if (!['review-resolve', 'review-reopen'].contains(c.cmd)) {
        return const CockpitCommandResult.fail('Unknown review command');
      }
      put({
        ...n,
        'status': c.cmd == 'review-resolve' ? 'resolved' : 'open',
        'reason': a['reason'],
      });
      return CockpitCommandResult.ok(notes.last);
    } catch (e) {
      return CockpitCommandResult.fail(e.toString());
    }
  }
}
