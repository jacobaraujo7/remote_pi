import 'dart:convert';
import 'dart:io';

import 'package:cockpit/app/cockpit/domain/services/orchestration_cli_command.dart';
import 'package:cockpit/app/core/domain/entities/terminal_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const role =
      '@função\nKeep "double" and \'single\' quotes, \$variables, \\, &;\n';
  const message =
      'Use the following role in this terminal and wait for a task:\n\n$role';
  final gitBash = File(r'C:\Program Files\Git\bin\bash.exe');
  final posix = Platform.isWindows ? gitBash.path : '/bin/sh';
  for (final cli in ['claude', 'codex', 'pi']) {
    test('ORC launches $cli with an optional model and message', () async {
      final profile = TerminalProfile(
        id: 'sh',
        label: 'Shell',
        executable: posix,
      );
      final plain = orchestrationCliCommand(cli, ' \n ', profile);
      expect(plain, cli);
      final command = orchestrationCliCommand(
        '$cli --model my-model',
        role,
        profile,
      );
      expect(command, isNot(contains('\n')));
      final result = await Process.run(posix, [
        '-c',
        "$cli() { printf '%s\\000' \"\$@\"; }; $command",
      ], stdoutEncoding: utf8);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      expect((result.stdout as String).split('\u0000'), [
        '--model',
        'my-model',
        message,
        '',
      ]);
    }, skip: Platform.isWindows && !gitBash.existsSync());
  }

  test('ORC sends one intact argument to a PowerShell CLI', () async {
    const profile = TerminalProfile(
      id: 'powershell',
      label: 'PowerShell',
      executable: 'powershell.exe',
    );
    final command = orchestrationCliCommand(
      'codex --model my-model',
      role,
      profile,
    );
    expect(command, isNot(contains('\n')));
    const probe =
        r'function codex { ConvertTo-Json -InputObject $args -Compress }; ';
    final script =
        '[Console]::OutputEncoding = [Text.Encoding]::UTF8; $probe$command';
    final encoded = base64Encode([
      for (final unit in script.codeUnits) ...[unit & 255, unit >> 8],
    ]);
    final result = await Process.run(profile.executable, [
      '-NoProfile',
      '-EncodedCommand',
      encoded,
    ], stdoutEncoding: utf8);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    expect(jsonDecode(result.stdout as String), [
      '--model',
      'my-model',
      message,
    ]);
  }, skip: !Platform.isWindows);
}
