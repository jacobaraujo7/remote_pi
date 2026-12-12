import 'package:cockpit/app/core/terminal/ghostty_sgr_weight_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late GhosttySgrWeightNormalizer normalizer;

  setUp(() => normalizer = GhosttySgrWeightNormalizer());

  test('demotes SGR bold while preserving other attributes', () {
    expect(
      normalizer.add('\x1b[1;31mBold red\x1b[0m'),
      '\x1b[22;31mBold red\x1b[0m',
    );
  });

  test('handles an SGR sequence split across PTY chunks', () {
    expect(normalizer.add('before\x1b[1;'), 'before');
    expect(normalizer.add('36mafter'), '\x1b[22;36mafter');
  });

  test('passes through unchanged mixed text and controls without copying', () {
    final chunk = List.filled(30, 'saída 😀\x1b[31mvermelho\x1b[2K').join();
    expect(normalizer.add(chunk), same(chunk));
  });

  test('keeps Unicode spans intact between rewrites and a trailing escape', () {
    expect(
      normalizer.add('a😀\x1b[1;1mé\x1b[2Kβ\x1b'),
      'a😀\x1b[22;22mé\x1b[2Kβ',
    );
    expect(normalizer.add('[31m終'), '\x1b[31m終');
  });

  test('does not change non-SGR control sequences', () {
    expect(normalizer.add('\x1b[2K\x1b[4H'), '\x1b[2K\x1b[4H');
  });
}
