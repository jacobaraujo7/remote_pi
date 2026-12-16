import 'dart:ffi';
import 'dart:io';

import 'package:cockpit/app/cockpit/domain/entities/process_snapshot.dart';
import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as path;

// PROCESSENTRY32W from tlhelp32.h. The kernel supplies the executable name,
// PID and parent PID without starting PowerShell or querying WMI.
final class _ProcessEntry32W extends Struct {
  @Uint32()
  external int dwSize;

  @Uint32()
  external int cntUsage;

  @Uint32()
  external int th32ProcessID;

  @IntPtr()
  external int th32DefaultHeapID;

  @Uint32()
  external int th32ModuleID;

  @Uint32()
  external int cntThreads;

  @Uint32()
  external int th32ParentProcessID;

  @Int32()
  external int pcPriClassBase;

  @Uint32()
  external int dwFlags;

  @Array(260)
  external Array<Uint16> szExeFile;
}

typedef _CreateSnapshotNative = IntPtr Function(Uint32, Uint32);
typedef _CreateSnapshotDart = int Function(int, int);
typedef _ProcessFirstNative = Int32 Function(IntPtr, Pointer<_ProcessEntry32W>);
typedef _ProcessFirstDart = int Function(int, Pointer<_ProcessEntry32W>);
typedef _CloseHandleNative = Int32 Function(IntPtr);
typedef _CloseHandleDart = int Function(int);

/// Snapshot of the Windows process tree. Only process names are available here;
/// command lines for possible harness descendants are fetched separately.
List<ProcessSnapshot> windowsNativeProcessSnapshot() {
  if (!Platform.isWindows) return const [];
  final kernel32 = DynamicLibrary.open('kernel32.dll');
  final create = kernel32
      .lookupFunction<_CreateSnapshotNative, _CreateSnapshotDart>(
        'CreateToolhelp32Snapshot',
      );
  final first = kernel32.lookupFunction<_ProcessFirstNative, _ProcessFirstDart>(
    'Process32FirstW',
  );
  final next = kernel32.lookupFunction<_ProcessFirstNative, _ProcessFirstDart>(
    'Process32NextW',
  );
  final close = kernel32.lookupFunction<_CloseHandleNative, _CloseHandleDart>(
    'CloseHandle',
  );

  const th32csSnapProcess = 0x00000002;
  final handle = create(th32csSnapProcess, 0);
  if (handle == -1 || handle == 0) return const [];
  final entry = calloc<_ProcessEntry32W>();
  try {
    entry.ref.dwSize = sizeOf<_ProcessEntry32W>();
    final snapshots = <ProcessSnapshot>[];
    var found = first(handle, entry);
    while (found != 0) {
      final name = _processName(entry.ref.szExeFile);
      snapshots.add(
        ProcessSnapshot(
          pid: entry.ref.th32ProcessID,
          ppid: entry.ref.th32ParentProcessID,
          executable: name,
          argv: name.isEmpty ? const [] : [name],
        ),
      );
      found = next(handle, entry);
    }
    return snapshots;
  } finally {
    calloc.free(entry);
    close(handle);
  }
}

String _processName(Array<Uint16> buffer) {
  final units = <int>[];
  for (var i = 0; i < 260; i++) {
    final unit = buffer[i];
    if (unit == 0) break;
    units.add(unit);
  }
  return String.fromCharCodes(units);
}

final class _UnicodeString extends Struct {
  @Uint16()
  external int length;

  @Uint16()
  external int capacity;

  external Pointer<Uint16> text;
}

typedef _OpenProcessNative = IntPtr Function(Uint32, Int32, Uint32);
typedef _OpenProcessDart = int Function(int, int, int);
typedef _GetProcessTimesNative =
    Int32 Function(
      IntPtr,
      Pointer<Uint64>,
      Pointer<Uint64>,
      Pointer<Uint64>,
      Pointer<Uint64>,
    );
typedef _GetProcessTimesDart =
    int Function(
      int,
      Pointer<Uint64>,
      Pointer<Uint64>,
      Pointer<Uint64>,
      Pointer<Uint64>,
    );

const _processQueryLimitedInformation = 0x1000;

int? _readCreationTime(
  int handle,
  _GetProcessTimesDart getTimes,
  Pointer<Uint64> times,
) {
  final ok = getTimes(handle, times, times + 1, times + 2, times + 3);
  return ok == 0 ? null : times.value;
}

/// Process IDs may be reused between polls, even for the same image and parent.
Map<int, int> windowsNativeProcessCreationTimes(List<int> pids) {
  if (!Platform.isWindows || pids.isEmpty) return const {};
  final kernel32 = DynamicLibrary.open('kernel32.dll');
  final open = kernel32.lookupFunction<_OpenProcessNative, _OpenProcessDart>(
    'OpenProcess',
  );
  final close = kernel32.lookupFunction<_CloseHandleNative, _CloseHandleDart>(
    'CloseHandle',
  );
  final getTimes = kernel32
      .lookupFunction<_GetProcessTimesNative, _GetProcessTimesDart>(
        'GetProcessTimes',
      );
  final times = calloc<Uint64>(4);
  try {
    final created = <int, int>{};
    for (final pid in pids) {
      final handle = open(_processQueryLimitedInformation, 0, pid);
      if (handle == 0) continue;
      try {
        final value = _readCreationTime(handle, getTimes, times);
        if (value != null) created[pid] = value;
      } finally {
        close(handle);
      }
    }
    return created;
  } finally {
    calloc.free(times);
  }
}

typedef _QueryImageNative =
    Int32 Function(IntPtr, Uint32, Pointer<Uint16>, Pointer<Uint32>);
typedef _QueryImageDart =
    int Function(int, int, Pointer<Uint16>, Pointer<Uint32>);
typedef _QueryProcessNative =
    Int32 Function(IntPtr, Uint32, Pointer<Void>, Uint32, Pointer<Uint32>);
typedef _QueryProcessDart =
    int Function(int, int, Pointer<Void>, int, Pointer<Uint32>);

/// Reads details for the selected descendants, using query-only handles.
/// An unavailable or incomplete result is retried by the CIM provider.
List<ProcessSnapshot> windowsNativeProcessDetails(
  List<ProcessSnapshot> candidates,
) {
  if (!Platform.isWindows || candidates.isEmpty) return const [];
  final kernel32 = DynamicLibrary.open('kernel32.dll');
  final ntdll = DynamicLibrary.open('ntdll.dll');
  final open = kernel32.lookupFunction<_OpenProcessNative, _OpenProcessDart>(
    'OpenProcess',
  );
  final close = kernel32.lookupFunction<_CloseHandleNative, _CloseHandleDart>(
    'CloseHandle',
  );
  final image = kernel32.lookupFunction<_QueryImageNative, _QueryImageDart>(
    'QueryFullProcessImageNameW',
  );
  final query = ntdll.lookupFunction<_QueryProcessNative, _QueryProcessDart>(
    'NtQueryInformationProcess',
  );

  final getTimes = kernel32
      .lookupFunction<_GetProcessTimesNative, _GetProcessTimesDart>(
        'GetProcessTimes',
      );
  final times = calloc<Uint64>(4);
  const imageCapacity = 32768;
  final imageBuffer = calloc<Uint16>(imageCapacity);
  final imageSize = calloc<Uint32>();
  final commandSize = calloc<Uint32>();
  final details = <ProcessSnapshot>[];
  try {
    for (final candidate in candidates) {
      final handle = open(_processQueryLimitedInformation, 0, candidate.pid);
      if (handle == 0) continue;
      try {
        final created = _readCreationTime(handle, getTimes, times);
        if (candidate.creationTimeTicks != null &&
            created != candidate.creationTimeTicks) {
          continue;
        }
        imageSize.value = imageCapacity;
        if (image(handle, 0, imageBuffer, imageSize) == 0 ||
            imageSize.value == 0 ||
            imageSize.value >= imageCapacity) {
          continue;
        }
        final executable = imageBuffer.cast<Utf16>().toDartString(
          length: imageSize.value,
        );
        // The PID can disappear or be reused after the Toolhelp snapshot.
        if (path.windows.basename(executable).toLowerCase() !=
            candidate.executable.toLowerCase()) {
          continue;
        }
        final commandLine = _readCommandLine(handle, query, commandSize);
        if (commandLine == null) continue;
        details.add(
          ProcessSnapshot(
            pid: candidate.pid,
            ppid: candidate.ppid,
            executable: executable,
            creationTimeTicks: created,
            argv: commandLine.split(RegExp(r'\s+')),
          ),
        );
      } finally {
        close(handle);
      }
    }
    return details;
  } finally {
    calloc.free(times);
    calloc.free(commandSize);
    calloc.free(imageSize);
    calloc.free(imageBuffer);
  }
}

String? _readCommandLine(
  int handle,
  _QueryProcessDart query,
  Pointer<Uint32> size,
) {
  // This NT information class can be unavailable or denied. The caller
  // retains CIM as the compatibility fallback for that process.
  const processCommandLineInformation = 60;
  const maxBufferBytes = 128 * 1024;
  size.value = 0;
  query(handle, processCommandLineInformation, nullptr, 0, size);
  final bytes = size.value;
  final header = sizeOf<_UnicodeString>();
  if (bytes < header || bytes > maxBufferBytes) return null;

  final buffer = calloc<Uint8>(bytes);
  try {
    if (query(
          handle,
          processCommandLineInformation,
          buffer.cast(),
          bytes,
          size,
        ) !=
        0) {
      return null;
    }
    final info = buffer.cast<_UnicodeString>().ref;
    final start = info.text.address;
    if (info.length == 0 ||
        info.length.isOdd ||
        info.length > info.capacity ||
        start < buffer.address + header ||
        start + info.length > buffer.address + bytes) {
      return null;
    }
    return info.text.cast<Utf16>().toDartString(length: info.length ~/ 2);
  } finally {
    calloc.free(buffer);
  }
}
