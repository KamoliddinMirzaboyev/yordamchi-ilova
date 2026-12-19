import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  remindersMain();
  asksMain();
  timeMain();
  const p = IntentParser();

  group('currency', () {
    test('"23 u 4 dollar" is 23.4', () {
      final a = p.parse("23 u 4 dollar so'mda qancha");
      expect(a.type, IntentType.convertCurrency);
      expect(a.amount, 23.4);
      expect(a.currency, 'USD');
      expect(a.toCurrency, 'UZS');
    });
    test('"24 butun 9"', () {
      final a = p.parse("24 butun 9 dollar so'mda qancha bo'lyapti");
      expect(a.amount, 24.9);
      expect(a.currency, 'USD');
    });
    test('words', () {
      final a = p.parse("yigirma uch butun to'rt dollar so'mda qancha");
      expect(a.amount, 23.4);
      final b = p.parse("ikki yuz ellik yevro necha so'm");
      expect(b.amount, 250);
      expect(b.currency, 'EUR');
      final c = p.parse("besh ming rubl qancha");
      expect(c.amount, 5000);
    });
    test('digits with thousands', () {
      final a = p.parse("1 000 000 so'm dollarda qancha");
      expect(a.amount, 1000000);
      expect(a.currency, 'UZS');
      expect(a.toCurrency, 'USD');
    });
    test('just the rate', () {
      final a = p.parse('dollar kursi qancha');
      expect(a.amount, 1);
      expect(a.currency, 'USD');
      expect(a.toCurrency, 'UZS');
    });
    test('not a question: no currency intent', () {
      expect(
        p.parse('dollar'),
        isNot(
          isA<Intent>().having(
            (i) => i.type,
            'type',
            IntentType.convertCurrency,
          ),
        ),
      );
    });
  });

  group('weather', () {
    test('today and tomorrow', () {
      expect(p.parse('ob-havo qanday').type, IntentType.tellWeather);
      expect(p.parse('ob havo qanday').dayOffset, 0);
      expect(p.parse('ertaga ob-havo qanday bo\'ladi').dayOffset, 1);
      expect(p.parse("bugun havo qanday").type, IntentType.tellWeather);
    });
  });

  group('prayer', () {
    test('names', () {
      expect(p.parse('shom namozi qachon').prayer, Prayer.maghrib);
      expect(p.parse('bomdod necha da').prayer, Prayer.fajr);
      expect(p.parse('xufton namozi vaqti qachon').prayer, Prayer.isha);
      expect(p.parse('peshin qachon').prayer, Prayer.dhuhr);
      expect(p.parse('quyosh qachon chiqadi').prayer, Prayer.sunrise);
    });
    test('all and next', () {
      final a = p.parse('namoz vaqtlari');
      expect(a.type, IntentType.tellPrayer);
      expect(a.prayer, isNull);
      expect(p.parse('keyingi namoz qachon').prayer, isNull);
    });
    test('the evening is not a prayer', () {
      expect(p.parse('shomda akamga qongiroq qil').type, IntentType.call);
    });
  });

  test('goodbye cancels', () {
    expect(p.parse('hayr').type, IntentType.cancel);
    expect(p.parse('xayr xayr').type, IntentType.cancel);
  });

  group('prayer times', () {
    test('Tashkent in winter and summer look right', () {
      final c = cityById('toshkent');
      final w = prayerTimes(DateTime(2026, 12, 19), c.lat, c.lon);
      expect(hhmm(w[Prayer.sunrise]), '07:44');
      expect(hhmm(w[Prayer.maghrib]), '16:56');
      final s = prayerTimes(DateTime(2026, 6, 21), c.lat, c.lon);
      expect(s[Prayer.fajr].isBefore(s[Prayer.sunrise]), isTrue);
      expect(s[Prayer.maghrib].hour, inInclusiveRange(19, 20));
    });
    test('order within the day and the next prayer', () {
      final c = cityById('samarqand');
      final t = prayerTimes(DateTime(2026, 12, 19), c.lat, c.lon);
      final all = Prayer.values.map((p) => t[p]).toList();
      for (var i = 1; i < all.length; i++) {
        expect(all[i].isAfter(all[i - 1]), isTrue);
      }
      expect(t.next(DateTime(2026, 12, 19, 13))?.key, Prayer.asr);
      expect(t.next(DateTime(2026, 12, 19, 23)), isNull);
    });
    test('west is later than east', () {
      final e = prayerTimes(DateTime(2026, 12, 19), 40.78, 72.34); // Andijon
      final w = prayerTimes(DateTime(2026, 12, 19), 42.45, 59.61); // Nukus
      expect(w[Prayer.dhuhr].isAfter(e[Prayer.dhuhr]), isTrue);
    });
  });
}

void remindersMain() {
  const p = IntentParser();
  group('reminders', () {
    test('lesson at 8', () {
      final a = p.parse('bugun soat 8 da dars qilishim kerak');
      expect(a.type, IntentType.setReminder);
      expect(a.hour, 8);
      expect(a.messageText, 'dars qilishim kerak');
    });
    test('call Sardor at 12', () {
      final a = p.parse('soat 12 da Sardorga telefon qilishim kerak');
      expect(a.type, IntentType.setReminder);
      expect(a.hour, 12);
      expect(a.messageText, 'sardorga telefon qilishim kerak');
    });
    test('words and tomorrow', () {
      final a = p.parse("ertaga soat o'n ikki da uchrashuv bor eslatib qo'y");
      expect(a.type, IntentType.setReminder);
      expect(a.hour, 12);
      expect(a.dayOffset, 1);
    });
    test('not a reminder', () {
      expect(p.parse("Sardorga qo'ng'iroq qil").type, IntentType.call);
      expect(p.parse('kerak emas').type, IntentType.cancel);
      expect(p.parse('6 ga budilnik qoy').type, IntentType.setAlarm);
    });
  });
}

void asksMain() {
  const p = IntentParser();
  test('"asr nechida", "xufton nechchida" are understood', () {
    expect(p.parse('asr nechida').prayer, Prayer.asr);
    expect(p.parse('xufton nechchida').prayer, Prayer.isha);
    expect(p.parse('Xufton nechida').type, IntentType.tellPrayer);
  });
  test('nearest city keeps the position', () {
    final c = nearestCity(41.0, 71.7);
    expect(c.name, 'Namangan');
    expect(c.lat, 41.0);
  });
}

void timeMain() {
  test('time is said naturally', () {
    expect(
      timeSpokenNice(DateTime(2026, 1, 1, 20, 9)),
      "Soat yigirmadan to'qqiz daqiqa o'tdi.",
    );
    expect(
      timeTextNice(DateTime(2026, 1, 1, 20, 9)),
      "Soat 20 dan 9 daqiqa o'tdi",
    );
    expect(
      timeSpokenNice(DateTime(2026, 1, 1, 19, 50)),
      "Soat yigirmaga o'n daqiqa qoldi.",
    );
    expect(timeSpokenNice(DateTime(2026, 1, 1, 8, 0)), "Soat sakkiz bo'ldi.");
    expect(
      timeSpokenNice(DateTime(2026, 1, 1, 23, 45)),
      'Soat nolga o\'n besh daqiqa qoldi.',
    );
  });
}
