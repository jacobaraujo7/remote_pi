import 'dart:convert';
import 'dart:io';

import 'package:cockpit_pty/cockpit_pty.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Windows in-process PTYs remove TERM from the final environment',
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

      final local = Pty.start(
        shell,
        arguments: args,
        workingDirectory: work.path,
        environment: env,
      );
      addTearDown(() {
        local.kill();
      });
      final localOutput = local.output.expand((bytes) => bytes).toList();
      expect(await local.exitCode.timeout(wait), 0);
      expect(
        utf8.decode(await localOutput.timeout(wait), allowMalformed: true),
        contains('cockpit-term-cleared'),
      );
    },
    skip:
        !Platform.isWindows ||
        Platform.environment['COCKPIT_PTY_DYLIB'] == null,
  );
}
