import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  const p = IntentParser();

  group('send message', () {
    test('contact and text in one sentence', () {
      final i = p.parse('Muhammadjonga ketyapman deb sms yoz');
      expect(i.type, IntentType.sendMessage);
      expect(i.contactQuery, 'muhammadjonga');
      expect(i.messageText, 'ketyapman');
    });
    test('Cyrillic', () {
      final i = p.parse('Муҳаммаджонга кетяпман деб смс ёз');
      expect(i.type, IntentType.sendMessage);
      expect(i.messageText, isNotEmpty);
    });
    test('only "sms yoz": asks for the rest', () {
      final i = p.parse('sms yoz');
      expect(i.type, IntentType.sendMessage);
      expect(i.contactQuery, isNull);
      expect(i.messageText, isNull);
    });
    test('contact only', () {
      final i = p.parse('Muhammadjonga sms yoz');
      expect(i.type, IntentType.sendMessage);
      expect(i.contactQuery, 'muhammadjonga');
      expect(i.messageText, isNull);
    });
  });

  group('extractMessageBody', () {
    test('plain', () => expect(extractMessageBody('ketyapman'), 'ketyapman'));
    test(
      'with "deb yoz"',
      () => expect(extractMessageBody('ketyapman deb yoz'), 'ketyapman'),
    );
    test(
      'with "deb sms yoz"',
      () => expect(extractMessageBody('ketyapman deb sms yoz'), 'ketyapman'),
    );
  });

  group('choose', () {
    const cases = {
      'birinchisi': 0,
      'ikkinchisi': 1,
      'uchinchisini tanla': 2,
      '2': 1,
      'oxirgisi': -1,
      'иккинчиси': 1,
      'биринчи': 0,
    };
    cases.forEach((t, idx) {
      test(t, () {
        final i = p.parse(t);
        expect(i.type, IntentType.choose);
        expect(i.choiceIndex, idx);
      });
    });
    test('a name is not a choice', () {
      expect(p.parse('Bir Sardor').type, isNot(IntentType.choose));
    });
  });
}
