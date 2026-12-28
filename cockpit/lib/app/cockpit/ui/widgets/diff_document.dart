import 'dart:math' as math;
import 'package:flutter/widgets.dart';
import '../../../core/ui/widgets/code_editing_controller.dart';
import '../../domain/entities/file_diff.dart';
import '../../domain/services/scm_line_decoration_calculator.dart';
import '../session/diff_viewer_session.dart';

typedef EditBlock = ({int oldStart, int newStart, int removed, int added});

class EditorRow {
  const EditorRow(this.old, this.current, this.block);
  final int? old, current;
  final EditBlock? block;
}

/// The editable file is independent from the comparison rows. Only mapped
/// replacements in the working copy can reach the save operation.
class DiffDocument extends CodeEditingController {
  DiffDocument({
    required String content,
    required FileDiff diff,
    required this.mode,
    required super.language,
    required this.changed,
  }) : source = content,
       saved = content {
    resetBase(diff);
  }
  final VoidCallback changed;
  DiffViewMode mode;
  String source, saved;
  bool get dirty => source != saved;
  List<String> baseline = [], lines = [];
  List<EditorRow> rows = [];
  List<EditBlock> savedBlocks = [];
  late final _originalLines = baseline.toSet();
  String left = '';
  final _undo = <TextEditingValue>[], _redo = <TextEditingValue>[];
  final _starts = <int>[], _real = <int>[], _rowForLine = <int>[];

  void inheritHistory(DiffDocument previous) {
    if (source == previous.source) {
      _undo.addAll(previous._undo);
      _redo.addAll(previous._redo);
    }
  }

  void resetBase(FileDiff diff) {
    saved = source;
    final current = source.split('\n');
    final old = <String>[];
    savedBlocks = [];
    int cursor = 0;
    for (final h in diff.hunks) {
      for (int i = 0; i < h.lines.length;) {
        if (h.lines[i].kind == DiffLineKind.context) {
          i++;
          continue;
        }
        final first = h.lines[i];
        final at = first.newLine != null
            ? first.newLine! - 1
            : first.oldLine! - 1 - old.length + cursor;
        if (at < cursor || at > current.length) {
          throw StateError('File changed. Refresh the diff.');
        }
        old.addAll(current.getRange(cursor, at));
        cursor = at;
        final x = old.length;
        while (i < h.lines.length && h.lines[i].kind != DiffLineKind.context) {
          final l = h.lines[i++];
          if (l.kind == DiffLineKind.removed) {
            old.add(l.text);
          } else {
            if (cursor >= current.length || current[cursor] != l.text) {
              throw StateError('File changed. Refresh the diff.');
            }
            cursor++;
          }
        }
        savedBlocks.add((
          oldStart: x,
          newStart: at,
          removed: old.length - x,
          added: cursor - at,
        ));
      }
    }
    old.addAll(current.skip(cursor));
    baseline = old;
    project(const TextSelection.collapsed(offset: 0));
  }

  int _index(List<int> offsets, int offset) {
    int lo = 0, hi = offsets.length;
    while (lo + 1 < hi) {
      final mid = (lo + hi) ~/ 2;
      if (offsets[mid] <= offset) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  int rowAt(int offset) => _index(_starts, offset);

  int realOffset(int pos) {
    if (pos < 0) return 0;
    final i = _index(_starts, pos);
    final row = rows[i];
    if (row.current == null) return _real[i];
    return math.min(source.length, _real[i] + pos - _starts[i]);
  }

  TextSelection get realSelection => TextSelection(
    baseOffset: realOffset(selection.baseOffset),
    extentOffset: realOffset(selection.extentOffset),
  );
  void switchMode(DiffViewMode next) {
    if (next == mode) return;
    final sel = realSelection;
    mode = next;
    project(sel);
  }

  void project(TextSelection sel) {
    lines = source.split('\n');
    final result = <EditorRow>[];
    var x = 0, y = 0;
    if (mode != DiffViewMode.modifiedContent) {
      final blocks = dirty
          ? ScmLineDecorationCalculator.changes(baseline, lines)
          : savedBlocks;
      for (final b in blocks) {
        while (y < b.newStart) {
          result.add(EditorRow(++x, ++y, null));
        }
        if (mode == DiffViewMode.inline) {
          for (int i = 0; i < b.removed; i++) {
            result.add(EditorRow(++x, null, b));
          }
          for (int i = 0; i < b.added; i++) {
            result.add(EditorRow(null, ++y, b));
          }
        } else {
          for (int i = 0; i < math.max(b.removed, b.added); i++) {
            result.add(
              EditorRow(
                i < b.removed ? ++x : null,
                i < b.added ? ++y : null,
                b,
              ),
            );
          }
        }
      }
    }
    while (y < lines.length) {
      result.add(EditorRow(++x, ++y, null));
    }
    rows = result;
    final display = StringBuffer(), original = StringBuffer();
    _starts.clear();
    _real.clear();
    _rowForLine.clear();
    int offset = 0;
    for (int i = 0; i < rows.length; i++) {
      final r = rows[i];
      if (i > 0) {
        display.writeln();
        if (mode == DiffViewMode.sideBySide) original.writeln();
      }
      _starts.add(display.length);
      _real.add(math.min(offset, source.length));
      if (mode == DiffViewMode.sideBySide && r.old != null) {
        original.write(baseline[r.old! - 1]);
      }
      if (r.current != null) {
        _rowForLine.add(i);
        final line = lines[r.current! - 1];
        display.write(line);
        offset += line.length + 1;
      } else if (mode == DiffViewMode.inline) {
        display.write(baseline[r.old! - 1]);
      }
    }
    left = original.toString();
    int visible(int pos) {
      int lo = 0, hi = _rowForLine.length;
      while (lo + 1 < hi) {
        final mid = (lo + hi) ~/ 2;
        if (_real[_rowForLine[mid]] <= pos) {
          lo = mid;
        } else {
          hi = mid;
        }
      }
      final i = _rowForLine[lo];
      return _starts[i] + pos - _real[i];
    }

    super.value = TextEditingValue(
      text: display.toString(),
      selection: TextSelection(
        baseOffset: visible(sel.baseOffset),
        extentOffset: visible(sel.extentOffset),
      ),
    );
  }

  TextEditingValue get snapshot =>
      TextEditingValue(text: source, selection: realSelection);
  void undo(bool redo) {
    final stack = redo ? _redo : _undo;
    if (stack.isEmpty) return;
    (redo ? _undo : _redo).add(snapshot);
    final previous = stack.removeLast();
    source = previous.text;
    project(previous.selection);
    changed();
  }

  @override
  set value(TextEditingValue next) {
    if (rows.isEmpty || next.text == text) {
      super.value = next;
      return;
    }
    final before = text, after = next.text;
    int start = 0, end = before.length, tail = after.length;
    // Prefer the current selection to disambiguate repeated lines.
    final limit = selection.isValid ? selection.start : before.length;
    while (start < limit &&
        start < tail &&
        before.codeUnitAt(start) == after.codeUnitAt(start)) {
      start++;
    }
    while (end > start &&
        tail > start &&
        before.codeUnitAt(end - 1) == after.codeUnitAt(tail - 1)) {
      end--;
      tail--;
    }
    while (start < end &&
        start < tail &&
        before.codeUnitAt(start) == after.codeUnitAt(start)) {
      start++;
    }
    // Backspace/delete at a comparison-only row skips the spacer, never
    // deleting a character of the original revision.
    if (start == tail &&
        selection.isCollapsed &&
        realOffset(start) == realOffset(end)) {
      final at = realOffset(start);
      final target = selection.extentOffset == end ? at - 1 : at;
      project(TextSelection.collapsed(offset: target.clamp(0, source.length)));
      return;
    }
    final from = realOffset(start), to = realOffset(end);
    if (rows[_index(_starts, start)].current == null && from == to) {
      project(TextSelection.collapsed(offset: from));
      return;
    }
    final replacement = after.substring(start, tail);
    if (to - from != end - start &&
        replacement.isNotEmpty &&
        !(selection.start == start && selection.end == end)) {
      return;
    }
    final edited = source.replaceRange(from, to, replacement);
    if (edited == source) return;
    _undo.add(snapshot);
    final limitBytes = (16000000 ~/ math.max(1, source.length)).clamp(2, 100);
    if (_undo.length > limitBytes) {
      _undo.removeRange(0, _undo.length - limitBytes);
    }
    _redo.clear();
    // Typing inside an already changed line cannot alter the alignment
    // when neither version matches any original line.
    final index = _index(_starts, start);
    final row = rows[index];
    if (dirty &&
        edited != saved &&
        row.current != null &&
        row.block != null &&
        _index(_starts, end) == index &&
        !replacement.contains('\n')) {
      final lineIndex = row.current! - 1;
      final previous = lines[lineIndex];
      final updated = previous.replaceRange(
        start - _starts[index],
        end - _starts[index],
        replacement,
      );
      if (!_originalLines.contains(previous) &&
          !_originalLines.contains(updated)) {
        source = edited;
        lines[lineIndex] = updated;
        final delta = updated.length - previous.length;
        if (delta != 0) {
          for (int i = index + 1; i < rows.length; i++) {
            _starts[i] += delta;
            _real[i] += delta;
          }
        }
        super.value = next;
        return;
      }
    }
    int mapOffset(int pos) {
      if (pos < 0) return from + replacement.length;
      if (pos < start) return realOffset(pos);
      if (pos <= tail) return from + pos - start;
      return realOffset(pos - tail + end) + replacement.length - (to - from);
    }

    final mapped = TextSelection(
      baseOffset: mapOffset(next.selection.baseOffset).clamp(0, edited.length),
      extentOffset: mapOffset(
        next.selection.extentOffset,
      ).clamp(0, edited.length),
    );
    source = edited;
    project(mapped);
    if (next.composing.isValid && text == after) super.value = next;
    changed();
  }
}
