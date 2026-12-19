import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  remindersMain();
  asksMain();
  timeMain();
  alarmsMain();
  remindMinutesMain();
  remindersMore();
  silentAndNumbersMain();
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
  test('time is said exactly', () {
    expect(
      timeSpokenNice(DateTime(2026, 1, 1, 20, 43)),
      'Soat yigirmayu qirq uch.',
    );
    expect(timeSpokenNice(DateTime(2026, 1, 1, 7, 5)), 'Soat yettiyu besh.');
    expect(
      timeSpokenNice(DateTime(2026, 1, 1, 8, 38)),
      "Soat sakkizu o'ttiz sakkiz.",
    );
    expect(timeSpokenNice(DateTime(2026, 1, 1, 8, 0)), 'Soat sakkiz.');
    expect(timeTextNice(DateTime(2026, 1, 1, 20, 43)), 'Soat 20:43');
  });
}

void alarmsMain() {
  const p = IntentParser();
  void alarm(String said, int h, int m, {DayPeriod? period}) {
    test('alarm: $said', () {
      final a = p.parse(said);
      expect(a.type, IntentType.setAlarm, reason: said);
      expect(a.hour, h, reason: said);
      expect(a.minute, m, reason: said);
      if (period != null) expect(a.dayPeriod, period);
    });
  }

  alarm('soat yettiyu besh ga budilnik qoy', 7, 5);
  alarm('soat yettiyu bech ga budilnik qoy', 7, 5);
  alarm("sakkizu o'ttiz sakkizga budilnik qo'y", 8, 38);
  alarm("sakkiz yarimga budilnik qo'y", 8, 30);
  alarm("ertalabki yetti ga budilnik qo'y", 7, 0, period: DayPeriod.morning);
  alarm("yettiyu yigirma ga budilnik qo'y", 7, 20);
  alarm("kechki to'qqiz ga budilnik qo'y", 9, 0, period: DayPeriod.evening);
  alarm('soat 7 5 ga butunlik qoy', 7, 5);
  alarm('Соат 7:30 га будунлик қўй.', 7, 30);
  alarm("soat 7 5 ga butunlik foy", 7, 5);
  alarm("meni soat oltida uyg'ot", 6, 0);
  alarm("yettiga yigirma minut qoldi budilnik qo'y", 6, 40);
  alarm("yetti chorak kam budilnik qo'y", 6, 45);
  alarm("soat o'n besh o'n besh ga budilnik qo'y", 15, 15);
  test('tomorrow', () {
    expect(p.parse("ertaga soat 7 ga budilnik qo'y").dayOffset, 1);
  });
}

void remindMinutesMain() {
  const p = IntentParser();
  test('reminder with minutes', () {
    final a = p.parse('soat 8 38 da dars qilishim kerak');
    expect(a.type, IntentType.setReminder);
    expect([a.hour, a.minute], [8, 38]);
    final b = p.parse("soat sakkizu o'ttiz sakkizda dars qilishim kerak");
    expect([b.hour, b.minute], [8, 38]);
    final c = p.parse('soat 9 da 3 ta non olishim kerak');
    expect([c.hour, c.minute], [9, 0]);
  });
}

void remindersMore() {
  const p = IntentParser();
  test('reminders as the recognizer writes them', () {
    final a = p.parse("soat yigirmayu o'ttiz beshga uxlashim kerak");
    expect([a.type, a.hour, a.minute], [IntentType.setReminder, 20, 35]);
    final b = p.parse('Соат 20:35 га ухлашим керак');
    expect([b.hour, b.minute], [20, 35]);
    final c = p.parse("yigirma yigirma oltiga uyg'onishim kerak");
    expect([c.type, c.hour, c.minute], [IntentType.setReminder, 20, 26]);
  });
}

void silentAndNumbersMain() {
  const p = IntentParser();
  void silent(String said, bool on) {
    test('silent: $said', () {
      final a = p.parse(said);
      expect(a.type, IntentType.silentMode, reason: said);
      expect(a.turnOn, on, reason: said);
    });
  }

  silent("telefonni ovozsiz rejimga o'tkaz", true);
  silent('telefonni bezzvuk qil', true);
  silent('bezzvuk rejimni yoq', true);
  silent('telefonni bezzvukdan chiqar', false);
  silent("ovozsiz rejimdan chiqar", false);
  silent("bezzvukni o'chir", false);
  silent("ovozli rejimga o'tkaz", false);

  test('short and long dictated numbers', () {
    expect(p.parse("0611 ga qo'ng'iroq qil").phoneNumber, '0611');
    expect(p.parse('103 ga telefon qil').phoneNumber, '103');
    expect(
      p.parse("88 lik 773 32 12 ga qo'ng'iroq qil").phoneNumber,
      '887733212',
    );
    expect(p.parse("88lik 773 32 12 ga qongiroq qil").phoneNumber, '887733212');
    expect(
      p
          .parse(
            "sakson sakkizlik yetti yuz yetmish uch o'ttiz ikki o'n ikki ga telefon qil",
          )
          .phoneNumber,
      '887733212',
    );
    expect(p.parse("Sardorga qo'ng'iroq qil").phoneNumber, isNull);
  });
}
