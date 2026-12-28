import 'package:cockpit/app/core/domain/entities/harness.dart';
import 'package:flutter/foundation.dart';
import '../../data/agent_history.dart';

class WorkspaceAgentHistory {
  final rows = ValueNotifier<List<RecentAgentSession>>([]);
  final live = <String, RecentAgentSession>{};
  final recent = <(HarnessKind, String), RecentAgentSession>{};
  List<RecentAgentSession> saved = const [];
  Set<String> roots = {};
  DateTime? loadedAt;
  Future<void>? _pending;

  void publish() {
    final merged = {for (final row in saved) (row.harness, row.id): row};
    for (final row in [...recent.values, ...live.values]) {
      final key = (row.harness, row.id);
      final existing = merged[key];
      merged[key] = existing == null
          ? row
          : (
              id: row.id,
              harness: row.harness,
              tabId: row.tabId,
              title: existing.title,
              cwd: existing.cwd,
              activity: existing.activity.isAfter(row.activity)
                  ? existing.activity
                  : row.activity,
            );
    }
    final ordered = merged.values.toList()
      ..sort((a, b) => b.activity.compareTo(a.activity));
    final visible = ordered.take(agentSessionLimit).toList();
    if (!listEquals(rows.value, visible)) rows.value = visible;
  }

  Future<void> load(Set<String> paths) {
    if (setEquals(roots, paths)) {
      final pending = _pending;
      if (pending != null) return pending;
      if (loadedAt != null &&
          DateTime.now().difference(loadedAt!) < const Duration(seconds: 30)) {
        return Future.value();
      }
    } else {
      saved = const [];
      loadedAt = null;
      publish();
    }
    roots = paths;
    return _pending = readAgentHistory(paths)
        .then((result) {
          if (!identical(roots, paths)) return;
          saved = result;
          loadedAt = DateTime.now();
          publish();
        })
        .whenComplete(() {
          if (identical(roots, paths)) _pending = null;
        });
  }

  void dispose() {
    roots = {};
    rows.dispose();
  }
}
