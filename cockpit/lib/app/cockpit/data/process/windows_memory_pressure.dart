import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';

/// Machine-wide counters, including work started by other Cockpit windows.
bool windowsMemoryUnderPressure() {
  if (!Platform.isWindows) return false;
  final info = calloc<_PerformanceInformation>();
  try {
    final size = sizeOf<_PerformanceInformation>();
    info.ref.size = size;
    if (_getPerformanceInfo(info, size) == 0) return false;
    final data = info.ref;
    return memoryUnderPressure(
      physicalBytes: data.physicalTotal * data.pageSize,
      availableBytes: data.physicalAvailable * data.pageSize,
      committed: data.commitTotal,
      commitLimit: data.commitLimit,
    );
  } on ArgumentError {
    return false;
  } finally {
    calloc.free(info);
  }
}

bool memoryUnderPressure({
  required int physicalBytes,
  required int availableBytes,
  required int committed,
  required int commitLimit,
}) {
  const twoGiB = 2 * 1024 * 1024 * 1024;
  return (physicalBytes > 0 &&
          availableBytes < math.min(twoGiB, physicalBytes ~/ 10)) ||
      (commitLimit > 0 && committed * 10 >= commitLimit * 9);
}

typedef _GetPerformanceInfoNative =
    Int32 Function(Pointer<_PerformanceInformation>, Uint32);
typedef _GetPerformanceInfoDart =
    int Function(Pointer<_PerformanceInformation>, int);

final _getPerformanceInfo = DynamicLibrary.open('psapi.dll')
    .lookupFunction<_GetPerformanceInfoNative, _GetPerformanceInfoDart>(
      'GetPerformanceInfo',
    );

// PERFORMANCE_INFORMATION in psapi.h. Memory counters are page counts.
final class _PerformanceInformation extends Struct {
  @Uint32()
  external int size;
  @UintPtr()
  external int commitTotal;
  @UintPtr()
  external int commitLimit;
  @UintPtr()
  external int commitPeak;
  @UintPtr()
  external int physicalTotal;
  @UintPtr()
  external int physicalAvailable;
  @UintPtr()
  external int systemCache;
  @UintPtr()
  external int kernelTotal;
  @UintPtr()
  external int kernelPaged;
  @UintPtr()
  external int kernelNonpaged;
  @UintPtr()
  external int pageSize;
  @Uint32()
  external int handleCount;
  @Uint32()
  external int processCount;
  @Uint32()
  external int threadCount;
}
