import 'dart:io';

import 'package:cockpit/app/core/data/setup/remote_pi_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as paths;

void main() {
  test(
    'normal mode has no isolated namespace and does not consume an auth home override',
    () {
      expect(
        cockpitIsolatedRoot(
          environment: {'HOME': '/real', 'CODEX_HOME': '/auth'},
        ),
        isNull,
      );
    },
  );
  test('isolated roots normalize with the destination platform path rules', () {
    expect(
      cockpitIsolatedRoot(
        environment: {'COCKPIT_ISOLATED_ROOT': r'C:\scratch\one\..\simulation'},
        context: paths.windows,
      ),
      r'C:\scratch\simulation',
    );
    expect(
      cockpitIsolatedRoot(
        environment: {'COCKPIT_ISOLATED_ROOT': ' /tmp/one/../simulation '},
        context: paths.posix,
      ),
      '/tmp/simulation',
    );
  });
  test('private hook installation requires the redirected agent homes', () {
    const environment = {
      'COCKPIT_ISOLATED_ROOT': r'C:\pilot',
      'HOME': r'c:\PILOT',
      'USERPROFILE': r'C:\pilot',
      'CODEX_HOME': r'C:\pilot\.codex',
      'CLAUDE_CONFIG_DIR': r'C:\pilot\.claude',
    };
    expect(
      cockpitPrivateAgentHome(environment: environment, context: paths.windows),
      r'C:\pilot',
    );
    for (final variable in [
      'HOME',
      'USERPROFILE',
      'CODEX_HOME',
      'CLAUDE_CONFIG_DIR',
    ]) {
      expect(
        cockpitPrivateAgentHome(
          environment: {...environment, variable: r'C:\real-profile'},
          context: paths.windows,
        ),
        isNull,
        reason: variable,
      );
    }
  });

  test('native Windows terminals use an existing private Codex home', () async {
    final root = await Directory.systemTemp.createTemp('private-codex-home-');
    addTearDown(() => root.delete(recursive: true));
    final env = {'COCKPIT_ISOLATED_ROOT': root.path, 'USERPROFILE': root.path};
    expect(cockpitPrivateCodexEnvironment(environment: env), isEmpty);

    final codex = await Directory(paths.join(root.path, '.codex')).create();
    expect(cockpitPrivateCodexEnvironment(environment: env), {
      'CODEX_HOME': codex.path,
    });
    expect(
      cockpitPrivateCodexEnvironment(
        environment: {...env, 'CODEX_HOME': r'C:\external'},
      ),
      isEmpty,
    );
    expect(
      cockpitPrivateCodexEnvironment(environment: {'USERPROFILE': root.path}),
      isEmpty,
    );
  }, skip: !Platform.isWindows);

  test(
    'invalid explicit roots cannot silently use the current live profile',
    () {
      for (final root in ['relative', './scratch', '../scratch']) {
        expect(
          () => cockpitIsolatedRoot(
            environment: {'COCKPIT_ISOLATED_ROOT': root},
            context: paths.posix,
          ),
          throwsArgumentError,
        );
      }
    },
  );
}
