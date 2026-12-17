import 'package:flutter_test/flutter_test.dart';
import 'package:yordamchi/core/dialer.dart';

void main() {
  test('formatting characters are removed', () {
    expect(cleanNumber('+998 (90) 123-45-67'), '+998901234567');
    expect(cleanNumber('90 123 45 67'), '901234567');
    expect(cleanNumber(' 998901234567 '), '998901234567');
  });

  test('nothing dialable gives an empty string', () {
    expect(cleanNumber('abc'), isEmpty);
    expect(cleanNumber(''), isEmpty);
  });
}
