import 'dart:convert';
import 'dart:io';

import 'package:cockpit/app/cockpit/data/terminal/sidecar/sidecar_terminal_connector.dart';
import 'package:cockpit_core/cockpit_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final firstBinary = Platform.environment['COCKPIT_TEST_SIDECAR_A'];
  final secondBinary = Platform.environment['COCKPIT_TEST_SIDECAR_B'];

  test(
    'sidecars are independent in the same runtime root',
    () async {
      final parent = Directory.systemTemp.absolute;
      final root = await parent.createTemp('cockpit-sidecar-isolation-');
      expect(root.parent.path, parent.path);
      addTearDown(() async {
        if (await root.exists()) await root.delete(recursive: true);
      });
      final first = SidecarTerminalConnector.forTesting(
        isolatedRoot: root.path,
        serverBinary: firstBinary!,
      );
      final second = SidecarTerminalConnector.forTesting(
        isolatedRoot: root.path,
        serverBinary: secondBinary!,
      );
      addTearDown(first.dispose);
      addTearDown(second.dispose);

      final original = await first.ensure();
      expect(original, isNotNull, reason: first.unavailableReason);
      final windows = Platform.isWindows;
      final systemRoot = Platform.environment['SystemRoot'];
      final spec = PtySpawnSpec(
        executable: windows ? '$systemRoot\\System32\\cmd.exe' : '/bin/sh',
        arguments: windows ? const ['/d', '/q'] : const [],
        workingDirectory: parent.path,
        environment: windows ? const {'OS': 'Windows_NT'} : const {},
      );
      final firstPty = await original!.open(spec);
      final other = await second.ensure();
      expect(other, isNotNull, reason: second.unavailableReason);
      expect(await other!.sessions(), isEmpty);
      final otherPty = await other.open(spec);
      expect(otherPty.pid, isNot(firstPty.pid));
      expect((await original.sessions()).single.pid, firstPty.pid);

      await original.dispose();
      final recovered = await first.reconnect(original);
      expect(recovered, isNotNull);
      final restored = (await recovered!.sessions()).single;
      expect(restored.id, firstPty.id);
      expect(restored.pid, firstPty.pid);
      expect(restored.isAlive, isTrue);
      final neighbor = (await other.sessions()).single;
      expect(neighbor.pid, otherPty.pid);
      expect(neighbor.isAlive, isTrue);

      await second.dispose();
      final afterNeighborClosed = (await recovered.sessions()).single;
      expect(afterNeighborClosed.pid, firstPty.pid);
      expect(afterNeighborClosed.isAlive, isTrue);

      final output = StringBuffer();
      final echo = recovered
          .attach(firstPty.id, fromOffset: afterNeighborClosed.scrollbackLength)
          .where((event) {
            if (event case PtyOutputEvent(:final chunk)) {
              output.write(utf8.decode(chunk.bytes, allowMalformed: true));
            }
            return output.toString().contains('SIDE_CAR_RESPONSE');
          })
          .first;
      final command = windows
          ? 'echo SIDE%OS:Windows_NT=%_CAR_RESPONSE\r'
          : "echo SIDE''_CAR_RESPONSE\n";
      await recovered.write(firstPty.id, utf8.encoder.convert(command));
      await echo.timeout(const Duration(seconds: 5));
      await recovered.kill(firstPty.id);
    },
    skip: firstBinary == null || secondBinary == null
        ? 'Requires two bundled cockpit-server paths'
        : false,
    timeout: const Timeout(Duration(seconds: 50)),
  );
}
