import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  const p = IntentParser();
  group('numbers', () {
    test('basic', () {
      expect(uzNumber(15), "o'n besh");
      expect(uzNumber(42), 'qirq ikki');
      expect(uzNumber(2026), 'ikki ming yigirma olti');
      expect(uzNumber(0), 'nol');
    });
    test('ordinals', () {
      expect(uzOrdinal(17), "o'n yettinchi");
      expect(uzOrdinal(1), 'birinchi');
      expect(uzOrdinal(20), 'yigirmanchi');
      expect(uzOrdinal(2026), 'ikki ming yigirma oltinchi');
    });
  });

  group('texts', () {
    final t = DateTime(2026, 12, 17, 15, 42); // a Thursday
    test('time', () {
      expect(timeText(t), 'Soat 15:42');
      expect(timeSpoken(t), "Soat o'n besh, qirq ikki daqiqa.");
      expect(timeSpoken(DateTime(2026, 1, 1, 9, 0)), 'Soat to\'qqiz.');
    });
    test('date', () {
      expect(dateText(t), 'Payshanba, 17-dekabr, 2026-yil');
      expect(
        dateSpoken(t),
        "Bugun payshanba, o'n yettinchi dekabr, ikki ming yigirma oltinchi yil.",
      );
    });
  });

  group('parsing', () {
    for (final s in [
      "Soat nechi bo'ldi",
      'Soat nechi',
      'Hozir soat nechchi',
      'Vaqt qancha',
      'Соат нечи бўлди',
      'soat necha',
    ]) {
      test(s, () => expect(p.parse(s).type, IntentType.tellTime));
    }
    for (final s in [
      'Bugun sana qaysi',
      'Bugun sana qanday',
      'Bugun qaysi kun',
      'Bugun haftaning qaysi kuni',
      'Bugun nechanchi sana',
      'Бугун сана қайси',
    ]) {
      test(s, () => expect(p.parse(s).type, IntentType.tellDate));
    }
    test('opening the clock app is not a question', () {
      expect(p.parse('Soatni och').type, IntentType.openApp);
    });
    test('a plain "bugun" sentence is not a date question', () {
      expect(p.parse('bugun akamga telefon qil').type, IntentType.call);
    });
  });

  group('wake variants', () {
    final w = WakeWord('Jimi');
    for (final s in [
      'Hey jim',
      'Ey jimir',
      'Hey jemi',
      'Хей жим',
      'Ҳей жимми',
      'hey jimmi fonda',
    ]) {
      test(s, () => expect(w.match(s), isNotNull));
    }
    test('hey alone or other names do not wake', () {
      expect(w.match('hey akam'), isNull);
      expect(w.match('hey sardor'), isNull);
    });
  });
}
