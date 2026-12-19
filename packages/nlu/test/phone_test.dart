import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  const p = IntentParser();

  test('spoken in words', () {
    final a = p.parse(
      "sakson sakkizli to'qqiz yuz ellik yetti oltmish olti yetmish bir raqamga telefon qil",
    );
    expect(a.type, IntentType.call);
    expect(a.phoneNumber, '889576671');
  });
  test('digits as the recognizer writes them', () {
    expect(p.parse('88 957 66 71 ga telefon qil').phoneNumber, '889576671');
    expect(p.parse('889576671 raqamiga qongiroq qil').phoneNumber, '889576671');
    expect(
      p.parse('plyus 998 88 957 66 71 ga qongiroq qil').phoneNumber,
      '998889576671',
    );
  });
  test('names still work', () {
    final a = p.parse('Sardorga telefon qil');
    expect(a.phoneNumber, isNull);
    expect(a.contactQuery, isNotNull);
  });
  test('a short number is not a phone', () {
    expect(p.parse('5 ta kishiga telefon qil').phoneNumber, isNull);
  });
}
