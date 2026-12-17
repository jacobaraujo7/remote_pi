import 'dart:convert';

import '../../../core/domain/entities/terminal_profile.dart';

String? orchestrationCliBaseCommand(String harness, String model) {
  final executable = harness == 'claudeCode' ? 'claude' : harness;
  if (!const {'claude', 'codex', 'pi'}.contains(executable)) return null;
  if (model.isNotEmpty && !RegExp(r'^[a-zA-Z0-9._:/-]+$').hasMatch(model)) {
    return null;
  }
  return model.isEmpty ? executable : '$executable --model $model';
}

/// [command] is the validated ORC executable and optional model switch.
/// Encode the message as data, keeping shell input on one physical line.
String orchestrationCliCommand(
  String command,
  String role,
  TerminalProfile profile,
) {
  if (role.trim().isEmpty) return command;
  // Pi treats initial arguments beginning with '-' or '@' as switches or files.
  final message =
      'Use the following role in this terminal and wait for a task:\n\n$role';
  final shell = profile.executable.toLowerCase().split(RegExp(r'[/\\]')).last;
  if (shell == 'cmd' || shell == 'cmd.exe') {
    final script = _powershellCommand(command, message);
    final utf16 = [
      for (final unit in script.codeUnits) ...[unit & 255, unit >> 8],
    ];
    return 'powershell.exe -NoProfile -EncodedCommand ${base64Encode(utf16)}';
  }
  if (const {
    'powershell',
    'powershell.exe',
    'pwsh',
    'pwsh.exe',
  }.contains(shell)) {
    return _powershellCommand(command, message);
  }

  // %b's octal escapes work in POSIX printf and fish. Command substitution
  // normally trims final newlines, so append and remove a literal sentinel.
  final octal = utf8
      .encode(message)
      .map((byte) => '\\0${byte.toRadixString(8).padLeft(3, '0')}')
      .join();
  if (shell == 'fish') {
    return "$command (printf '%b' '$octal' | string collect --no-trim-newlines)";
  }
  return '(msg="\$(printf \'%b.\' \'$octal\')"; $command "\${msg%.}")';
}

String _powershellCommand(String command, String message) {
  final parts = command.split(' ');
  final executable = parts.first;
  final flags = parts.skip(1).map((part) => "'$part'").join(',');
  final arguments = flags.isEmpty ? r'$msg' : '$flags,\$msg';
  final encoded = base64Encode(utf8.encode(message));
  return '& { \$msg = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(\'$encoded\')); '
      '\$cli = Get-Command $executable -ErrorAction Stop; \$cliArgs = @($arguments); '
      // Windows PowerShell's native invocation strips embedded double quotes.
      // Pass a correctly quoted Windows argument to the foreground executable.
      r"if ($cli.CommandType -eq 'Application' -and $env:OS -eq 'Windows_NT' "
      r"-and ($PSVersionTable.PSVersion -lt [version]'7.3' -or $PSNativeCommandArgumentPassing -eq 'Legacy')) { "
      r"if ($cli.Source -notmatch '\.(exe|com)$') { throw 'Use a PowerShell script or native executable to launch a CLI with a role' }; "
      r'''$tail = '"' + ($msg -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'; '''
      r"Start-Process -NoNewWindow -Wait -FilePath $cli.Source -ArgumentList (@($cliArgs | Select-Object -SkipLast 1) + @($tail)) "
      r"} else { & $cli @cliArgs } }";
}
