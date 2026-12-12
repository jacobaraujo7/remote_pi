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
