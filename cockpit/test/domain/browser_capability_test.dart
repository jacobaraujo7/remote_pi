import 'package:cockpit/app/cockpit/domain/entities/browser_capability.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final available in [false, true]) {
    for (final disabled in [false, true]) {
      test('Linux WPE available=$available disabled=$disabled', () {
        expect(
          BrowserCapability.forPlatform(
            linux: true,
            available: available,
            disabled: disabled,
          ).isInline,
          available && !disabled,
        );
      });

      test(
        'other platforms ignore WPE available=$available disabled=$disabled',
        () {
          expect(
            BrowserCapability.forPlatform(
              linux: false,
              available: available,
              disabled: disabled,
            ),
            BrowserCapability.inline,
          );
        },
      );
    }
  }
}
