import 'package:cockpit/app/core/utils/executable_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only the Linux interactive probe starts a separate session', () {
    expect(interactiveWhichProbe('/bin/bash', 'pi', linux: true),
        ['/usr/bin/setsid', '-w', '/bin/bash', '-ic', 'which pi']);
    expect(interactiveWhichProbe('/bin/zsh', 'pi', linux: false),
        ['/bin/zsh', '-ic', 'which pi']);
  });
}
