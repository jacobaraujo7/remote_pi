import 'dart:async';
import 'dart:convert';

import 'package:cockpit/app/core/utils/text_clipboard.dart';
import 'package:cockpit/app/core/domain/entities/app_settings.dart';
import 'package:cockpit/app/core/terminal/ghostty_sgr_weight_normalizer.dart';
import 'package:cockpit/app/core/terminal/ghostty_line_reader.dart';
import 'package:cockpit/app/core/terminal/terminal_context_menu.dart';
import 'package:cockpit/app/core/terminal/xterm/xterm.dart' as xterm;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flterm/flterm.dart' as ghost;
// The native formatter supports ranges; the pinned public flterm API does not.
// ignore: implementation_imports, invalid_use_of_internal_member
import 'package:flterm/src/controller/terminal_controller.dart'
    as flterm_internal;
import 'package:libghostty/libghostty.dart' as native;

typedef TerminalResizeCallback = void Function(int columns, int rows);

/// Synchronous view of the current screen's non-padding rows. Read before
/// processing any PTY output or resize that could change the row indices.
typedef TerminalPlainRows = ({
  int total,
  String Function(int start, int end) read,
});

TerminalPlainRows xtermPlainRows(xterm.Terminal terminal) {
  final lines = terminal.buffer.lines;
  var total = lines.length;
  while (total > 0 && lines[total - 1].getText().isEmpty) {
    total--;
  }
  return (
    total: total,
    read: (start, end) {
      final text = StringBuffer();
      for (var i = start; i < end; i++) {
        if (i > start) text.write('\n');
        text.write(lines[i].getText());
      }
      return text.toString();
    },
  );
}

/// API comum entre o xterm absorvido e o libghostty.
///
/// O modelo concreto continua exposto nos adapters para as views específicas;
/// sessão, task store e CLI usam apenas esta superfície.
sealed class CockpitTerminalController {
  TerminalEngine get engine;
  bool get isAlternateScreen;

  /// True while the emulator is producing a reply to live PTY output.
  bool get isReplyingToPty;

  ValueChanged<Uint8List>? onOutput;
  TerminalResizeCallback? onResize;
  ValueChanged<String>? onTitleChanged;

  void write(String data);
  void restore(String data);
  void paste(String text);
  List<String> plainLines();
  TerminalPlainRows get plainRows;

  /// Conteúdo textual renderizado, sem ANSI e sem as linhas vazias que existem
  /// apenas para completar a grade do terminal.
  String plainText();

  /// Limpa tela e scrollback localmente, sem enviar input para o processo.
  void clearBuffer();

  /// Texto atualmente selecionado, ou vazio se não há seleção.
  ///
  /// Serve o botão de copiar da barra de teclas do mobile, que não tem como
  /// alcançar a view. No xterm absorvido a seleção vive no controller da
  /// **view** (`CockpitTerminal`), fora do alcance da sessão — lá devolve vazio.
  String selectedText();

  void dispose();
}

final class XtermTerminalController implements CockpitTerminalController {
  XtermTerminalController({xterm.TerminalInputHandler? inputHandler})
    : terminal = xterm.Terminal(maxLines: 10000, inputHandler: inputHandler) {
    terminal.onOutput = (data) => onOutput?.call(utf8.encode(data));
    terminal.onResize = (columns, rows, _, _) => onResize?.call(columns, rows);
    terminal.onTitleChange = (title) => onTitleChanged?.call(title);
  }

  final xterm.Terminal terminal;

  @override
  TerminalEngine get engine => TerminalEngine.xterm;

  @override
  bool get isAlternateScreen => terminal.buffer.isAltBuffer;

  @override
  ValueChanged<Uint8List>? onOutput;

  @override
  TerminalResizeCallback? onResize;

  @override
  ValueChanged<String>? onTitleChanged;

  bool _isReplyingToPty = false;

  @override
  bool get isReplyingToPty => _isReplyingToPty;

  @override
  void write(String data) {
    _isReplyingToPty = true;
    try {
      terminal.write(data);
    } finally {
      _isReplyingToPty = false;
    }
  }

  @override
  void restore(String data) => write(data);

  @override
  void paste(String text) => terminal.paste(text);

  @override
  TerminalPlainRows get plainRows => xtermPlainRows(terminal);

  @override
  List<String> plainLines() {
    final lines = terminal.buffer.lines;
    return [for (var i = 0; i < lines.length; i++) lines[i].getText()];
  }

  @override
  String plainText() => terminal.buffer
      .getText(
        xterm.BufferRangeLine(
          const xterm.CellOffset(0, 0),
          xterm.CellOffset(terminal.viewWidth, terminal.buffer.height - 1),
        ),
      )
      .trimRight();

  @override
  void clearBuffer() => terminal.write('\x1b[H\x1b[2J\x1b[3J');

  /// A seleção do xterm pertence ao controller da view (`CockpitTerminal`), que
  /// a sessão não enxerga — o motor em si não guarda seleção. Copiar por aqui
  /// só existe no Ghostty (o padrão dos buffers novos, inclusive no mobile).
  @override
  String selectedText() => '';

  @override
  void dispose() {}
}

final class GhosttyTerminalController implements CockpitTerminalController {
  GhosttyTerminalController()
    : controller = ghost.TerminalController(
        config: const ghost.TerminalConfig(
          cols: 80,
          rows: 25,
          // Renomeado no upstream (flterm main): scrollbackLimit -> scrollbackMaxBytes.
          // Mantemos 10 MB explicito; o novo default e apenas 10 KB.
          scrollbackMaxBytes: 10 * 1024 * 1024,
        ),
      ) {
    controller.onOutput = (data) {
      // Durante o replay do scrollback (restore) o emulador responde às queries
      // embutidas no histórico (Primary DA, DECRQM de modos como 2026 etc.);
      // essas respostas NÃO podem ir pro PTG, senão viram lixo no prompt do
      // shell (`?62;...c`, `?2026;2$y`...) — a resposta já foi tratada ao vivo
      // na sessão original. Ver [_replayNow].
      if (_replaying) return;
      onOutput?.call(data);
    };
    controller.onResize = _handleControllerResize;
    controller.onTitleChanged = () => onTitleChanged?.call(controller.title);
    // OSC 52 / iTerm2 Copy: programas no terminal copiando pro clipboard do
    // usuário. Sem o callback o flterm IGNORA o pedido, e era por isso que
    // copiar não funcionava em Linux (local ou host remoto): lá não existe
    // `pbcopy`, tmux/neovim/yank e o próprio Claude Code usam OSC 52. No macOS
    // local ninguém notava porque o `pbcopy` resolve. Só o destino `standard`
    // (o clipboard de verdade); `selection`/`primary` são do X11. Leitura
    // (`onClipboardRead`) fica desligada de propósito: conteúdo não confiável
    // do terminal não lê o clipboard do usuário.
    controller.onClipboardWrite = (write) => _replaying
        ? ghost.ClipboardWriteResult.unsupported
        : handleClipboardWrite(write);
  }

  /// Política do OSC 52 (write). Pública e pura pra testar: devolve o resultado
  /// e entrega o texto a [writeClipboard]. A gravação padrão passa pelo serviço
  /// compartilhado; falhas assíncronas aparecem no feedback da janela.
  static ghost.ClipboardWriteResult handleClipboardWrite(
    ghost.ClipboardWrite write, {
    void Function(String text) writeClipboard = _writeTextClipboard,
  }) {
    if (write.location != ghost.ClipboardLocation.standard) {
      return ghost.ClipboardWriteResult.unsupported;
    }
    // Vazio = limpar o clipboard (contrato do flterm).
    if (write.contents.isEmpty) {
      writeClipboard('');
      return ghost.ClipboardWriteResult.success;
    }
    final text = write.contents
        .where((c) => c.mime.startsWith('text/'))
        .map((c) => utf8.decode(c.data, allowMalformed: true))
        .firstOrNull;
    if (text == null) return ghost.ClipboardWriteResult.unsupported;
    writeClipboard(text);
    return ghost.ClipboardWriteResult.success;
  }

  static void _writeTextClipboard(String text) {
    TextClipboardService.instance.write(text, operation: 'terminal_controller');
  }

  void _handleControllerResize(int columns, int rows) {
    final isInitialResize = !_hasInitialResize;
    _hasInitialResize = true;
    if (isInitialResize &&
        SchedulerBinding.instance.schedulerPhase ==
            SchedulerPhase.persistentCallbacks) {
      // flterm reports its grid size from performLayout. Restored OSC state
      // can notify TerminalView, so applying it here would call setState
      // while the render tree is still being laid out.
      _deferWritesUntilPostFrame = true;
    }
    onResize?.call(columns, rows);

    if (!isInitialResize) return;
    if (_deferWritesUntilPostFrame) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _flushPendingWrites();
      });
    } else {
      _flushPendingWrites();
    }
  }

  /// Drives the controller's resize handling directly.
  ///
  /// In production flterm's `TerminalView` reports its measured grid through
  /// the (setter-only) `controller.onResize`. Tests have no view, so this hook
  /// simulates that report to exercise the initial-resize replay flush.
  @visibleForTesting
  void handleResize(int columns, int rows) =>
      _handleControllerResize(columns, rows);

  final ghost.TerminalController controller;
  GhosttyLineReader? _lineReader;
  GhosttyLineReader get _lines => _lineReader ??= GhosttyLineReader(controller);

  /// Visible output changes, including scroll and resize, for lightweight
  /// overlays. Reading a line never exposes flterm's native session to the UI.
  Listenable get viewportContentChanges => _lines;

  TerminalLineHit? lineAtViewportRow(int row) => _lines.lineAt(row);
  // A view can be reparented while its previous render subtree is detaching.
  // Keep the viewport offset alive for the entire terminal session.
  final ghost.TerminalScrollController scrollController =
      ghost.TerminalScrollController();

  @override
  TerminalEngine get engine => TerminalEngine.ghostty;

  @override
  bool get isAlternateScreen =>
      controller.activeScreen == ghost.TerminalScreen.alternate;

  @override
  ValueChanged<Uint8List>? onOutput;

  @override
  TerminalResizeCallback? onResize;

  @override
  ValueChanged<String>? onTitleChanged;

  final GhosttySgrWeightNormalizer _weightNormalizer =
      GhosttySgrWeightNormalizer();
  bool _hasInitialResize = false;
  bool _deferWritesUntilPostFrame = false;
  bool _disposed = false;
  bool _replaying = false;
  bool _isReplyingToPty = false;

  @override
  bool get isReplyingToPty => _isReplyingToPty;
  // Filas separadas durante o defer (até o 1º resize): `_pendingReplay` é o
  // scrollback restaurado (respostas suprimidas); `_pendingLive` é saída viva do
  // shell que chegou cedo (respostas normais). Separadas porque a supressão de
  // `onOutput` vale só pro replay — misturar dropava resposta de query viva.
  List<String>? _pendingReplay;
  List<String>? _pendingLive;
  int _pendingLiveChars = 0;
  Timer? _initialReplayDeadline;
  static const _pendingLiveLimit = 256 * 1024;
  static const _initialResizeGrace = Duration(milliseconds: 500);

  @override
  void write(String data) {
    if (data.isEmpty) return;
    if (_deferWritesUntilPostFrame) {
      (_pendingLive ??= <String>[]).add(data);
      return;
    }
    if (!_hasInitialResize && _pendingReplay != null) {
      if (_pendingLiveChars + data.length <= _pendingLiveLimit) {
        (_pendingLive ??= <String>[]).add(data);
        _pendingLiveChars += data.length;
        // A workspace can run indefinitely without its first layout. Give a
        // visible view a chance to size the grid, then use the bootstrap grid
        // so live VT queries can complete without waiting for the view.
        _initialReplayDeadline ??= Timer(
          _initialResizeGrace,
          _flushPendingWrites,
        );
        return;
      }
      _flushPendingWrites();
    }
    _writeNow(data);
  }

  @override
  void restore(String data) {
    if (_hasInitialResize && !_deferWritesUntilPostFrame) {
      _replayNow(data);
      return;
    }
    (_pendingReplay ??= <String>[]).add(data);
  }

  void _flushPendingWrites() {
    if (_disposed) return;
    _initialReplayDeadline?.cancel();
    _initialReplayDeadline = null;
    _deferWritesUntilPostFrame = false;
    _pendingLiveChars = 0;
    final replay = _pendingReplay;
    final live = _pendingLive;
    _pendingReplay = null;
    _pendingLive = null;
    if (replay != null) {
      for (final data in replay) {
        _replayNow(data);
      }
    }
    if (live != null) {
      for (final data in live) {
        _writeNow(data);
      }
    }
  }

  /// Escreve conteúdo de REPLAY suprimindo o `onOutput` — ver o comentário no
  /// wiring do `onOutput`. Sem isso, as queries do histórico geram respostas que
  /// vazam pro PTG e sujam o prompt (chegou a criar um arquivo via `>|` redirect).
  void _replayNow(String data) {
    _replaying = true;
    try {
      _writeNow(data);
    } finally {
      _replaying = false;
    }
  }

  void _writeNow(String data) {
    final normalized = _weightNormalizer.add(data);
    if (normalized.isEmpty) return;
    _isReplyingToPty = true;
    try {
      controller.write(utf8.encoder.convert(normalized));
    } finally {
      _isReplyingToPty = false;
    }
  }

  @override
  void paste(String text) => controller.paste(text);

  @override
  TerminalPlainRows get plainRows {
    // ignore: invalid_use_of_internal_member
    final terminal = (controller as flterm_internal.TerminalSession).terminal;
    final lastColumn = terminal.geometry.cols - 1;

    String formatRows(int start, int end) {
      final selection = native.Selection.fromRefs(
        start: native.GridRef.at(
          terminal,
          native.Position(col: 0, row: start),
          pointTag: native.PointTag.screen,
        ),
        end: native.GridRef.at(
          terminal,
          native.Position(col: lastColumn, row: end - 1),
          pointTag: native.PointTag.screen,
        ),
      );
      final formatter = native.Formatter(
        terminal: terminal,
        format: native.FormatterFormat.plain,
        selection: selection,
      );
      try {
        return formatter.format();
      } finally {
        formatter.dispose();
      }
    }

    // The formatter omits blank rows at the end of a range. Scan backward
    // in small blocks to find the effective end without exporting scrollback.
    var total = terminal.scrollbar.total;
    while (total > 0) {
      final start = (total - 32).clamp(0, total);
      final count = _formattedRowCount(formatRows(start, total));
      total = start + count;
      if (count > 0) break;
    }

    return (
      total: total,
      read: (start, end) {
        if (start == end) return '';
        final text = formatRows(start, end);
        // A requested range can end with blank rows inside the real history.
        // Restore those row separators to keep pagination identical.
        final count = _formattedRowCount(text);
        return text + '\n' * (end - start - (count == 0 ? 1 : count));
      },
    );
  }

  static int _formattedRowCount(String text) {
    if (text.isEmpty) return 0;
    var count = 1;
    for (var i = text.indexOf('\n'); i >= 0; i = text.indexOf('\n', i + 1)) {
      count++;
    }
    return count;
  }

  @override
  List<String> plainLines() {
    final formatter = controller.createFormatter(
      format: native.FormatterFormat.plain,
      unwrap: false,
      trim: false,
    );
    try {
      return const LineSplitter().convert(formatter.format());
    } finally {
      formatter.dispose();
    }
  }

  @override
  String plainText() {
    final formatter = controller.createFormatter(
      format: native.FormatterFormat.plain,
      unwrap: true,
      trim: true,
    );
    try {
      return formatter.format().trimRight();
    } finally {
      formatter.dispose();
    }
  }

  @override
  void clearBuffer() => _replayNow('\x1bc');

  @override
  String selectedText() =>
      controller.hasSelection ? controller.selectedText() : '';

  @override
  void dispose() {
    _disposed = true;
    _initialReplayDeadline?.cancel();
    _initialReplayDeadline = null;
    _pendingReplay = null;
    _pendingLive = null;
    _lineReader?.dispose();
    controller.dispose();
    scrollController.dispose();
  }
}

/// Se o seletor de engine aparece nas Settings e a escolha é honrada.
///
/// O Windows já ficou travado no xterm porque o `flterm` engolia teclas (view
/// id nulo no text input) e o scroll interno de TUI não funcionava. Com os
/// fixes do fork (text input #114 + wheel/trackpad) isso foi resolvido, então o
/// Ghostty voltou a ser selecionável em todas as plataformas — em teste no
/// Windows via a branch/override do fork.
bool get terminalEngineIsSelectable => true;

/// Resolve o engine efetivo pra plataforma — hoje passa direto (sem gate de
/// plataforma). Mantido como ponto único caso precise re-travar alguma engine.
///
/// Histórico: o mobile chegou a ser travado no xterm por um `EXC_BAD_ACCESS` na
/// init do Ghostty no iOS. A causa era mismatch de ABI do enum de options entre
/// `flterm 0.0.4` e `libghostty 0.0.11` (versões descasadas), não um bug de
/// iOS. Com o pin casado (`cockpit-pin-flterm-ios-recover`: flterm 0.0.5 +
/// libghostty 0.0.12 na mesma ref) o Ghostty voltou a rodar no iOS, então o
/// gate saiu.
///
/// 2026-09-09: o gate foi reintroduzido por um dia pra comparar os motores no
/// touch e removido de novo — o xterm no mobile ficou pior que o Ghostty.
TerminalEngine resolveTerminalEngine(TerminalEngine engine) => engine;

CockpitTerminalController createTerminalController(
  TerminalEngine engine, {
  xterm.TerminalInputHandler? xtermInputHandler,
}) => switch (resolveTerminalEngine(engine)) {
  TerminalEngine.ghostty => GhosttyTerminalController(),
  TerminalEngine.xterm => XtermTerminalController(
    inputHandler: xtermInputHandler,
  ),
};
