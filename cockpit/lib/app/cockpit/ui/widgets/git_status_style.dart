import 'package:cockpit/app/cockpit/domain/entities/git_file_status.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:flutter/widgets.dart';

/// Mesmo destaque no Explorer, no Solution Explorer e no Source Control.
TextStyle gitStatusStyle(
  BuildContext context,
  GitFileStatus? status, {
  required bool selected,
}) {
  final colors = context.colors;
  final color =
      _gitColor(colors, status) ?? (selected ? colors.text : colors.text2);
  return context.typo.body.copyWith(
    fontSize: 13,
    color: color,
    decoration: status == GitFileStatus.deleted
        ? TextDecoration.lineThrough
        : null,
    decorationColor: color,
  );
}

Color? _gitColor(AppColors colors, GitFileStatus? status) {
  switch (status) {
    case null:
      return null;
    case GitFileStatus.ignored:
      return colors.text4;
    case GitFileStatus.modified:
      return colors.warn;
    case GitFileStatus.staged:
      return colors.gitStaged;
    case GitFileStatus.untracked:
      return colors.gitUntracked;
    case GitFileStatus.deleted:
      return colors.gitDeleted;
    case GitFileStatus.conflict:
      return colors.gitConflict;
  }
}
