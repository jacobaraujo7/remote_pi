import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cockpit/app/core/utils/login_shell.dart';

/// Resolve o caminho de um executável (`pi`, `node`, `remote-pi`, …) de forma
/// robusta — apps GUI não herdam a PATH do shell.
///
/// Estratégia preferida:
/// - **macOS/Linux**: `which <name>` no shell do usuário — primeiro login
///   (`-lc`), e se não achar, interativo (`-ic`) pra cobrir nvm (PATH no
///   `.bashrc`/`.zshrc`). Enxerga a PATH real — mais seguro que adivinhar prefixos.
/// - **Windows**: `where <name>`, que já resolve PATHEXT (`pi.cmd`/`pi.exe`/…).
///
/// Fallbacks (quando o which/where não acha): os caminhos conhecidos abaixo e,
/// por fim, o próprio [name] (deixa o SO resolver no spawn).
///
/// - [unixCandidates]: caminhos absolutos testados em ordem (macOS/Linux).
/// - [unixHomeRelative]: caminhos relativos a `$HOME` (ex.: `.local/bin/pi`).
/// - [windowsExtraDirs]: diretórios absolutos extras a sondar no Windows
///   (ex.: `C:\Program Files\nodejs`), além da PATH e de `%APPDATA%\npm`.
/// Existe (e dá pra executar) o arquivo em [path]?
///
/// **Não** basta `File.exists()` no Windows: os **App Execution Aliases** do
/// MSIX/Store — como o `pwsh.exe` do PowerShell 7, e também `python.exe`,
/// `winget.exe` — são reparse points de 0 byte que as APIs de arquivo NÃO
/// conseguem abrir (`errno 1920`, `ERROR_CANT_ACCESS_FILE`). Para o `File` eles
/// simplesmente não existem, embora o `CreateProcess` os resolva sem problema e
/// o `where` os liste. E é justamente por alias que esses comandos entram na
/// PATH do usuário — a única PATH que um app GUI herda.
///
/// O Dart os enxerga como **link**, então o `Link.exists()` fecha o buraco.
Future<bool> _executablePathExists(String path) async {
  if (await File(path).exists()) return true;
  return Link(path).exists();
}

/// `true` se [exec] dá pra resolver para um caminho real — usado pra mostrar o
/// status (● encontrado / ○ ausente) de um language server na tela "Language".
/// Caminho absoluto: testa existência direta. Nome simples: resolve via
/// [resolveExecutable] e confirma que achou algo além do próprio nome.
Future<bool> isExecutableAvailable(String exec) async {
  final name = exec.trim();
  if (name.isEmpty) return false;
  if (name.contains('/') || name.contains(r'\')) {
    return _executablePathExists(name);
  }
  final resolved = await resolveExecutable(name);
  return resolved != name && await _executablePathExists(resolved);
}

Future<String> resolveExecutable(
  String name, {
  List<String> unixCandidates = const [],
  List<String> unixHomeRelative = const [],
  List<String> windowsExtraDirs = const [],
}) async {
  if (Platform.isWindows) {
    final viaWhere = await _windowsWhere(name);
    if (viaWhere != null) return viaWhere;

    // Fallback: varre PATH×PATHEXT, %APPDATA%\npm e diretórios extras.
    final fromPath = await _searchWindowsPath(name);
    if (fromPath != null) return fromPath;
    final appData = Platform.environment['APPDATA'];
    if (appData != null) {
      for (final ext in const ['cmd', 'exe', 'bat']) {
        final shim = '$appData\\npm\\$name.$ext';
        if (await File(shim).exists()) return shim;
      }
    }
    for (final dir in windowsExtraDirs) {
      for (final ext in const ['exe', 'cmd', 'bat']) {
        final candidate = '$dir\\$name.$ext';
        if (await File(candidate).exists()) return candidate;
      }
    }
    return name;
  }

  // macOS/Linux: `which` via shell de login (PATH completa do usuário).
  final viaWhich = await unixWhich(name);
  if (viaWhich != null) return viaWhich;

  // Fallback: caminhos conhecidos.
  for (final candidate in unixCandidates) {
    if (await File(candidate).exists()) return candidate;
  }
  final home = Platform.environment['HOME'];
  if (home != null) {
    for (final rel in unixHomeRelative) {
      final candidate = '$home/$rel';
      if (await File(candidate).exists()) return candidate;
    }
  }
  return name;
}

/// `which <name>` no shell do usuário, pra herdar a PATH real (npm/nvm/brew) que
/// o processo GUI não tem. Devolve o 1º caminho existente, ou `null`.
///
/// Tenta em duas etapas:
/// 1. **login** (`-lc`): carrega `.zprofile`/`.bash_profile`/`.profile`. Cobre
///    Homebrew, npm global, instaladores que escrevem no profile de login. Não
///    é interativo → sem o erro de job control.
/// 2. **interativo** (`-ic`): só se o login não achar. Sourceia `.bashrc`/
///    `.zshrc`, onde o **nvm** mete a PATH (guardada atrás do check de
///    interatividade). Em sistemas sem tty (ex.: Linux ARM) o shell solta
///    "cannot set terminal process group / no job control" no **stderr** — que
///    o processo captura e nós ignoramos; lemos só o `stdout`. Por isso
///    **não** gateamos no `exitCode`: parseamos a saída direto.
Future<String?> unixWhich(String name) async {
  final shell = await resolveLoginShell();
  final login = await _runWhich(shell, ['-lc', 'which $name']);
  if (login != null) return login;
  final probe = interactiveWhichProbe(shell, name, linux: Platform.isLinux);
  return _runWhich(probe.first, probe.skip(1).toList());
}

// Bash may stop the entire foreground process group while enabling job
// control. Keep the interactive fallback away from the launching terminal.
List<String> interactiveWhichProbe(String shell, String name, {required bool linux}) {
  return [
    if (linux) ...['/usr/bin/setsid', '-w'],
    shell,
    '-ic',
    'which $name',
  ];
}

/// Roda `which` e devolve o 1º caminho absoluto existente no stdout (ignora
/// exitCode e ruído de stderr). `null` se não achar / timeout / erro.
Future<String?> _runWhich(String shell, List<String> args) async {
  try {
    final process = await Process.start(shell, args);
    try {
      await process.stdin.close();
      final results = await Future.wait<Object?>([
        process.stdout.transform(utf8.decoder).join(),
        process.stderr.drain<void>().then((_) => null),
        process.exitCode,
      ], eagerError: true).timeout(const Duration(seconds: 4));
      for (final line in (results.first as String).split('\n')) {
        final p = line.trim();
        if (p.startsWith('/') && await File(p).exists()) return p;
      }
    } on TimeoutException {
      process.kill(ProcessSignal.sigkill);
    }
  } catch (_) {
    // shell ausente / timeout / erro → cai pra próxima tentativa/fallback.
  }
  return null;
}

/// `where <name>` no Windows — resolve PATHEXT e devolve o 1º caminho existente.
/// Aceita App Execution Alias do MSIX (ver [_executablePathExists]).
Future<String?> _windowsWhere(String name) async {
  try {
    final res = await Process.run('where', [
      name,
    ], runInShell: true).timeout(const Duration(seconds: 4));
    if (res.exitCode != 0) return null;
    for (final line in (res.stdout as String? ?? '').split('\n')) {
      final p = line.trim();
      if (p.isNotEmpty && await _executablePathExists(p)) return p;
    }
  } catch (_) {
    // where indisponível / timeout → cai pros fallbacks.
  }
  return null;
}

/// Varre cada diretório do `PATH` testando `name` + cada extensão do `PATHEXT`
/// (`.COM;.EXE;.BAT;.CMD;…`). Devolve o caminho absoluto do primeiro hit, ou
/// `null`. Específico de Windows.
Future<String?> _searchWindowsPath(String name) async {
  final pathEnv = Platform.environment['PATH'] ?? '';
  final pathExt = (Platform.environment['PATHEXT'] ?? '.COM;.EXE;.BAT;.CMD')
      .split(';')
      .where((e) => e.isNotEmpty)
      .toList();
  for (final dir in pathEnv.split(';')) {
    if (dir.isEmpty) continue;
    for (final ext in pathExt) {
      final candidate = '$dir\\$name$ext';
      if (await _executablePathExists(candidate)) return candidate;
    }
  }
  return null;
}
