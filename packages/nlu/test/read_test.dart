import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  const p = IntentParser();
  test('latest sms', () {
    final i = p.parse("Oxirgi sms habarni o'qi");
    expect(i.type, IntentType.readMessages);
    expect(i.appQuery, 'sms');
    expect(i.count, 1);
  });
  test('from telegram', () {
    final i = p.parse("Telegramdan kelgan habarni o'qi");
    expect(i.type, IntentType.readMessages);
    expect(i.appQuery, 'telegramdan');
  });
  test('Cyrillic', () {
    final i = p.parse('Телеграмдан келган хабарни ўқи');
    expect(i.type, IntentType.readMessages);
    expect(i.appQuery, 'telegramdan');
  });
  test('plural reads several', () {
    expect(p.parse("Xabarlarni o'qi").count, 3);
  });
  test('no source', () {
    final i = p.parse("Xabarni o'qi");
    expect(i.type, IntentType.readMessages);
    expect(i.appQuery, isNull);
  });
}
