import 'dart:async';

import 'package:cockpit/app/cockpit/domain/contracts/terminal_scrollback_store.dart';
import 'package:cockpit/app/cockpit/ui/session/terminal_session.dart';
import 'package:cockpit/app/core/domain/entities/app_settings.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/attachment_terminal_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('serializes scrollback snapshots across terminal sessions', () async {
    final store = _SlowScrollbackStore();
    final firstGateway = AttachmentTerminalGateway();
    final secondGateway = AttachmentTerminalGateway();

    TerminalSession open(String id, AttachmentTerminalGateway gateway) {
      return TerminalSession(
        id: id,
        projectId: id,
        workingDirectory: '/workspace',
        gateway: gateway,
        profile: const TerminalProfile(
          id: 'sh',
          label: 'Shell',
          executable: 'sh',
        ),
        engine: TerminalEngine.xterm,
        scrollbackStore: store,
      );
    }

    final first = open('first', firstGateway);
    final second = open('second', secondGateway);
    addTearDown(() async {
      store.finishAll();
      await first.dispose();
      await second.dispose();
    });

    firstGateway.emitOutput('first history\n');
    await _until(() => store.snapshots.isNotEmpty);
    secondGateway.emitOutput('second history\n');
    await _until(() => second.scrollbackSnapshot.isNotEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 1150));
    expect(store.snapshots, ['first history\n']);

    secondGateway.emitOutput('latest output\n');
    await _until(() => second.scrollbackSnapshot.endsWith('latest output\n'));
    await Future<void>.delayed(const Duration(milliseconds: 1150));
    expect(store.snapshots, ['first history\n']);

    store.finishNext();
    await _until(() => store.snapshots.length == 2);
    expect(store.snapshots.last, 'second history\nlatest output\n');
    store.finishNext();
  });

  test('coalesces pending scrollback saves behind a slow write', () async {
    final gateway = AttachmentTerminalGateway();
    final store = _SlowScrollbackStore();
    final session = TerminalSession(
      id: 'terminal',
      projectId: 'workspace',
      workingDirectory: '/workspace',
      gateway: gateway,
      profile: const TerminalProfile(
        id: 'sh',
        label: 'Shell',
        executable: 'sh',
      ),
      engine: TerminalEngine.xterm,
      scrollbackStore: store,
    );
    var disposed = false;
    addTearDown(() async {
      store.finishAll();
      if (!disposed) await session.dispose();
    });

    Future<void> output(String text) async {
      gateway.emitOutput(text);
      await _until(() => session.scrollbackSnapshot.endsWith(text));
      await Future<void>.delayed(const Duration(milliseconds: 1150));
    }

    await output('first\n');
    expect(store.snapshots, ['first\n']);
    await output('second\n');
    await output('third\n');
    expect(store.snapshots, ['first\n']);
    expect(session.scrollbackSnapshot, 'first\nsecond\nthird\n');

    store.finishNext();
    await Future<void>.delayed(Duration.zero);
    expect(store.snapshots, ['first\n', 'first\nsecond\nthird\n']);

    gateway.emitOutput('last\n');
    await _until(() => session.scrollbackSnapshot.endsWith('last\n'));
    await session.dispose();
    disposed = true;
    expect(store.snapshots, hasLength(2));

    store.finishNext();
    await _until(() => store.snapshots.length == 3);
    expect(store.snapshots.last, 'first\nsecond\nthird\nlast\n');
    store.finishNext();
    await Future<void>.delayed(Duration.zero);
  });
}

Future<void> _until(bool Function() predicate) async {
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (!predicate()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('Terminal output did not drain');
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

class _SlowScrollbackStore implements TerminalScrollbackStore {
  final snapshots = <String>[];
  final pending = <Completer<void>>[];
  bool _finished = false;

  void finishNext() => pending.removeAt(0).complete();

  void finishAll() {
    _finished = true;
    for (final completion in pending) {
      completion.complete();
    }
    pending.clear();
  }

  @override
  Future<void> save({
    required String projectId,
    required String sessionId,
    required String contents,
  }) {
    snapshots.add(contents);
    if (_finished) return Future.value();
    final done = Completer<void>();
    pending.add(done);
    return done.future;
  }

  @override
  Future<String?> load({
    required String projectId,
    required String sessionId,
  }) async => null;

  @override
  Future<void> delete({
    required String projectId,
    required String sessionId,
  }) async {}

  @override
  Future<void> pruneExcept(Set<String> keep) async {}
}
