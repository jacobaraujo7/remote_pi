import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cockpit/app/core/data/setup/remote_pi_resolver.dart';

import 'package:cockpit/app/cockpit/domain/contracts/terminal_status_server.dart';
import 'package:cockpit/app/core/utils/child_process_lifetime.dart';
import 'package:cockpit/app/core/utils/user_home.dart';
import 'package:cockpit_remote/cockpit_remote.dart';
import 'package:flutter/foundation.dart';

/// Garante um `cockpit-server` sidecar de pé e devolve o serviço de terminais
/// remoto conectado a ele via loopback (plano 58, Wave 1).
///
/// Ciclo de vida (decisões F/I do plano):
/// - Cada instância do app cria seu próprio endpoint local. Só o filho
///   gerenciado por este conector pode ser usado para novas sessões ou replay.
/// - O EOF no stdin encerra o filho com o app. A conexão pode ser restabelecida
///   enquanto o mesmo filho continua vivo.
/// - `null` = sidecar indisponível (binário não empacotado/ambiente mínimo);
///   o chamador faz fallback pro PTY in-process e o app segue como antes.
/// - **Veredito negativo é definitivo pela sessão do app** ([unavailableReason]):
///   sem isso, cada aba nova repetia o backoff inteiro do passo 3 — foi o que
///   deixou toda aba de terminal ~5.8s mais lenta na 1.28.0, com o bundle
///   universal quebrado pelo `lipo`.
class SidecarTerminalConnector implements TurnStatusSource {
  SidecarTerminalConnector()
    : _isolatedRootOverride = null,
      _serverBinaryOverride = null;

  @visibleForTesting
  SidecarTerminalConnector.forTesting({
    required String isolatedRoot,
    required String serverBinary,
  }) : _isolatedRootOverride = isolatedRoot,
       _serverBinaryOverride = serverBinary;

  final String? _isolatedRootOverride;
  final String? _serverBinaryOverride;
  final String _socketName = _newSocketName();

  String? get _isolatedRoot => _isolatedRootOverride ?? cockpitIsolatedRoot();

  RemoteConnection? _connection;
  RemoteTerminalService? _service;
  Future<RemoteTerminalService?>? _inflight;
  Process? _child;
  final _serverPids = Expando<int>();
  bool _disposed = false;

  /// Por que o sidecar não está disponível, ou `null` enquanto ele serve.
  /// Uma vez preenchido, [ensure] devolve `null` na hora (fallback in-process)
  /// em vez de tentar spawnar de novo a cada terminal. Sobrevive à sessão do
  /// app; um sidecar quebrado não conserta sozinho, e insistir só custa tempo
  /// na abertura de cada aba.
  String? unavailableReason;

  RemoteTerminalService? _giveUp(String reason) {
    unavailableReason = reason;
    debugPrint('sidecar: $reason; using local PTY');
    return null;
  }

  /// Status de turno (spinner/chime/notificação) dos agentes rodando nas PTYs
  /// do sidecar. Mesmo mecanismo do [RemoteHostConnector], e pela mesma razão:
  /// o PTY não nasce mais dentro do app, e o SERVIDOR injeta o socket de
  /// status DELE no env (ver `remote_server.dart`, caso `PtyOpen`),
  /// sobrescrevendo o do cliente. Logo o hook do agente reporta ao sidecar, e
  /// o único caminho de volta é este broadcast do protocolo — sem assiná-lo, o
  /// turn-status local simplesmente sumia.
  final _turnStatus = StreamController<ClaudeStatusUpdate>.broadcast();
  StreamSubscription<RemoteTurnStatus>? _turnSub;

  @override
  Stream<ClaudeStatusUpdate> get turnStatus => _turnStatus.stream;

  void _bindTurnStatus() {
    _turnSub?.cancel();
    _turnSub = _service?.turnStatus.listen(
      (s) => _turnStatus.add(
        ClaudeStatusUpdate(
          paneId: s.paneId,
          status: s.status,
          event: s.event,
          sessionId: s.sid,
          transcriptPath: s.transcriptPath,
          harness: s.harness,
          subagentId: s.subagentId,
          subagentType: s.subagentType,
          eventAt: s.eventAt,
          contextTokens: s.contextTokens,
          contextWindow: s.contextWindow,
          graphRecipient: s.graphRecipient,
          graphSelfName: s.graphSelfName,
        ),
      ),
    );
  }

  /// Serviço conectado, reusando a conexão viva; reconecta (ou respawna) se
  /// o sidecar caiu. Nunca lança: falha vira `null` (fallback local).
  Future<RemoteTerminalService?> ensure() {
    if (_disposed || unavailableReason != null) return Future.value(null);
    final connection = _connection;
    if (connection != null && connection.isOpen) {
      return Future.value(_service);
    }
    return _inflight ??= _connect().whenComplete(() => _inflight = null);
  }

  /// Whether the child that owned this service has definitively stopped.
  bool ownerExited(RemoteTerminalService service) {
    final ownerPid = _serverPids[service];
    return ownerPid != null && (_disposed || _child?.pid != ownerPid);
  }

  /// Restore access to the server that owns an existing PTY without spawning
  /// or evicting a server. Concurrent callers share the connection attempt.
  Future<RemoteTerminalService?> reconnect(
    RemoteTerminalService previous,
  ) async {
    final expectedPid = _serverPids[previous];
    if (_disposed || expectedPid == null) return null;
    if (_connection?.isOpen == true) {
      return _connection?.serverPid == expectedPid ? _service : null;
    }
    final service = await (_inflight ??= _connectExisting(
      expectedPid,
    ).whenComplete(() => _inflight = null));
    return service != null && _serverPids[service] == expectedPid
        ? service
        : null;
  }

  Future<RemoteTerminalService?> _connectExisting(int expectedPid) async {
    final socketPath = _socketPath();
    if (socketPath == null) return null;
    final connection = await _tryConnect(socketPath);
    if (connection == null) return null;
    if (_disposed || connection.serverPid != expectedPid) {
      await connection.close();
      return null;
    }
    return _adopt(connection);
  }

  Future<RemoteTerminalService?> _connect() async {
    try {
      final socketPath = _socketPath();
      if (socketPath == null) return _giveUp('no home directory');

      final current = _child;
      if (current != null) {
        final service = await _connectExisting(current.pid);
        // A transient failure must not spawn over an endpoint still owned by
        // our live child. Another call can retry the connection later.
        if (service != null || _disposed || identical(_child, current)) {
          return service;
        }
      }

      final binary = _resolveServerBinary();
      if (binary == null) {
        return _giveUp('cockpit-server binary not found');
      }
      // Bundle `bin/` + `lib/`: as dylibs (anaki via rpath, pty via env) ficam
      // em ../lib relativo ao exe (@executable_path/../lib). O nome da lib do
      // PTY muda por plataforma; se ela não estiver em ../lib, o próprio
      // servidor ainda a procura ao lado do seu executável (ver openPtyDylib),
      // que é onde os bundles de Windows/Linux a colocam.
      final libDir = '${File(binary).parent.parent.path}/lib';
      final ptyDylib = File('$libDir/${_ptyLibName()}');
      final child = await Process.start(
        binary,
        serverArguments(
          socketPath: socketPath,
          isolatedRuntime: _isolatedRoot != null,
        ),
        environment: {
          ...Platform.environment,
          if (ptyDylib.existsSync()) 'COCKPIT_PTY_DYLIB': ptyDylib.path,
        },
      );
      if (_disposed) {
        await _stopChild(child);
        return null;
      }
      _child = child;
      tieChildToThisProcess(child.pid);
      // Drena stdout/stderr: pipe cheio bloquearia o servidor (e SIGPIPE já
      // é tratado no AppDelegate, lição do fechamento silencioso). O stderr,
      // além de drenado, é GUARDADO: é a única explicação de um sidecar que
      // morre no arranque (binário inválido, dylib faltando) — antes ia pro
      // lixo e a falha ficava muda.
      unawaited(child.stdout.drain<void>());
      final diagnostics = StringBuffer();
      child.stderr.transform(const Utf8Decoder(allowMalformed: true)).listen((
        chunk,
      ) {
        if (diagnostics.length < 2000) diagnostics.write(chunk);
      }, onError: (_) {});

      // Morte do filho é resposta definitiva: para de esperar na hora. Sem
      // isto, um servidor que nem chega a abrir o socket ainda custava os
      // 5,75s do backoff completo — em CADA aba nova.
      var died = false;
      var exitCode = 0;
      unawaited(
        child.exitCode.then((code) {
          died = true;
          exitCode = code;
          if (identical(_child, child)) _child = null;
        }),
      );

      // 3. Retry com backoff curto até o listener subir.
      for (var attempt = 0; attempt < 20; attempt++) {
        await Future<void>.delayed(Duration(milliseconds: 50 + attempt * 25));
        if (_disposed) return null;
        if (died) {
          final why = diagnostics.toString().trim();
          return _giveUp(
            'server exited with code $exitCode${why.isEmpty ? '' : ': $why'}',
          );
        }
        final service = await _connectExisting(child.pid);
        if (service != null) return service;
      }
      return _giveUp('server did not come up');
    } catch (e) {
      return _giveUp('unavailable ($e)');
    }
  }

  RemoteTerminalService _adopt(RemoteConnection connection) {
    _connection = connection;
    final service = _service = RemoteTerminalService(connection);
    _serverPids[service] = connection.serverPid;
    _bindTurnStatus(); // reassina a cada (re)conexão/respawn do sidecar.
    return _service!;
  }

  Future<RemoteConnection?> _tryConnect(String socketPath) async {
    if (!File(socketPath).existsSync()) return null;
    try {
      return await RemoteConnection.connect(
        socketPath,
        clientName: 'cockpit-gui',
        // Mesma máquina: as PTYs mantêm o COCKPIT_STATUS_SOCK do app, que é
        // por onde a CLI interna (`cockpit send`, `list-tabs`, `db`) fala. Um
        // host remoto sobrescreve, porque lá o socket do app é inalcançável.
        local: true,
      );
    } catch (_) {
      return null; // socket velho/morto; o bind do servidor novo o substitui.
    }
  }

  /// The private acceptance instance must not rewrite the live agents' setup.
  @visibleForTesting
  static List<String> serverArguments({
    required String socketPath,
    required bool isolatedRuntime,
  }) => [
    '--socket',
    socketPath,
    '--exit-on-idle',
    '15',
    // Parent stdin EOF ends the child after an abrupt app shutdown too.
    '--exit-on-parent-close',
    if (isolatedRuntime) ...['--no-hooks', '--no-skills'],
  ];

  String? _socketPath() {
    final home = _isolatedRoot ?? userHome();
    if (home == null) return null;
    final dir = Directory('$home/.cockpit');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return '${dir.path}/$_socketName';
  }

  static String _newSocketName() {
    final random = Random.secure();
    final suffix = List.generate(
      12,
      (_) => random.nextInt(16).toRadixString(16),
    );
    return 'cockpit-${suffix.join()}.sock';
  }

  /// Resolve o binário NATIVO do servidor no bundle `bin/`+`lib/`.
  /// Bundles de outras plataformas são usados apenas pelo bootstrap SSH.
  String? _resolveServerBinary() =>
      _serverBinaryOverride ?? resolveServerBundleBinary();

  /// Nome da lib nativa do PTY por plataforma (o servidor a carrega por FFI).
  static String _ptyLibName() => Platform.isMacOS
      ? 'libcockpit_pty.dylib'
      : Platform.isLinux
      ? 'libcockpit_pty.so'
      : 'cockpit_pty.dll';

  /// Nome do executável do servidor no disco (Windows carrega a extensão).
  static String get serverExeName => serverExeNameFor(hostOs);

  static String serverExeNameFor(String os) =>
      os == 'windows' ? 'cockpit-server.exe' : 'cockpit-server';

  /// Mesmo executável, com sufixo de arquitetura (`cockpit-server-arm64`).
  ///
  /// Um bundle macOS universal **não pode** ter um exe fat: o AOT do Dart
  /// carrega o snapshot anexado ao próprio arquivo e o container fat que o
  /// `lipo` produz o esconde do `dartaotruntime` ("is not an AOT snapshot") —
  /// o binário morre nas duas arquiteturas. Então o bundle traz uma fatia por
  /// arquitetura, cada uma um Mach-O fino e válido, e quem escolhe é o
  /// runtime. Ver `tool/lipo-server-bundle.sh`.
  static String serverExeFor(String arch, {String? os}) =>
      (os ?? hostOs) == 'windows'
      ? 'cockpit-server-$arch.exe'
      : 'cockpit-server-$arch';

  /// Arquitetura deste processo (`arm64` | `x64`), lida do `Platform.version`
  /// (`... on "macos_arm64"`) — a fonte confiável, como no resolver de perfis.
  static String get hostArch =>
      Platform.version.toLowerCase().contains('arm') ? 'arm64' : 'x64';

  /// Escolhe o executável do servidor dentro de um `bin/`, preferindo a fatia
  /// de [arch]. O nome sem sufixo só é elegível para a arquitetura deste
  /// processo, salvo quando [targetSpecificDir] garante a arquitetura no nome
  /// do diretório (`targets/linux-arm64`).
  static String? serverBinaryIn(
    String binDir, {
    String? os,
    String? arch,
    bool targetSpecificDir = false,
  }) {
    final requestedOs = os ?? hostOs;
    final requestedArch = arch ?? hostArch;
    for (final name in <String>[
      serverExeFor(requestedArch, os: requestedOs),
      if (targetSpecificDir || requestedArch == hostArch)
        serverExeNameFor(requestedOs),
    ]) {
      final candidate = '$binDir/$name';
      if (File(candidate).existsSync()) return candidate;
    }
    return null;
  }

  /// Resolve o binário do servidor num bundle produzido por `dart build cli`.
  ///
  /// O bundle nativo mantém o layout histórico `<root>/{bin,lib}`. Targets de
  /// bootstrap cross-platform ficam isolados em
  /// `<root>/targets/<os>-<arch>/{bin,lib}`, para o sidecar local nunca escolher
  /// por engano um ELF e para o bootstrap inferir as libs do mesmo target a
  /// partir do caminho do executável.
  ///
  /// Ordem das raízes: env (somente target nativo) → bundle do app →
  /// app-managed (`~/.cockpit/server`) → build de dev.
  static String? resolveServerBundleBinary({String? os, String? arch}) =>
      resolveServerBundleBinaryFrom(
        os: os ?? hostOs,
        arch: arch ?? hostArch,
        nativeBinDirs: serverBundleBinDirs(),
        environmentBinary: Platform.environment['COCKPIT_SERVER_BIN'],
      );

  /// Núcleo injetável do resolver: permite provar que nem o env override nem o
  /// nome puro escapam para um host da mesma plataforma em outra arquitetura.
  @visibleForTesting
  static String? resolveServerBundleBinaryFrom({
    required String os,
    required String arch,
    required List<String> nativeBinDirs,
    String? environmentBinary,
  }) {
    if (os == hostOs && arch == hostArch) {
      final fromEnv = environmentBinary;
      if (fromEnv != null && fromEnv.isNotEmpty && File(fromEnv).existsSync()) {
        return fromEnv;
      }
    }
    for (final nativeBinDir in nativeBinDirs) {
      final found = serverBinaryInBundle(
        Directory(nativeBinDir).parent.path,
        os: os,
        arch: arch,
      );
      if (found != null) return found;
    }
    return null;
  }

  /// Resolve dentro de uma raiz de bundle explícita. Separado para tornar o
  /// contrato de layout verificável sem depender da localização do executável.
  @visibleForTesting
  static String? serverBinaryInBundle(
    String root, {
    required String os,
    required String arch,
  }) {
    final binDir = os == hostOs ? '$root/bin' : '$root/targets/$os-$arch/bin';
    return serverBinaryIn(
      binDir,
      os: os,
      arch: arch,
      targetSpecificDir: os != hostOs,
    );
  }

  /// Sistema deste processo no mesmo vocabulário de `uname`/`probeHost`.
  static String get hostOs => Platform.isMacOS
      ? 'darwin'
      : Platform.isLinux
      ? 'linux'
      : 'windows';

  /// Pastas `bin/` onde o bundle do servidor pode estar, em ordem de prioridade.
  static List<String> serverBundleBinDirs() {
    final home = userHome();
    return <String>[
      if (Platform.isMacOS)
        // .app/Contents/MacOS/<exe> → ../Resources/cockpit-server-bundle/bin
        '${File(Platform.resolvedExecutable).parent.parent.path}'
            '/Resources/cockpit-server-bundle/bin'
      else
        // Windows/Linux: o bundle é instalado ao lado do executável, mesmo
        // lugar do cockpit-hook e da cockpit-cli (ver os CMakeLists).
        '${File(Platform.resolvedExecutable).parent.path}'
            '/cockpit-server-bundle/bin',
      if (home != null) '$home/.cockpit/server/bin',
      '${Directory.current.path}/build/server-bundle/bin',
    ];
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _turnSub?.cancel();
    await _turnStatus.close();
    await _connection?.close();
    _connection = null;
    _service = null;
    final child = _child;
    _child = null;
    if (child != null) await _stopChild(child);
  }

  static Future<void> _stopChild(Process child) async {
    try {
      await child.stdin.close();
    } on Object {
      child.kill();
    }
    try {
      await child.exitCode.timeout(const Duration(seconds: 4));
    } on TimeoutException {
      child.kill(ProcessSignal.sigkill);
    }
  }
}
