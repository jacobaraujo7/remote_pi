import 'dart:io';

import 'package:cockpit/app/core/data/diagnostics/diagnostics_log.dart';
import 'package:cockpit/app/core/data/diagnostics/performance_diagnostics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stores only fixed metric names and numeric values', () {
    final diagnostics = PerformanceDiagnostics(
      enabled: true,
      maxEntries: 4,
      minSampleInterval: Duration.zero,
      sink: (_, _) {},
    );
    diagnostics.record(PerfMetric.pty, {
      PerfField.pending: 42,
      PerfField.sources: 3,
    });
    final row = diagnostics.entries.single;
    expect(row['metric'], 'pty');
    expect(row['pending'], 42);
    expect(row['sources'], 3);
    expect(
      row.keys,
      everyElement(isIn(['at', 'metric', 'pending', 'sources'])),
    );
  });

  test('ring buffer discards oldest samples at its fixed limit', () {
    final diagnostics = PerformanceDiagnostics(
      enabled: true,
      maxEntries: 2,
      minSampleInterval: Duration.zero,
      sink: (_, _) {},
    );
    for (var i = 1; i <= 3; i++) {
      diagnostics.record(PerfMetric.memory, {
        PerfField.rssBytes: i,
      }, force: true);
    }
    expect(diagnostics.entries.map((e) => e['rssBytes']), [2, 3]);
  });

  test('flush hands every sample to the sink and clears', () {
    final seen = <String>[];
    final diagnostics = PerformanceDiagnostics(
      enabled: true,
      minSampleInterval: Duration.zero,
      sink: (metric, fields) => seen.add('$metric:${fields.keys.join(',')}'),
    );
    diagnostics.record(PerfMetric.spawn, {PerfField.durationUs: 10});
    diagnostics.record(PerfMetric.boot, {PerfField.durationUs: 900});
    diagnostics.flush();
    expect(seen, ['spawn:durationUs', 'boot:durationUs']);
    expect(diagnostics.entries, isEmpty);
  });

  test(
    'file sink preserves capture time without appending to the crash log',
    () async {
      final dir = await Directory.systemTemp.createTemp('cockpit_perf_test');
      addTearDown(() => dir.delete(recursive: true));
      final log = DiagnosticsLog.instance;
      await log.init(appVersion: 'test', baseDir: dir.path);
      final diagnostics = PerformanceDiagnostics(enabled: true);
      diagnostics.record(PerfMetric.pty, {PerfField.pending: 42});
      final captured = diagnostics.entries.single['at'];

      await Future<void>.sync(diagnostics.flush);
      final file = (await dir.list().toList()).whereType<File>().singleWhere(
        (entry) => entry.path.endsWith('-perf-$pid.log'),
      );
      final line = (await file.readAsLines()).single;
      final stamp = DateTime.parse(line.split(' ').first);
      expect(stamp.toUtc().toIso8601String(), captured);
      expect(line, contains('[perf] {"metric":"pty","pending":42}'));
      expect(await log.currentFile!.readAsString(), isNot(contains('[perf]')));
    },
  );

  test('disabled instance records nothing', () {
    final diagnostics = PerformanceDiagnostics(enabled: false, sink: (_, _) {});
    diagnostics.record(PerfMetric.pty, {PerfField.pending: 1}, force: true);
    diagnostics.markBootReady();
    expect(diagnostics.entries, isEmpty);
  });

  testWidgets('disabling capture drains samples and cancels both timers', (
    _,
  ) async {
    final seen = <String>[];
    final diagnostics = PerformanceDiagnostics(
      enabled: false,
      sink: (metric, _) => seen.add(metric),
    );
    diagnostics.enable(true);
    diagnostics.record(PerfMetric.pty, {PerfField.pending: 42});
    diagnostics.enable(false);

    expect(seen, ['pty']);
    expect(diagnostics.entries, isEmpty);
    // WidgetTester fails the test if a watchdog or flush timer is left alive.
  });

  testWidgets('coalesces resize measurements within one frame', (tester) async {
    final diagnostics = PerformanceDiagnostics(
      enabled: true,
      minSampleInterval: Duration.zero,
      sink: (_, _) {},
    );
    diagnostics.timeToNextFrame(
      PerfMetric.terminalResizeFrame,
      tabs: 10,
      coalesce: true,
    );
    diagnostics.timeToNextFrame(
      PerfMetric.terminalResizeFrame,
      tabs: 10,
      coalesce: true,
    );
    await tester.pumpWidget(const SizedBox());
    expect(diagnostics.entries.length, 1);
    expect(diagnostics.entries.single['tabs'], 10);

    diagnostics.timeToNextFrame(
      PerfMetric.terminalResizeFrame,
      tabs: 10,
      coalesce: true,
    );
    await tester.pumpWidget(const SizedBox());
    expect(diagnostics.entries.length, 2);
  });
}
