import 'dart:io' show Platform;

import 'package:cockpit/app/core/domain/entities/app_settings.dart';
import 'package:cockpit/app/core/terminal/ghostty_font_family.dart';
import 'package:cockpit/app/core/terminal/terminal_context_menu.dart';
import 'package:cockpit/app/core/terminal/terminal_controller.dart';
import 'package:cockpit/app/core/terminal/terminal_find.dart';
import 'package:cockpit/app/core/terminal/terminal_font_weight.dart';
import 'package:cockpit/app/core/terminal/terminal_zoom.dart';
import 'package:cockpit/app/core/terminal/xterm/xterm.dart' as xterm;
import 'package:cockpit/app/core/ui/settings_controller.dart';
import 'package:flterm/flterm.dart' as ghost;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:google_fonts/google_fonts.dart';

import 'link_context_menu.dart';
import 'pane_transfer.dart';
import 'terminal_find_bar.dart';
import 'terminal_pane.dart';

/// Renderiza o controller com a view nativa do motor que o criou.
class AdaptiveTerminalPane extends StatelessWidget {
  const AdaptiveTerminalPane({
    super.key,
    required this.terminal,
    required this.active,
    required this.focusNode,
    required this.textStyle,
    required this.theme,
    this.onKeyEvent,
    this.onPaste,
    this.onOpenFile,
    this.readOnly = false,
    this.enableLineHover = false,
    this.onContextMenu,
    this.ownerShortcuts = const {},
  });

  final CockpitTerminalController terminal;
  final bool active;
  final FocusNode focusNode;
  final xterm.TerminalStyle textStyle;
  final xterm.TerminalTheme theme;
  final KeyEventResult Function(KeyEvent event)? onKeyEvent;
  final VoidCallback? onPaste;
  final void Function(String path, {int? line})? onOpenFile;
  final bool readOnly;
  final bool enableLineHover;
  final TerminalContextMenuCallback? onContextMenu;
  final Map<ShortcutActivator, VoidCallback> ownerShortcuts;

  @override
  Widget build(BuildContext context) => switch (terminal) {
    final XtermTerminalController value => TerminalPane(
      terminal: value.terminal,
      active: active,
      focusNode: focusNode,
      textStyle: textStyle,
      theme: theme,
      hardwareKeyboardOnly: readOnly,
      onKeyEvent: (event) {
        if (event is KeyDownEvent || event is KeyRepeatEvent) {
          for (final entry in ownerShortcuts.entries) {
            if (entry.key.accepts(event, HardwareKeyboard.instance)) {
              entry.value();
              return KeyEventResult.handled;
            }
          }
        }
        if (!readOnly && onPaste != null && isTerminalPasteEvent(event)) {
          onPaste!();
          return KeyEventResult.handled;
        }
        return onKeyEvent?.call(event) ?? KeyEventResult.ignored;
      },
      onOpenFile: onOpenFile,
      enableLineHover: enableLineHover,
      onContextMenu: onContextMenu,
    ),
    final GhosttyTerminalController value => _GhosttyPane(
      terminal: value,
      active: active,
      focusNode: focusNode,
      textStyle: textStyle,
      theme: theme,
      onPaste: onPaste,
      onOpenFile: onOpenFile,
      readOnly: readOnly,
      enableLineHover: enableLineHover,
      onContextMenu: onContextMenu,
      ownerShortcuts: ownerShortcuts,
    ),
  };
}

final class _CockpitOwnerShortcutIntent extends Intent {
  const _CockpitOwnerShortcutIntent(this.invoke);
  final VoidCallback invoke;
}

final class _CockpitPasteIntent extends Intent {
  const _CockpitPasteIntent();
}

final class _CockpitFindIntent extends Intent {
  const _CockpitFindIntent();
}

class _GhosttyPane extends StatefulWidget {
  const _GhosttyPane({
    required this.terminal,
    required this.active,
    required this.focusNode,
    required this.textStyle,
    required this.theme,
    required this.onPaste,
    required this.onOpenFile,
    required this.readOnly,
    required this.enableLineHover,
    required this.onContextMenu,
    required this.ownerShortcuts,
  });

  final GhosttyTerminalController terminal;
  final bool active;
  final FocusNode focusNode;
  final xterm.TerminalStyle textStyle;
  final xterm.TerminalTheme theme;
  final VoidCallback? onPaste;
  final void Function(String path, {int? line})? onOpenFile;
  final bool readOnly;
  final bool enableLineHover;
  final TerminalContextMenuCallback? onContextMenu;
  final Map<ShortcutActivator, VoidCallback> ownerShortcuts;

  @override
  State<_GhosttyPane> createState() => _GhosttyPaneState();
}

class _GhosttyPaneState extends State<_GhosttyPane>
    with TerminalFindHost<_GhosttyPane> {
  final _hoverLine = ValueNotifier<TerminalLineHit?>(null);
  bool _hoverRefreshScheduled = false;
  Offset? _lastHoverLocal;
  Size? _lastSize;
  double _visibleCellHeight = 0;

  static const _lineHoverOpacity = 0.12;

  @override
  void initState() {
    super.initState();
    widget.terminal.viewportContentChanges.addListener(_scheduleHoverRefresh);
  }

  @override
  void dispose() {
    widget.terminal.viewportContentChanges.removeListener(
      _scheduleHoverRefresh,
    );
    _hoverLine.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _GhosttyPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.terminal != widget.terminal) {
      oldWidget.terminal.viewportContentChanges.removeListener(
        _scheduleHoverRefresh,
      );
      widget.terminal.viewportContentChanges.addListener(_scheduleHoverRefresh);
    }
    _scheduleHoverRefresh();
  }

  void _scheduleHoverRefresh() {
    if (_hoverRefreshScheduled || _lastHoverLocal == null) return;
    _hoverRefreshScheduled = true;
    WidgetsBinding.instance.scheduleFrameCallback((_) {
      _hoverRefreshScheduled = false;
      if (!mounted) return;
      final local = _lastHoverLocal;
      final size = _lastSize;
      if (local != null && size != null) _setHover(_lineAt(local, size));
    });
  }

  TerminalLineHit? _lineAt(Offset local, Size size) {
    if (!widget.enableLineHover ||
        size.isEmpty ||
        _visibleCellHeight <= 0 ||
        local.dx < 0 ||
        local.dx >= size.width ||
        local.dy < 0 ||
        local.dy >= size.height) {
      return null;
    }
    return widget.terminal.lineAtViewportRow(
      (local.dy / _visibleCellHeight).floor(),
    );
  }

  void _setHover(TerminalLineHit? value) {
    final previous = _hoverLine.value;
    if (value?.firstViewportRow == previous?.firstViewportRow &&
        value?.lastViewportRow == previous?.lastViewportRow &&
        value?.text == previous?.text) {
      return;
    }
    _hoverLine.value = value;
  }

  @override
  FocusNode get terminalFocusNode => widget.focusNode;

  // flterm's search controller does the matching, match painting and
  // scroll-to-match itself; we only drive it from the find bar.
  @override
  TerminalFind createFind() =>
      GhosttyTerminalFind(widget.terminal.controller.search);

  @override
  Widget build(BuildContext context) {
    final readOnly = widget.readOnly;
    final onPaste = widget.onPaste;
    final shortcuts = <ShortcutActivator, Intent>{
      for (final entry in widget.ownerShortcuts.entries)
        entry.key: _CockpitOwnerShortcutIntent(entry.value),
      // ⌘F / Ctrl-F opens the find bar (works even read-only — searching a
      // frozen buffer is fine). Resolved by the Actions scope below, where
      // flterm dispatches the shortcuts it receives. Ctrl-F only off macOS:
      // in a shell it is readline's forward-char / page-down in vim and less.
      const SingleActivator(LogicalKeyboardKey.keyF, meta: true):
          const _CockpitFindIntent(),
      if (!Platform.isMacOS)
        const SingleActivator(LogicalKeyboardKey.keyF, control: true):
            const _CockpitFindIntent(),
    };
    if (!readOnly && onPaste != null) {
      shortcuts[const SingleActivator(LogicalKeyboardKey.keyV, meta: true)] =
          const _CockpitPasteIntent();
      shortcuts[const SingleActivator(LogicalKeyboardKey.keyV, control: true)] =
          const _CockpitPasteIntent();
    }

    // Zoom da interface. O app inteiro é ampliado por um `FittedBox`
    // (`_AppZoom`, em app_widget.dart), o que é inofensivo para texto e ícones
    // (vetor, re-rasterizado) mas degrada o terminal: o flterm pinta a partir
    // de um atlas de glifos já rasterizado, então ampliar é ampliar bitmap.
    // Aqui o zoom é DESFEITO e reaplicado como tamanho de fonte — ver
    // [TerminalUnzoomBox]. Resultado: o mesmo tamanho na tela, com glifos rasterizados
    // na resolução física real.
    final uiScale = context.select<SettingsController, double>(
      (c) => c.settings.interfaceSize / 14.0,
    );

    // Peso do traço: compensa o antialiasing em cinza do Skia, que engorda os
    // glifos em telas de baixa densidade. Depende do DPR, então é resolvido
    // aqui e não nas settings — a mesma preferência dá pesos diferentes no
    // Retina e no monitor comum, que é exatamente o ponto.
    final fontWeight = resolveTerminalFontWeight(
      context.select<SettingsController, TerminalFontWeight>(
        (c) => c.settings.terminalFontWeight,
      ),
      MediaQuery.devicePixelRatioOf(context),
    );

    final ghosttyTheme = _ghosttyTheme(
      widget.theme,
      widget.textStyle,
      uiScale,
      fontWeight,
    );
    final Widget terminalView = ghost.TerminalView(
      // Identity is per session. StablePaneHost keeps this subtree under the
      // same parent even when its tab moves to another dock.
      key: ObjectKey(widget.terminal.controller),
      controller: widget.terminal.controller,
      scrollController: widget.terminal.scrollController,
      presentationActive: widget.active,
      focusNode: widget.focusNode,
      showKeyboard: !readOnly,
      padding: EdgeInsets.zero,
      scrollPhysics: const ClampingScrollPhysics(),
      shortcuts: shortcuts,
      theme: ghosttyTheme,
      overlayBuilder: (context, geometry) {
        final height = geometry
            .cellRect(const ghost.Position(row: 0, col: 0))
            ?.height;
        final visibleHeight = (height ?? 0) / uiScale;
        if (_visibleCellHeight != visibleHeight) {
          _visibleCellHeight = visibleHeight;
          _scheduleHoverRefresh();
        }
        return const SizedBox.shrink();
      },
      linkSettings: ghost.LinkSettings(
        // Hover e abertura seguem exigindo ⌘/Ctrl (default do flterm): num
        // terminal cheio de caminhos, clique simples continua só posicionando o
        // foco. ⌘-clique abre direto; botão direito num link abre o menu
        // (Open / Reveal / Copy), checado antes do mouse tracking da TUI.
        onActivateAt: (link, position) => _openLink(link),
        onSecondaryActivate: (link, position) {
          _showLinkMenu(context, link, position);
        },
      ),
    );

    final view = TerminalUnzoomBox(
      scale: uiScale,
      child: _GhosttyViewLease(
        key: ObjectKey(widget.terminal.controller),
        controller: widget.terminal.controller,
        active: widget.active,
        child: terminalView,
      ),
    );

    // Aba inativa: a TerminalView fica MONTADA, só não é pintada. Antes ela era
    // trocada por um `SizedBox` e cada volta pra aba pagava um `initState`
    // completo do flterm (ViewAttachment novo, métricas de fonte, atlas,
    // resize) — era o delay visível na troca de aba. `Offstage` mantém o
    // Element/State (nada de re-attach), pula paint e hit-test, e o
    // `TickerMode` desliga o blink do cursor enquanto oculta. O parser e o
    // scrollback seguem no controller; presentationActive suspende apenas as
    // invalidacoes visuais e faz um layout completo ao reabrir.
    // StackFit.expand keeps the terminal tightly constrained. Loose constraints
    // make flterm's layout, resize and setState cycle oscillate indefinitely,
    // consuming 100% CPU. The positioned find bar is unaffected.
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: !widget.active,
          child: TickerMode(
            enabled: widget.active,
            child: Actions(
              actions: <Type, Action<Intent>>{
                _CockpitOwnerShortcutIntent:
                    CallbackAction<_CockpitOwnerShortcutIntent>(
                      onInvoke: (intent) {
                        intent.invoke();
                        return null;
                      },
                    ),
                _CockpitPasteIntent: CallbackAction<_CockpitPasteIntent>(
                  onInvoke: (_) {
                    onPaste?.call();
                    return null;
                  },
                ),
                _CockpitFindIntent: CallbackAction<_CockpitFindIntent>(
                  onInvoke: (_) {
                    openFind();
                    return null;
                  },
                ),
              },
              child: Builder(
                builder: (hoverContext) => MouseRegion(
                  onHover: (event) {
                    final size = hoverContext.size;
                    if (size == null) return;
                    _lastHoverLocal = event.localPosition;
                    _lastSize = size;
                    _setHover(_lineAt(event.localPosition, size));
                  },
                  onExit: (_) {
                    _lastHoverLocal = null;
                    _lastSize = null;
                    _setHover(null);
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onSecondaryTapUp: widget.onContextMenu == null
                        ? null
                        : (details) {
                            final size = hoverContext.size;
                            final line = size == null
                                ? _hoverLine.value
                                : _lineAt(details.localPosition, size);
                            widget.onContextMenu!(
                              TerminalContextMenuRequest(
                                globalPosition: details.globalPosition,
                                selectedText: widget.terminal.selectedText(),
                                line: line,
                              ),
                            );
                          },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        view,
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _TerminalLineHoverPainter(
                                line: _hoverLine,
                                cellHeight: () => _visibleCellHeight,
                                color: widget.theme.selection.withValues(
                                  alpha: _lineHoverOpacity,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (widget.active) buildFindOverlay(),
      ],
    );
  }

  void _openLink(ghost.ActivatedLink link) {
    final file = link.file;
    openTerminalLink(
      filePath: file?.path,
      fileLine: file?.line,
      resolvedFilePath: file?.resolvedPath,
      uri: file == null ? link.uri : null,
      onOpenFile: widget.onOpenFile,
    );
  }

  void _showLinkMenu(
    BuildContext context,
    ghost.ActivatedLink link,
    Offset globalPosition,
  ) {
    final file = link.file;
    showTerminalLinkMenu(
      context,
      globalPosition,
      filePath: file?.path,
      fileLine: file?.line,
      resolvedFilePath: file?.resolvedPath,
      uri: file == null ? link.uri : null,
      onOpenFile: widget.onOpenFile,
    );
  }
}

/// flterm allows one TerminalView per controller. When Flutter replaces a
/// presentation parent, the new subtree can mount before the old subtree is
/// disposed at the end of the frame. Wait for that disposal before attaching
/// the replacement view. GlobalKey reparenting is unsafe here: flterm releases
/// its attachment on deactivate while its render object is still attached.
/// When two task-output tabs share a controller, an inactive owner yields to
/// the visible tab so an offstage workspace cannot leave the panel blank.
class _GhosttyViewLease extends StatefulWidget {
  const _GhosttyViewLease({
    super.key,
    required this.controller,
    required this.active,
    required this.child,
  });

  final ghost.TerminalController controller;
  final bool active;
  final Widget child;

  @override
  State<_GhosttyViewLease> createState() => _GhosttyViewLeaseState();
}

class _GhosttyViewLeaseState extends State<_GhosttyViewLease> {
  static final _owners = <ghost.TerminalController, _GhosttyViewLeaseState>{};
  static final _waiting =
      <ghost.TerminalController, Set<_GhosttyViewLeaseState>>{};

  bool _owns = false;
  bool _handoffScheduled = false;

  @override
  void initState() {
    super.initState();
    _acquire();
  }

  void _acquire() {
    final owner = _owners[widget.controller];
    if (owner == null || identical(owner, this)) {
      _owners[widget.controller] = this;
      _waiting[widget.controller]?.remove(this);
      _owns = true;
    } else {
      (_waiting[widget.controller] ??= {}).add(this);
      _owns = false;
      if (widget.active) owner._yieldToActiveView();
    }
  }

  void _yieldToActiveView() {
    if (_handoffScheduled || widget.active) return;
    _handoffScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handoffScheduled = false;
      if (!mounted || !_owns || widget.active) return;
      final waiters = _waiting[widget.controller];
      if (waiters == null || !waiters.any((waiter) => waiter.widget.active)) {
        return;
      }
      final controller = widget.controller;
      setState(() => _owns = false);
      // The view is removed in the next build; release the lease only after
      // that frame has finalized and flterm has disposed its attachment.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_owns && widget.controller == controller) {
          _release(controller);
        }
      });
      WidgetsBinding.instance.scheduleFrame();
    });
  }

  @override
  void didUpdateWidget(_GhosttyViewLease oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _release(oldWidget.controller);
      _acquire();
    } else if (!_owns && widget.active) {
      _acquire();
    } else if (_owns && !widget.active) {
      final waiters = _waiting[widget.controller];
      if (waiters != null && waiters.any((waiter) => waiter.widget.active)) {
        _yieldToActiveView();
      }
    }
  }

  void _release(ghost.TerminalController controller) {
    final waiters = _waiting[controller];
    waiters?.remove(this);
    if (waiters != null && waiters.isEmpty) _waiting.remove(controller);
    if (_owners[controller] != this) return;
    _owners.remove(controller);
    final next = _waiting[controller];
    if (next == null || next.isEmpty) return;
    // Flutter disposes the old TerminalView during tree finalization. Mount a
    // waiting view in the next frame, after flterm has detached its controller.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final waiter in next.toList()) {
        if (!waiter.mounted || waiter.widget.controller != controller) continue;
        waiter.setState(waiter._acquire);
      }
      if (next.isEmpty) _waiting.remove(controller);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    _release(widget.controller);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _owns && !PaneTransfer.inProgress(context)
      ? widget.child
      : const SizedBox.shrink();
}

/// Traduz o tema do xterm para o do flterm. [uiScale] multiplica **só** o
/// tamanho da fonte: o [TerminalUnzoomBox] desfaz o zoom geométrico do `_AppZoom`, e
/// é este tamanho maior que o repõe. Com zoom em 1.0x é identidade.
ghost.TerminalTheme _ghosttyTheme(
  xterm.TerminalTheme source,
  xterm.TerminalStyle style,
  double uiScale,
  FontWeight fontWeight,
) => ghost.TerminalTheme(
  palette: ghost.ColorPalette(
    ansiColors: [
      source.black,
      source.red,
      source.green,
      source.yellow,
      source.blue,
      source.magenta,
      source.cyan,
      source.white,
      source.brightBlack,
      source.brightRed,
      source.brightGreen,
      source.brightYellow,
      source.brightBlue,
      source.brightMagenta,
      source.brightCyan,
      source.brightWhite,
    ],
    background: source.background,
    foreground: source.foreground,
  ),
  cursor: ghost.CursorTheme(color: ghost.DynamicColor.fixed(source.cursor)),
  selection: ghost.SelectionTheme(
    background: ghost.DynamicColor.fixed(source.selection),
  ),
  // Use a mesma familia interna registrada por google_fonts para medir as
  // celulas e rasterizar o atlas. Usar apenas o nome humano "JetBrains Mono"
  // pode cair em fontes diferentes no Flutter Linux e alargar cada celula.
  fontFamily: resolveGhosttyFontFamily(
    style.fontFamily,
    bundledJetBrainsMonoResolver: () =>
        GoogleFonts.jetBrainsMono(fontWeight: fontWeight).fontFamily,
  ),
  fontFamilyFallback: style.fontFamilyFallback,
  fontSize: style.fontSize * uiScale,
  fontWeight: fontWeight,
);

/// The xterm callback and Ghostty shortcut map accept the same gestures.
bool isTerminalPasteEvent(KeyEvent event) {
  if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.keyV) {
    return false;
  }
  final keyboard = HardwareKeyboard.instance;
  return !keyboard.isAltPressed &&
      !keyboard.isShiftPressed &&
      (keyboard.isControlPressed != keyboard.isMetaPressed);
}

/// Pointer changes repaint only this overlay; the terminal subtree stays put.
class _TerminalLineHoverPainter extends CustomPainter {
  _TerminalLineHoverPainter({
    required this.line,
    required this.cellHeight,
    required this.color,
  }) : super(repaint: line);
  final ValueNotifier<TerminalLineHit?> line;
  final double Function() cellHeight;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final hit = line.value;
    if (hit == null) return;
    final height = cellHeight();
    canvas.drawRect(
      Rect.fromLTWH(
        0,
        hit.firstViewportRow * height,
        size.width,
        (hit.lastViewportRow - hit.firstViewportRow + 1) * height,
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _TerminalLineHoverPainter old) =>
      old.line != line || old.color != color || old.cellHeight != cellHeight;
}
