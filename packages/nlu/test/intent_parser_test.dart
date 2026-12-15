import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

const parser = IntentParser();

void expectCall(String input, String? contact) {
  final i = parser.parse(input);
  expect(i.type, IntentType.call, reason: input);
  expect(i.contactQuery, contact, reason: input);
}

void expectSend(String input, String? contact, String? text) {
  final i = parser.parse(input);
  expect(i.type, IntentType.sendMessage, reason: input);
  expect(i.contactQuery, contact, reason: input);
  expect(i.messageText, text, reason: input);
}

void expectType(String input, IntentType type) {
  expect(parser.parse(input).type, type, reason: input);
}

void main() {
  group('CALL', () {
    test(
      'Akamga telefon qil',
      () => expectCall('Akamga telefon qil', 'akamga'),
    );
    test(
      "Sardorga qo'ng'iroq qil",
      () => expectCall("Sardorga qo'ng'iroq qil", 'sardorga'),
    );
    test(
      'zvonit qil (Russian word)',
      () => expectCall('Akamga zvonit qil', 'akamga'),
    );
    test(
      'qo\'ng\'iroq qilib ber',
      () => expectCall("Onamga qo'ng'iroq qilib ber", 'onamga'),
    );
    test('chaqir', () => expectCall('Sardorni chaqir', 'sardorni'));
    test('ter', () => expectCall('Sardorni ter', 'sardorni'));
    test(
      'verb first: telefon qil akamga',
      () => expectCall('telefon qil akamga', 'akamga'),
    );
    test(
      "verb first: qo'ng'iroq qil Dilshodga",
      () => expectCall("qo'ng'iroq qil Dilshodga", 'dilshodga'),
    );
    test(
      'Cyrillic: АКАМГА ТЕЛЕФОН ҚИЛ',
      () => expectCall('АКАМГА ТЕЛЕФОН ҚИЛ', 'akamga'),
    );
    test(
      'Cyrillic: қўнғироқ',
      () => expectCall('Сардорга қўнғироқ қил', 'sardorga'),
    );
    test(
      'Cyrillic with Russian звонить',
      () => expectCall('акамга звонить қил', 'akamga'),
    );
    test(
      'missing apostrophes: qongiroq',
      () => expectCall('Akamga qongiroq qil', 'akamga'),
    );
    test(
      'typo: telefon qi (cut off)',
      () => expectCall('Akamga telefon qi', 'akamga'),
    );
    test('typo: telfon', () => expectCall('Akamga telfon qil', 'akamga'));
    test('typo: qongirok', () => expectCall('Akamga qongirok qil', 'akamga'));
    test('typo: zvanit', () => expectCall('Akamga zvanit qil', 'akamga'));
    test(
      'backtick apostrophes',
      () => expectCall('Akamga qo`ng`iroq qil', 'akamga'),
    );
    test(
      'curly apostrophes',
      () => expectCall('Akamga qo‘ng‘iroq qil', 'akamga'),
    );
    test(
      'modifier apostrophes',
      () => expectCall('Akamga qoʻngʻiroq qil', 'akamga'),
    );
    test(
      'two-word contact',
      () => expectCall('Sardor Karimovga telefon qil', 'sardor karimovga'),
    );
    test(
      'politeness filler: iltimos',
      () => expectCall('Iltimos Madinaga telefon qil', 'madinaga'),
    );
    test(
      'polite form: qiling',
      () => expectCall('Akamga telefon qiling', 'akamga'),
    );
    test(
      'menga filler',
      () => expectCall('Menga akamga telefon qilib ber', 'akamga'),
    );
    test(
      'punctuation and capitals',
      () => expectCall('Akamga, Telefon Qil!', 'akamga'),
    );
    test('pozvoni', () => expectCall('Akamga pozvoni', 'akamga'));
    test('no contact named', () => expectCall('telefon qil', null));
    test('noun only', () => expectCall('Akamga telefon', 'akamga'));
    test('name close to a keyword is still a name', () {
      // "Sardor" is nowhere near any call keyword.
      expectCall('Sardor telefon qil', 'sardor');
    });
    test(
      'name starting with Oqil is not the read command',
      () => expectCall('Oqilga telefon qil', 'oqilga'),
    );
    test('exact keywords have confidence 1', () {
      expect(parser.parse('Akamga telefon qil').confidence, 1);
    });
    test('typos lower the confidence', () {
      expect(parser.parse('Akamga telfon qil').confidence, lessThan(1));
      expect(parser.parse('Akamga telfon qil').confidence, greaterThan(0.5));
    });
    test('normalizedText is exposed', () {
      expect(
        parser.parse('Akamga, Telefon QIL!').normalizedText,
        'akamga telefon qil',
      );
    });
  });

  group('SEND_MESSAGE', () {
    test('deb yoz', () {
      expectSend(
        'Onamga 5 daqiqada yetib boraman deb yoz',
        'onamga',
        '5 daqiqada yetib boraman',
      );
    });
    test(
      'short message',
      () => expectSend(
        'Akamga men kechikaman deb yoz',
        'akamga',
        'men kechikaman',
      ),
    );
    test(
      "deb jo'nat",
      () => expectSend(
        "Sardorga uyga keldim deb jo'nat",
        'sardorga',
        'uyga keldim',
      ),
    );
    test(
      'deb jonat (no apostrophe)',
      () => expectSend(
        'Sardorga uyga keldim deb jonat',
        'sardorga',
        'uyga keldim',
      ),
    );
    test(
      'deb yubor',
      () => expectSend(
        'Onamga 10 daqiqada boraman deb yubor',
        'onamga',
        '10 daqiqada boraman',
      ),
    );
    test(
      'deb yozib qo\'y',
      () => expectSend(
        "Akamga yetib keldim deb yozib qo'y",
        'akamga',
        'yetib keldim',
      ),
    );
    test('Cyrillic', () {
      expectSend(
        'Онамга 5 дақиқада етиб бораман деб ёз',
        'onamga',
        '5 daqiqada yetib boraman',
      );
    });
    test('two-word contact', () {
      expectSend(
        'Sardor Karimovga bugun kelmayman deb yoz',
        'sardor karimovga',
        'bugun kelmayman',
      );
    });
    test(
      'contact without -ga',
      () => expectSend('Onam men borayapman deb yoz', 'onam', 'men borayapman'),
    );
    test('relational first word is never merged with the text', () {
      expectSend('Akam uyga kelaman deb yoz', 'akam', 'uyga kelaman');
    });
    test('message that mentions a phone is not a call', () {
      expectSend(
        'Akamga telefon olib kel deb yoz',
        'akamga',
        'telefon olib kel',
      );
    });
    test(
      'xabar yoz pattern',
      () => expectSend(
        "Akamga xabar yoz men yo'ldaman",
        'akamga',
        "men yo'ldaman",
      ),
    );
    test(
      'xabar yoz without text',
      () => expectSend('Akamga xabar yoz', 'akamga', null),
    );
    test(
      'deb yoz without text',
      () => expectSend('Akamga deb yoz', 'akamga', null),
    );
    test('xabar yoz first, contact after', () {
      expectSend('xabar yoz Sardorga kech qolaman', 'sardorga', 'kech qolaman');
    });
    test('message contains "o\'qi" but is still a message', () {
      expectSend("Akamga kitobni o'qi deb yoz", 'akamga', "kitobni o'qi");
    });
    test('deb in the middle of the text uses the last deb+verb', () {
      expectSend(
        'Akamga u kelaman deb aytdi deb yoz',
        'akamga',
        'u kelaman deb aytdi',
      );
    });
  });

  group('READ_MESSAGES', () {
    test(
      "Xabarlarni o'qi",
      () => expectType("Xabarlarni o'qi", IntentType.readMessages),
    );
    test(
      "o'qib ber",
      () => expectType("xabarlarni o'qib ber", IntentType.readMessages),
    );
    test(
      'yangi xabarlarni',
      () => expectType("Yangi xabarlarni o'qi", IntentType.readMessages),
    );
    test(
      'Cyrillic',
      () => expectType('Хабарларни ўқи', IntentType.readMessages),
    );
    test(
      'missing apostrophe: oqi',
      () => expectType('xabarlarni oqi', IntentType.readMessages),
    );
    test('verb only', () => expectType("o'qi", IntentType.readMessages));
    test(
      "o'qib bering",
      () => expectType("xabarlarni o'qib bering", IntentType.readMessages),
    );
  });

  group('CONFIRM_YES', () {
    for (final s in [
      'ha',
      'Ha',
      'xa',
      'albatta',
      'yubor',
      'Ha, albatta',
      'ҳа',
      'haa',
      'mayli',
      "xo'p",
    ]) {
      test(s, () => expectType(s, IntentType.confirmYes));
    }
    test('"Hamidga telefon qil" is not a yes', () {
      expectCall('Hamidga telefon qil', 'hamidga');
    });
  });

  group('CONFIRM_NO', () {
    for (final s in [
      "yo'q",
      'yoq',
      'Yo`q',
      'bekor qil',
      'йўқ',
      "yo'q yo'q",
      "yo'qqq",
    ]) {
      test(s, () => expectType(s, IntentType.confirmNo));
    }
    test(
      '"qil" alone is not a no',
      () => expectType('qil', IntentType.unknown),
    );
  });

  group('CANCEL', () {
    for (final s in ["to'xta", "to'xtat", 'kerak emas', 'stop', 'yetarli']) {
      test(s, () => expectType(s, IntentType.cancel));
    }
  });

  group('UNKNOWN', () {
    for (final s in ['', '   ', '?!', 'salom', 'bugun havo yaxshi', 'Sardor']) {
      test('"$s"', () => expectType(s, IntentType.unknown));
    }
    test(
      'unknown has confidence 0',
      () => expect(parser.parse('salom').confidence, 0),
    );
  });
}
