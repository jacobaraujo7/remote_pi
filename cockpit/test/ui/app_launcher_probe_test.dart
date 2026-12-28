import 'package:cockpit/app/cockpit/data/filesystem/app_launcher_impl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (os, manager, installed) in [
    ('linux', 'files', {'code', 'zeditor', 'subl', 'xdg-open'}),
    (
      'windows',
      'explorer',
      {
        r'C:\Apps\Microsoft VS Code\Code.exe',
        r'C:\Local\Programs\Zed\Zed.exe',
        r'C:\Apps\Sublime Text\sublime_text.exe',
      },
    ),
    (
      'macos',
      'finder',
      {
        '/Applications/Visual Studio Code.app',
        '/Users/test/Applications/Zed.app',
        '/Applications/Sublime Text.app',
      },
    ),
  ]) {
    test('detect only installed editors on $os', () async {
      final launcher = AppLauncherImpl(
        operatingSystem: os,
        environment: const {
          'ProgramFiles': r'C:\Apps',
          'LOCALAPPDATA': r'C:\Local',
          'HOME': '/Users/test',
        },
        exists: (path) async => installed.contains(path),
        which: (command) async =>
            installed.contains(command) ? '/usr/bin/$command' : null,
      );
      final apps = await launcher.probe();
      expect(apps.map((app) => app.id), ['vscode', 'zed', 'sublime', manager]);
      expect(apps.where((app) => app.isFileManager).single.id, manager);
    });
  }
}
