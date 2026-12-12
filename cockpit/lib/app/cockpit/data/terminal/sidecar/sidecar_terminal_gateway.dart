import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cockpit/app/cockpit/data/terminal/pty_terminal_gateway.dart';
import 'package:cockpit/app/cockpit/data/terminal/sidecar/sidecar_terminal_connector.dart';
import 'package:cockpit/app/cockpit/domain/contracts/terminal_gateway.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';
import 'package:cockpit/app/core/utils/spawn_directory.dart';
import 'package:cockpit_core/cockpit_core.dart';
import 'package:cockpit_remote/cockpit_remote.dart';

/// [TerminalGateway] servido pelo `cockpit-server` sidecar via loopback
/// (plano 58, Wave 1). A UI não sabe a diferença: mesmo contrato, mesmos
/// bytes; o PTY nasce no servidor e o emulador continua no cliente.
///
/// `start()` é síncrono no contrato, mas conectar/abrir é assíncrono — as
/// operações chegadas antes do backend ficar pronto entram numa fila e são
/// aplicadas na ordem. Se o sidecar não estiver disponível, o gateway cai
/// para um [PtyTerminalGateway] in-process (mesmo comportamento de sempre).
class SidecarTerminalGateway
    implements TerminalGateway, RecoverableTerminalGateway {
  SidecarTerminalGateway(this._connector);

  final SidecarTerminalConnector _connector;

  // Backend remoto (quando o sidecar respondeu).
  RemoteTerminalService? _service;
  String? _sessionId;
  int? _rootPid;
  StreamSubscription<PtyEvent>? _attachment;
  final _disconnectionChanges = StreamController<bool>.broadcast();
  bool _disconnected = false;
  bool _recovering = false;
  int _nextOffset = 0;
  ({int rows, int columns})? _pendingSize;

  @override
  Stream<bool> get disconnectionChanges => _disconnectionChanges.stream;

  /// Créditos de flow control por CONTADOR acumulado, não por fila de
  /// chunks: cada [acknowledgeOutput] devolve TUDO que foi entregue e ainda
  /// não confirmado. Imune ao caso em que o Utf8Decoder segura uma sequência
  /// parcial e o coalescer suprime o add vazio (ack daquele chunk nunca
  /// viria; com fila, a janela do servidor vazaria até stall).
  int _bytesDelivered = 0;
  int _bytesAcked = 0;

  // Backend local (fallback).
  PtyTerminalGateway? _local;

  final StreamController<List<int>> _output = StreamController<List<int>>();
  final List<void Function()> _queued = [];
  bool _ready = false;
  bool _killed = false;
  SpawnDirectory? _spawnDirectory;

  @override
  SpawnDirectory? get spawnDirectory =>
      _local?.spawnDirectory ?? _spawnDirectory;

  // pid do processo raiz do PTY. Sidecar é local (loopback), então o pid vale
  // pro monitor de harness (turn status via árvore de processos). No fallback
  // in-process, delega ao gateway local.
  @override
  int? get rootProcessId => _local?.rootProcessId ?? _rootPid;

  @override
  int? get wslProcessId => null;

  @override
  Stream<List<int>> get output => _output.stream;

  @override
  void start({
    required String workingDirectory,
    required TerminalProfile profile,
    int rows = 25,
    int columns = 80,
    Map<String, String> extraEnv = const <String, String>{},
  }) {
    // Mesma resolução do gateway local: pasta sumida não é erro, é fallback
    // pro ancestral (a ui/ avisa lendo spawnDirectory).
    final dir = resolveSpawnDirectory(workingDirectory);
    _spawnDirectory = dir;
    unawaited(_init(dir, profile, rows, columns, extraEnv));
  }

  Future<void> _init(
    SpawnDirectory dir,
    TerminalProfile profile,
    int rows,
    int columns,
    Map<String, String> extraEnv,
  ) async {
    final service = await _connector.ensure();
    if (_killed) return;

    if (service == null) {
      // Fallback in-process: replica exatamente o caminho de hoje.
      final local = _local = PtyTerminalGateway();
      local.start(
        workingDirectory: dir.requested,
        profile: profile,
        rows: rows,
        columns: columns,
        extraEnv: extraEnv,
      );
      unawaited(_output.addStream(local.output));
      _flushQueue();
      return;
    }

    try {
      final info = await service.open(
        PtySpawnSpec(
          executable: profile.executable,
          arguments: profile.args,
          workingDirectory: dir.path.isEmpty ? null : dir.path,
          environment: _terminalEnv(extraEnv),
          rows: rows,
          columns: columns,
          flowControlled: true,
        ),
      );
      if (_killed) {
        await service.kill(info.id);
        return;
      }
      _service = service;
      _sessionId = info.id;
      _rootPid = info.pid;
      _attach(service, info.id);
      _flushQueue();
    } on TerminalException {
      // Spawn remoto falhou (ex.: executável inexistente). Mesma semântica
      // do gateway local: o stream fecha e a sessão mostra o encerramento.
      _closeOutput();
    }
  }

  void _attach(RemoteTerminalService service, String id) {
    _attachment = service
        .attach(id, fromOffset: _nextOffset)
        .listen(
          (event) {
            if (_killed || _output.isClosed) return;
            switch (event) {
              case PtyOutputEvent(:final chunk):
                _nextOffset = chunk.offset + chunk.bytes.length;
                _bytesDelivered += chunk.bytes.length;
                _output.add(chunk.bytes);
              case PtyExitEvent():
                _closeOutput();
            }
          },
          onError: (Object _) => unawaited(_recover(service, id)),
          onDone: () => unawaited(_recover(service, id)),
        );
  }

  void _setDisconnected(bool value) {
    if (_disconnected == value || _disconnectionChanges.isClosed) return;
    _disconnected = value;
    _disconnectionChanges.add(value);
  }

  Future<void> _recover(RemoteTerminalService previous, String id) async {
    if (_killed || _output.isClosed || _recovering) return;
    _recovering = true;
    _setDisconnected(true);
    try {
      await _attachment?.cancel();
      _attachment = null;
      var delayMs = 0;
      while (!_killed && !_output.isClosed) {
        if (delayMs > 0) {
          await Future<void>.delayed(Duration(milliseconds: delayMs));
        }
        if (_killed || _output.isClosed) return;
        if (_connector.ownerExited(previous)) {
          _closeOutput();
          return;
        }
        delayMs = delayMs == 0 ? 250 : (delayMs * 2).clamp(250, 4000);
        try {
          final service = await _connector.reconnect(previous);
          if (_killed || _output.isClosed) return;
          if (service == null) continue;
          final session = await _findSession(service, id);
          if (_killed || _output.isClosed) return;
          if (session == null) {
            _closeOutput();
            return;
          }

          _service = service;
          // The sidecar reset outstanding credit when the old consumer left.
          _bytesAcked = _bytesDelivered;
          _attach(service, id);
          _setDisconnected(false);
          final size = _pendingSize;
          _pendingSize = null;
          if (session.isAlive && size != null) resize(size.rows, size.columns);
          return;
        } on TerminalException {
          continue;
        } on TimeoutException {
          continue;
        } on StateError {
          continue;
        } on SocketException {
          continue;
        }
      }
    } finally {
      _recovering = false;
    }
  }

  Future<PtySessionInfo?> _findSession(
    RemoteTerminalService service,
    String id,
  ) async {
    final sessions = await service.sessions().timeout(
      const Duration(seconds: 2),
    );
    return sessions
        .where((candidate) => candidate.id == id && candidate.pid == _rootPid)
        .firstOrNull;
  }

  void _flushQueue() {
    _ready = true;
    for (final op in _queued) {
      op();
    }
    _queued.clear();
  }

  void _run(void Function() op) {
    if (_killed || _disconnected || _output.isClosed) return;
    if (_ready) {
      op();
    } else {
      _queued.add(op);
    }
  }

  void _closeOutput() {
    if (!_output.isClosed) _output.close();
    if (!_disconnectionChanges.isClosed) _disconnectionChanges.close();
  }

  @override
  void write(List<int> data) => _run(() {
    final local = _local;
    if (local != null) return local.write(data);
    final id = _sessionId;
    if (id == null) return;
    unawaited(
      _service?.write(id, data is Uint8List ? data : Uint8List.fromList(data)),
    );
  });

  @override
  void resize(int rows, int columns) {
    if (_disconnected) {
      _pendingSize = (rows: rows, columns: columns);
      return;
    }
    _run(() {
      final local = _local;
      if (local != null) return local.resize(rows, columns);
      final id = _sessionId;
      if (id == null) return;
      unawaited(_service?.resize(id, rows, columns));
    });
  }

  @override
  void acknowledgeOutput() {
    final local = _local;
    if (local != null) return local.acknowledgeOutput();
    final id = _sessionId;
    final credit = _bytesDelivered - _bytesAcked;
    if (_disconnected || id == null || credit <= 0) return;
    _bytesAcked = _bytesDelivered;
    unawaited(_service?.ack(id, credit));
  }

  @override
  Future<void> kill() async {
    if (_killed) return;
    final id = _sessionId;
    final previous = _service;
    if (id != null && previous != null && !_output.isClosed) {
      await _killRemote(previous, id);
    }

    _killed = true;
    _queued.clear();
    await _local?.kill();
    await _attachment?.cancel();
    _closeOutput();
  }

  Future<void> _killRemote(RemoteTerminalService previous, String id) async {
    if (_connector.ownerExited(previous)) return;
    try {
      final service = await _connector.reconnect(previous);
      if (service == null) {
        throw const TerminalException(
          TerminalErrorKind.transport,
          'Terminal is disconnected. Try closing it again after reconnection.',
        );
      }

      await service.kill(id);
      // The server dispatches kill and list in order on the same connection.
      // A successful write to the transport alone does not confirm closure.
      if ((await _findSession(service, id))?.isAlive == true) {
        throw const TerminalException(
          TerminalErrorKind.transport,
          'The terminal process did not exit. Try closing it again.',
        );
      }
    } on Object {
      if (!_output.isClosed && !_connector.ownerExited(previous)) rethrow;
    }
  }

  /// Mesmo ambiente que o [PtyTerminalGateway] anuncia (TERM/COLORTERM, ver
  /// racional lá) — o servidor funde por cima do ambiente dele próprio.
  Map<String, String> _terminalEnv(Map<String, String> extraEnv) => {
    ...Platform.environment,
    if (!Platform.isWindows) 'TERM': 'xterm-256color',
    'COLORTERM': 'truecolor',
    ...extraEnv,
  };
}
