import 'dart:convert';

/// Resolve o upstream do checkout clicado. Uma branch pode rastrear um nome
/// diferente no remoto. Não use push.default nem os refspecs globais de push,
/// que podem publicar outras branches do mesmo repositório.
class WorktreeSyncTarget {
  const WorktreeSyncTarget(this.branch, this.remote, this.remoteRef);

  final String branch;
  final String? remote;
  final String? remoteRef;

  static Future<WorktreeSyncTarget?> read(
    String branch,
    Future<String> Function(List<String>) git,
  ) async {
    final refs = await git([
      'for-each-ref',
      '--format=%(HEAD)%(refname)%09%(upstream:remotename)%09%(upstream:remoteref)',
      'refs/heads/$branch',
    ]);
    for (final line in const LineSplitter().convert(refs)) {
      final fields = line.split('\t');
      if (fields.first != '*refs/heads/$branch') continue;
      // O remoto "." significa rastreamento local, inclusive da branch pai.
      if (fields.length == 3 &&
          fields[1].isNotEmpty &&
          fields[1] != '.' &&
          fields[2].isNotEmpty) {
        return WorktreeSyncTarget(branch, fields[1], fields[2]);
      }
      return WorktreeSyncTarget(branch, null, null);
    }
    return null;
  }

  List<String> push({String? publishTo}) => [
    'push',
    if (publishTo != null) '--set-upstream',
    '--',
    publishTo ?? remote!,
    'refs/heads/$branch:${remoteRef ?? 'refs/heads/$branch'}',
  ];

  List<String> pull() => ['pull', '--', remote!, remoteRef!];
}
