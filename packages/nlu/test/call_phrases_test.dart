import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  const parser = IntentParser();

  // What the Uzbek speech model typically writes (Cyrillic) or users say (Latin).
  const calls = <String, String>{
    'Ака, телефон қил': 'aka',
    'Акамга телефон қил': 'akamga',
    'Акамга қўнғироқ қил': 'akamga',
    'Акамга қўнғироқ қилинг': 'akamga',
    'Анварга қўнғироқ қилиб беринг': 'anvarga',
    'Анвар акага қўнғироқ қил': 'anvar akaga',
    'Дилшодни чақир': 'dilshodni',
    'Дилшодга звонит қил': 'dilshodga',
    'Онамга телефон қилгин': 'onamga',
    'Телефон қил акамга': 'akamga',
    'Анварга қўнғироқ': 'anvarga',
    'Қўнғироқ қилиш Анвар': 'anvar',
    'Анварга телефон қилсангиз': 'anvarga',
    'Акамга телефон қилсам бўладими': 'akamga',
    'Анвар билан гаплашмоқчиман': 'anvar',
    'Акамга телефон урсанг': 'akamga',
    'Акамнинг рақамини тер': 'akamning',
    "akamga qo'ng'iroq qil": 'akamga',
    'akamga qongiroq qil iltimos': 'akamga',
    'Позвони акамга': 'akamga',
  };

  group('call phrases', () {
    calls.forEach((phrase, contact) {
      test(phrase, () {
        final i = parser.parse(phrase);
        expect(i.type, IntentType.call);
        expect(i.contactQuery, contact);
      });
    });
  });

  group('yes', () {
    for (final t in [
      'ҳа',
      'ха',
      'ҳа қил',
      'ҳа майли',
      'тўғри',
      'ок',
      'хўп',
      'албатта',
      'ха бўлади',
      'ҳа қўнғироқ қил',
      'ha qil',
      "ha, qo'ng'iroq qil",
      'ҳа ҳа',
    ]) {
      test(t, () => expect(parser.parse(t).type, IntentType.confirmYes));
    }
  });

  group('no', () {
    for (final t in [
      'йўқ',
      'йўқ керак эмас',
      'бекор қил',
      'нет',
      'қилма',
      'ҳозир эмас',
      "yo'q",
      "yo'q yo'q",
      'qilmang',
    ]) {
      test(t, () => expect(parser.parse(t).type, IntentType.confirmNo));
    }
  });

  group('not mistaken for yes or no', () {
    test('a plain "qil" is not a yes', () {
      expect(parser.parse('qil').type, isNot(IntentType.confirmYes));
    });
    test('a call command is not a yes', () {
      expect(parser.parse('Акамга қўнғироқ қил').type, IntentType.call);
    });
    test('"telefon" alone is not a yes', () {
      expect(parser.parse('telefon').type, isNot(IntentType.confirmYes));
    });
  });
}
