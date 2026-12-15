import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  group('normalize', () {
    test(
      'lowercases Latin',
      () => expect(normalize('AKAMGA Telefon QIL'), 'akamga telefon qil'),
    );
    test('lowercases Cyrillic', () => expect(normalize('АКАМГА'), 'akamga'));
    test(
      'unifies modifier-letter apostrophe (ʻ)',
      () => expect(normalize('qoʻngʻiroq'), "qo'ng'iroq"),
    );
    test('unifies ʼ', () => expect(normalize('oʼqi'), "o'qi"));
    test(
      'unifies curly quotes',
      () => expect(normalize('qo‘ng‘iroq o’qi'), "qo'ng'iroq o'qi"),
    );
    test(
      'unifies backtick',
      () => expect(normalize('qo`ng`iroq'), "qo'ng'iroq"),
    );
    test('unifies acute accent', () => expect(normalize('yo´q'), "yo'q"));
    test(
      'removes punctuation',
      () => expect(normalize('Akamga, telefon qil!'), 'akamga telefon qil'),
    );
    test(
      'collapses whitespace',
      () => expect(
        normalize('  akamga \t  telefon\nqil  '),
        'akamga telefon qil',
      ),
    );
    test(
      'drops edge apostrophes',
      () => expect(normalize("'salom' dedi"), 'salom dedi'),
    );
    test('keeps digits', () => expect(normalize('5 daqiqada'), '5 daqiqada'));
    test('empty input', () => expect(normalize(''), ''));
    test('punctuation only', () => expect(normalize('?!...'), ''));
    test('is idempotent', () {
      const s = 'Қўнғироқ қил, O‘zbek!';
      expect(normalize(normalize(s)), normalize(s));
    });
  });

  group('Cyrillic to Latin', () {
    test('digraphs ш ч', () => expect(normalize('шоша чой'), 'shosha choy'));
    test(
      'Uzbek letters ў ғ қ ҳ',
      () => expect(normalize('ўғил қалам ҳовли'), "o'g'il qalam hovli"),
    );
    test('ё ю я', () => expect(normalize('ёз юр яхши'), 'yoz yur yaxshi'));
    test('х is x', () => expect(normalize('хабар'), 'xabar'));
    test('ҳ is h', () => expect(normalize('ҳа'), 'ha'));
    test('ъ becomes apostrophe', () => expect(normalize('маъно'), "ma'no"));
    test('soft sign is dropped', () => expect(normalize('звонить'), 'zvonit'));
    test('е at word start is ye', () => expect(normalize('етиб'), 'yetib'));
    test('е inside a word is e', () => expect(normalize('телефон'), 'telefon'));
    test(
      'full phrase',
      () =>
          expect(normalize('Сардорга қўнғироқ қил'), "sardorga qo'ng'iroq qil"),
    );
    test(
      'mixed scripts',
      () => expect(normalize('акамга telefon қил'), 'akamga telefon qil'),
    );
  });

  group('Turkish-style Latin from the uz-Latn ASR model', () {
    test(
      'ö ğ become o\' g\'',
      () => expect(normalize('bölib yoruğlik'), "bo'lib yorug'lik"),
    );
    test(
      'ç ş become ch sh',
      () => expect(normalize('tomçi sinişi'), 'tomchi sinishi'),
    );
    test('dotless ı', () => expect(normalize('qızıl'), 'qizil'));
    test('matches the Cyrillic model output', () {
      expect(normalize('körinadigan'), normalize('кўринадиган'));
    });
  });

  group('fold', () {
    test('removes apostrophes', () => expect(fold("qo'ng'iroq"), 'qongiroq'));
  });
}
