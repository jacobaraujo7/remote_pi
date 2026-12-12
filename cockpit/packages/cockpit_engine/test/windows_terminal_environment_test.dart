import 'dart:convert';
import 'dart:io';

import 'package:cockpit_core/cockpit_core.dart';
import 'package:cockpit_engine/cockpit_engine.dart';
import 'package:test/test.dart';

void main() {
  test(
    'Windows service PTYs remove TERM from the final environment',
    () async {
      final work = await Directory.systemTemp.createTemp('cockpit-term-');
      addTearDown(() => work.delete(recursive: true));
      await File.fromUri(work.uri.resolve('check-term.cmd')).writeAsString(
        '@echo off\r\n'
        'if defined TERM exit /b 15\r\n'
        'if not defined COCKPIT_TEST_RETAIN exit /b 16\r\n'
        'echo cockpit-term-cleared\r\n',
      );
      final shell = Platform.environment['COMSPEC'] ?? 'cmd.exe';
      const args = ['/d', '/c', 'check-term.cmd'];
      const env = {'TeRm': 'dumb', 'COCKPIT_TEST_RETAIN': '1'};
      const wait = Duration(seconds: 10);

      final sidecar = NativeTerminalService();
      final info = await sidecar.open(
        PtySpawnSpec(
          executable: shell,
          arguments: args,
          workingDirectory: work.path,
          environment: env,
          flowControlled: false,
        ),
      );
      addTearDown(() => sidecar.kill(info.id));
      final terminalOutput = <int>[];
      final exit =
          await sidecar
                  .attach(info.id)
                  .firstWhere((event) {
                    if (event is PtyOutputEvent)
                      terminalOutput.addAll(event.chunk.bytes);
                    return event is PtyExitEvent;
                  })
                  .timeout(wait)
              as PtyExitEvent;
      expect(exit.exitCode, 0);
      expect(
        utf8.decode(terminalOutput, allowMalformed: true),
        contains('cockpit-term-cleared'),
      );
    },
    skip:
        !Platform.isWindows ||
        Platform.environment['COCKPIT_PTY_DYLIB'] == null,
  );
}
