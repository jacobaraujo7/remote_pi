import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:cockpit_pty/src/cockpit_pty_bindings_generated.dart';

const _libName = 'cockpit_pty';

final DynamicLibrary _dylib = () {
  if (Platform.isMacOS || Platform.isIOS) {
    return DynamicLibrary.open('$_libName.framework/$_libName');
  }
  if (Platform.isAndroid || Platform.isLinux) {
    return DynamicLibrary.open('lib$_libName.so');
  }
  if (Platform.isWindows) {
    return DynamicLibrary.open('$_libName.dll');
  }
  throw UnsupportedError('Unknown platform: ${Platform.operatingSystem}');
}();

final _bindings = CockpitPtyBindings(_dylib);

// Only the Windows backend releases the handle after all native workers exit.
final _releaseWindowsPty = _dylib.lookupFunction<
    Void Function(Pointer<PtyHandle>),
    void Function(Pointer<PtyHandle>)>('pty_release');

final _init = () {
  return _bindings.Dart_InitializeApiDL(NativeApi.initializeApiDLData);
}();

void _ensureInitialized() {
  if (_init != 0) {
    throw StateError('Failed to initialize native bindings');
  }
}

/// Pty represents a process running in a pseudo-terminal.
///
/// To create a Pty, use [Pty.start].
class Pty {
  final String executable;

  final List<String> arguments;

  /// Spawns a process in a pseudo-terminal. The arguments have the same meaning
  /// as in [Process.start].
  /// [ackRead] indicates if the pty should wait for a call to [Pty.ackRead] before sending the next data.
  Pty.start(
    this.executable, {
    this.arguments = const [],
    String? workingDirectory,
    Map<String, String>? environment,
    int rows = 25,
    int columns = 80,
    bool ackRead = false,
  }) {
    _ensureInitialized();

    final effectiveEnv = <String, String>{};

    // Inherit the full parent environment, like a real terminal. This matters a
    // lot on Windows: a minimal environment is missing SystemRoot / APPDATA /
    // USERPROFILE / TEMP, and without those many CLIs — anything on the Node or
    // Bun runtime, e.g. `claude` — fail to start silently and the terminal just
    // stays blank. (Previously only a small allow-list was copied, which broke
    // exactly these tools.) Callers can still add to or override any variable
    // through the [environment] parameter below.
    effectiveEnv.addAll(Platform.environment);

    // Terminal defaults, only when the parent didn't already provide them.
    if (!Platform.isWindows) {
      effectiveEnv.putIfAbsent('TERM', () => 'xterm-256color');
    }
    // Without this, tools like "vi" produce sequences that are not UTF-8 friendly.
    effectiveEnv.putIfAbsent('LANG', () => 'en_US.UTF-8');

    if (environment != null) {
      effectiveEnv.addAll(environment);
    }

    // ConPTY does not use terminfo. An inherited TERM=dumb stops some TUIs,
    // and even a valid TERM can disable PSReadLine.
    if (Platform.isWindows) {
      effectiveEnv.removeWhere((key, _) => key.toUpperCase() == 'TERM');
    }

    _handle = using((arena) {
      final program = executable.toNativeUtf8(allocator: arena);
      final argv = arena<Pointer<Utf8>>(arguments.length + 2);
      argv[0] = program;
      for (var i = 0; i < arguments.length; i++) {
        argv[i + 1] = arguments[i].toNativeUtf8(allocator: arena);
      }
      argv[arguments.length + 1] = nullptr;

      final envp = arena<Pointer<Utf8>>(effectiveEnv.length + 1);
      var index = 0;
      for (final entry in effectiveEnv.entries) {
        envp[index++] =
            '${entry.key}=${entry.value}'.toNativeUtf8(allocator: arena);
      }
      envp[index] = nullptr;

      final options = arena<PtyOptions>();
      options.ref
        ..rows = rows
        ..cols = columns
        ..executable = program.cast()
        ..arguments = argv.cast()
        ..environment = envp.cast()
        ..stdout_port = _stdoutPort.sendPort.nativePort
        ..exit_port = _exitPort.sendPort.nativePort
        ..ackRead = ackRead
        ..working_directory = workingDirectory == null
            ? nullptr
            : workingDirectory.toNativeUtf8(allocator: arena).cast();
      return _bindings.pty_create(options);
    });
    if (_handle == nullptr) {
      _stdoutPort.close();
      _exitPort.close();
      throw StateError('Failed to create PTY: ${_getPtyError()}');
    }

    _pid = _bindings.pty_getpid(_handle);
    _exitPort.first.then(_onExitCode);
  }

  final _stdoutPort = ReceivePort();

  final _exitPort = ReceivePort();

  final _exitCodeCompleter = Completer<int>();

  late final Pointer<PtyHandle> _handle;
  late final int _pid;

  bool get _windowsReleased =>
      Platform.isWindows && _exitCodeCompleter.isCompleted;

  /// The output stream from the pseudo-terminal. Note that pseudo-terminals
  /// do not distinguish between stdout and stderr.
  Stream<Uint8List> get output => _stdoutPort.cast();

  /// A `Future` which completes with the exit code of the process
  /// when the process completes.
  ///
  /// The handling of exit codes is platform specific.
  ///
  /// On Linux and OS X a normal exit code will be a positive value in
  /// the range `[0..255]`. If the process was terminated due to a signal
  /// the exit code will be a negative value in the range `[-255..-1]`,
  /// where the absolute value of the exit code is the signal
  /// number. For example, if a process crashes due to a segmentation
  /// violation the exit code will be -11, as the signal SIGSEGV has the
  /// number 11.
  ///
  /// On Windows a process can report any 32-bit value as an exit
  /// code. When returning the exit code this exit code is turned into
  /// a signed value. Some special values are used to report
  /// termination due to some system event. E.g. if a process crashes
  /// due to an access violation the 32-bit exit code is `0xc0000005`,
  /// which will be returned as the negative number `-1073741819`. To
  /// get the original 32-bit value use `(0x100000000 + exitCode) &
  /// 0xffffffff`.
  ///
  /// There is no guarantee that [output] have finished reporting the buffered
  /// output of the process when the returned future completes.
  /// To be sure that all output is captured, wait for the done event on the
  /// streams.
  Future<int> get exitCode => _exitCodeCompleter.future;

  /// The process id of the process running in the pseudo-terminal.
  int get pid => _pid;

  /// Write data to the pseudo-terminal.
  void write(Uint8List data) {
    if (_windowsReleased) return;
    final buf = malloc<Int8>(data.length);
    buf.asTypedList(data.length).setAll(0, data);
    _bindings.pty_write(_handle, buf.cast(), data.length);
    malloc.free(buf);
  }

  /// Resize the pseudo-terminal.
  void resize(int rows, int cols) {
    if (_windowsReleased) return;
    _bindings.pty_resize(_handle, rows, cols);
  }

  /// Kill the process running in the pseudo-terminal.
  ///
  /// On POSIX this stays on `Process.killPid`: the signal reaches the whole
  /// session because `forkpty` makes the shell a session leader, and that path
  /// has always worked — no reason to risk changing it.
  ///
  /// **Windows has no signals.** There, `Process.killPid` becomes
  /// `TerminateProcess`, which kills only the shell and leaves its children
  /// (and the ConPTY's conhost) orphaned in Task Manager — issue #163,
  /// reported with PowerShell 7. So Windows goes through the native
  /// `pty_kill`, which terminates the Job Object holding the whole tree.
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    if (Platform.isWindows) {
      return _windowsReleased || _bindings.pty_kill(_handle) == 0;
    }
    return Process.killPid(pid, signal);
  }

  /// indicates that a data chunk has been processed.
  /// This is needed when ackRead is set to true as the pty will wait for this signal to happen
  /// before any additional data is sent.
  void ackRead() {
    if (_windowsReleased) return;
    _bindings.pty_ack_read(_handle);
  }

  void _onExitCode(dynamic exitCode) {
    _stdoutPort.close();
    _exitPort.close();
    if (Platform.isWindows) _releaseWindowsPty(_handle);
    _exitCodeCompleter.complete(exitCode);
  }
}

String? _getPtyError() {
  final error = _bindings.pty_error();

  if (error == nullptr) {
    return null;
  }

  return error.cast<Utf8>().toDartString();
}
