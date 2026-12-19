import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  const p = IntentParser();

  group('alarm', () {
    test('digits and words', () {
      final a = p.parse("6 ga budilnik qo'y");
      expect(a.type, IntentType.setAlarm);
      expect((a.hour, a.minute), (6, 0));
      final b = p.parse("budilnik qo'y olti yarimga");
      expect((b.hour, b.minute), (6, 30));
      final c = p.parse("soat yetti o'ttizga budilnik qo'ying");
      expect((c.hour, c.minute), (7, 30));
      final d = p.parse("budilnik qo'y 6:45");
      expect((d.hour, d.minute), (6, 45));
      final e = p.parse("yigirma ikkiga budilnik qo'y");
      expect(e.hour, 22);
    });
    test('relative', () {
      final a = p.parse('10 minutdan keyin budilnik qoy');
      expect(a.afterMinutes, 10);
      final b = p.parse('ikki soatdan keyin budilnik qoy');
      expect(b.afterMinutes, 120);
    });
    test('half of the day', () {
      expect(
        p.parse("ertalab 6 ga budilnik qo'y").dayPeriod,
        DayPeriod.morning,
      );
      expect(
        p.parse("kechqurun 9 ga budilnik qo'y").dayPeriod,
        DayPeriod.evening,
      );
    });
    test('no time asks later', () {
      final a = p.parse("budilnik qo'y");
      expect(a.type, IntentType.setAlarm);
      expect(a.hour, isNull);
    });
    test('the next fitting time', () {
      DateTime at(int h, int m) => DateTime(2026, 12, 17, h, m);
      expect(nextAlarm(at(16, 43), 6, 0), DateTime(2026, 12, 17, 18, 0));
      expect(nextAlarm(at(20, 0), 6, 0), DateTime(2026, 12, 18, 6, 0));
      expect(nextAlarm(at(3, 0), 6, 0), DateTime(2026, 12, 17, 6, 0));
      expect(
        nextAlarm(at(16, 43), 6, 0, period: DayPeriod.morning),
        DateTime(2026, 12, 18, 6, 0),
      );
      expect(
        nextAlarm(at(10, 0), 9, 0, period: DayPeriod.evening),
        DateTime(2026, 12, 17, 21, 0),
      );
      expect(nextAlarm(at(16, 43), 18, 30), DateTime(2026, 12, 17, 18, 30));
      expect(nextAlarm(at(23, 50), 12, 0), DateTime(2026, 12, 18, 0, 0));
    });
  });

  test('close all apps', () {
    expect(p.parse('barcha ilovalarni yop').type, IntentType.closeApps);
    expect(p.parse('hamma ilovalarni yopib ber').type, IntentType.closeApps);
    expect(p.parse('telegramni och').type, IntentType.openApp);
  });

  test('youtube', () {
    final a = p.parse("youtubedan Sherali Jo'rayevni qo'yib ber");
    expect(a.type, IntentType.playVideo);
    expect(a.searchQuery, "sherali jo'rayev");
    final b = p.parse("yutubdan Ulug'bek Rahmatullayev qo'shiqlarini qidir");
    expect(b.type, IntentType.playVideo);
    expect(b.searchQuery, contains('ulug'));
  });

  test('telegram message', () {
    final a = p.parse('Telegramda Inomjonga salom deb yozib yubor');
    expect(a.type, IntentType.sendMessage);
    expect(a.messageApp, 'telegram');
    expect(a.contactQuery, 'inomjonga');
    expect(a.messageText, 'salom');
    final b = p.parse('Inomjonga salom deb sms yoz');
    expect(b.messageApp, isNull);
  });
}
