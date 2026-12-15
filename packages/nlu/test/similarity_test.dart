import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  group('jaroWinkler', () {
    test('identical strings', () => expect(jaroWinkler('sardor', 'sardor'), 1));
    test('empty vs text', () => expect(jaroWinkler('', 'a'), 0));
    test(
      'known value MARTHA/MARHTA',
      () => expect(jaroWinkler('martha', 'marhta'), closeTo(0.961, 0.001)),
    );
    test('shared prefix scores higher', () {
      expect(
        jaroWinkler('dilshod', 'dilshot'),
        greaterThan(jaroWinkler('dilshod', 'xilshod')),
      );
    });
    test(
      'unrelated strings are low',
      () => expect(jaroWinkler('sardor', 'madina'), lessThan(0.7)),
    );
  });

  group('editDistance', () {
    test('equal', () => expect(editDistance('telefon', 'telefon'), 0));
    test('one deletion', () => expect(editDistance('telfon', 'telefon'), 1));
    test(
      'transposition counts once',
      () => expect(editDistance('qognriq', 'qongriq'), 1),
    );
    test('empty', () => expect(editDistance('', 'abc'), 3));
  });

  group('phoneticKey', () {
    test(
      'vowel changes do not matter',
      () => expect(phoneticKey('sardor'), phoneticKey('sardar')),
    );
    test(
      'voiced/unvoiced merge',
      () => expect(phoneticKey('dilshod'), phoneticKey('tilshot')),
    );
    test(
      'q and k merge',
      () => expect(phoneticKey('qosim'), phoneticKey('kosim')),
    );
    test(
      'different names differ',
      () => expect(phoneticKey('sardor'), isNot(phoneticKey('madina'))),
    );
    test(
      'Cyrillic and Latin agree',
      () => expect(phoneticKey('Сардор'), phoneticKey('sardor')),
    );
  });

  group('nameSimilarity', () {
    test('exact', () => expect(nameSimilarity('Sardor', 'sardor'), 1));
    test(
      'apostrophe-insensitive',
      () => expect(nameSimilarity("O'ktam", 'oktam'), 1),
    );
    test(
      'typo is high',
      () => expect(nameSimilarity('sardar', 'sardor'), greaterThan(0.9)),
    );
    test(
      'different name is low',
      () => expect(nameSimilarity('zebo', 'madina'), lessThan(0.6)),
    );
  });
}
