import 'dart:convert';

import 'package:cockpit/app/core/domain/entities/app_settings.dart';
import 'package:cockpit/app/core/terminal/terminal_controller.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flterm/flterm.dart' as ghost;
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final engine in TerminalEngine.values) {
    group('${engine.name} terminal controller', () {
      late CockpitTerminalController terminal;

      setUp(() => terminal = createTerminalController(engine));
      tearDown(() => terminal.dispose());

      test('renders VT output as plain text', () {
        terminal.write('\x1b[31mhello\x1b[0m');

        expect(terminal.plainLines().join('\n'), contains('hello'));
      });

      test('plainText removes ANSI and synthetic trailing grid rows', () {
        terminal.write('\x1b[31mfirst\x1b[0m\r\nsecond');

        expect(terminal.plainText(), 'first\nsecond');
      });

      test('plainText keeps content in the last terminal column', () {
        terminal.write(List.filled(80, 'x').join());

        expect(terminal.plainText(), List.filled(80, 'x').join());
      });

      test('clearBuffer clears screen without emitting PTY input', () {
        if (terminal case final GhosttyTerminalController ghostty) {
          ghostty.handleResize(80, 25);
        }
        final output = <int>[];
        terminal.onOutput = output.addAll;
        terminal.write('visible');

        terminal.clearBuffer();

        expect(terminal.plainText(), isEmpty);
        expect(output, isEmpty);
      });

      test('paste emits bytes for the PTY', () {
        final output = <int>[];
        terminal.onOutput = output.addAll;

        terminal.paste('olá');

        expect(utf8.decode(output), 'olá');
      });

      test('reports OSC title changes', () {
        String? title;
        terminal.onTitleChanged = (value) => title = value;

        terminal.write('\x1b]0;workspace\x07');

        expect(title, 'workspace');
      });

      test('restores persisted output', () {
        terminal.restore('restored');

        if (terminal case final GhosttyTerminalController ghostty) {
          expect(terminal.plainLines().join('\n'), isNot(contains('restored')));
          ghostty.handleResize(120, 40);
        }

        expect(terminal.plainLines().join('\n'), contains('restored'));
      });
    });
  }

  group('engine sem gate de plataforma (Ghostty destravado no Windows)', () {
    // Com os fixes do fork (text input #114 + scroll wheel/trackpad), o Ghostty
    // voltou a ser selecionável e honrado em todas as plataformas, inclusive
    // Windows — a escolha não cai mais pra xterm.
    for (final platform in [TargetPlatform.windows, TargetPlatform.macOS]) {
      test('selecionável e honrado em $platform', () {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        expect(terminalEngineIsSelectable, isTrue);
        expect(
          resolveTerminalEngine(TerminalEngine.ghostty),
          TerminalEngine.ghostty,
        );
        expect(
          resolveTerminalEngine(TerminalEngine.xterm),
          TerminalEngine.xterm,
        );
      });
    }
  });

  group('Ghostty replay não vaza resposta de query pro PTY', () {
    test(
      'restore (scrollback) com Primary DA não emite resposta no onOutput',
      () {
        final terminal = GhosttyTerminalController();
        addTearDown(terminal.dispose);
        final out = <int>[];
        terminal.onOutput = out.addAll;
        // Query embutida no histórico restaurado (Primary DA `ESC[c`).
        terminal.restore('\x1b[c');
        // Dispara o flush do replay (o restore fica na fila até o 1º resize).
        terminal.handleResize(120, 40);
        // A resposta (`ESC[?...c`) foi suprimida — não vaza pro PTY.
        expect(out, isEmpty);
      },
    );

    test('bounds live output when a restored terminal is never laid out', () {
      final terminal = GhosttyTerminalController();
      addTearDown(terminal.dispose);
      final replies = <String>[];
      terminal.onOutput = (bytes) => replies.add(utf8.decode(bytes));
      terminal.restore('\x1b[crestored-history\r\n');

      terminal.write('live-start\x1b[c\r\n');
      expect(replies, isEmpty);

      // A restored workspace can receive PTY output before any view exists.
      // Simulate that path without mounting a Flutter desktop window.
      final chunk = 'x' * 4096;
      for (var i = 0; i < 80; i++) {
        terminal.write(chunk);
      }
      terminal.write('\r\nlive-tail');

      expect(replies, hasLength(1));
      expect(terminal.plainText(), contains('restored-history'));
      expect(terminal.plainText(), endsWith('live-tail'));
      terminal.handleResize(120, 40);
      expect(replies, hasLength(1));
      expect(terminal.plainText(), endsWith('live-tail'));
    });

    test('live queries complete when no later output or resize arrives', () {
      fakeAsync((time) {
        final terminal = GhosttyTerminalController();
        try {
          final replies = <String>[];
          terminal.onOutput = (bytes) => replies.add(utf8.decode(bytes));
          terminal.restore('\x1b[chistory\r\n');
          terminal.write('\x1b[c');
          expect(replies, isEmpty);

          time.elapse(const Duration(seconds: 1));

          expect(replies, hasLength(1));
          expect(terminal.plainText(), 'history');
        } finally {
          terminal.dispose();
        }
      });
    });

    test(
      'background replay ignores old clipboard writes and allows live writes',
      () async {
        final clipboard = <String>[];
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'Clipboard.setData') {
            clipboard.add((call.arguments as Map)['text'] as String);
          }
          return null;
        });
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        final terminal = GhosttyTerminalController();
        addTearDown(terminal.dispose);
        terminal.restore('\x1b]52;c;b2xk\x07');
        terminal.write('\x1b]52;c;bGl2ZQ==\x07');

        await Future<void>.delayed(const Duration(milliseconds: 650));

        expect(clipboard, ['live']);
      },
    );

    test('write ao vivo com Primary DA responde normalmente', () {
      final terminal = GhosttyTerminalController();
      addTearDown(terminal.dispose);
      // Marca o resize inicial (sem defer) pra `write` não cair na fila.
      terminal.handleResize(120, 40);
      final out = <int>[];
      terminal.onOutput = out.addAll;
      terminal.write('\x1b[c');
      expect(out, isNotEmpty);
    });
  });

  testWidgets('Ghostty restores OSC state after the initial layout', (
    tester,
  ) async {
    final terminal = GhosttyTerminalController();
    addTearDown(terminal.dispose);
    terminal.restore('\x1b]7;file:///tmp\x07restored');

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: 800,
          height: 600,
          child: ghost.TerminalView(controller: terminal.controller),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(terminal.controller.pwd, 'file:///tmp');
    expect(terminal.plainLines().join('\n'), contains('restored'));
  });
}
