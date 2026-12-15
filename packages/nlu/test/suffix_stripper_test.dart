import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  const stripper = SuffixStripper();

  StemAnalysis best(String w) => stripper.best(w);

  group('relational words with possessive', () {
    test('akamga -> aka + m + ga', () {
      final a = best('akamga');
      expect((a.root, a.possessive, a.caseSuffix), ('aka', 'm', 'ga'));
      expect(a.isRelational, isTrue);
    });
    test('onamga -> ona + m + ga', () {
      final a = best('onamga');
      expect((a.root, a.possessive, a.caseSuffix), ('ona', 'm', 'ga'));
    });
    test('otamning -> ota + m + ning', () {
      final a = best('otamning');
      expect((a.root, a.possessive, a.caseSuffix), ('ota', 'm', 'ning'));
    });
    test('opamni -> opa + m + ni', () {
      final a = best('opamni');
      expect((a.root, a.possessive, a.caseSuffix), ('opa', 'm', 'ni'));
    });
    test('ukamdan -> uka + m + dan', () {
      final a = best('ukamdan');
      expect((a.root, a.possessive, a.caseSuffix), ('uka', 'm', 'dan'));
    });
    test('akam (no case) -> aka + m', () {
      final a = best('akam');
      expect((a.root, a.possessive, a.caseSuffix), ('aka', 'm', null));
    });
    test("do'stimga -> do'st + im + ga", () {
      final a = best("do'stimga");
      expect((a.root, a.possessive, a.caseSuffix), ("do'st", 'im', 'ga'));
    });
    test('singlimga restores the dropped vowel', () {
      final a = best('singlimga');
      expect((a.root, a.possessive), ('singil', 'im'));
    });
    test(
      "tog'amga works with apostrophe",
      () => expect(best("tog'amga").root, "tog'a"),
    );
    test(
      'togamga works without apostrophe',
      () => expect(best('togamga').root, "tog'a"),
    );
    test('second person: akang', () {
      final a = best('akang');
      expect((a.root, a.possessive), ('aka', 'ng'));
    });
    test('third person: akasiga', () {
      final a = best('akasiga');
      expect((a.root, a.possessive, a.caseSuffix), ('aka', 'si', 'ga'));
    });
    test('bare relational word', () {
      final a = best('aka');
      expect((a.root, a.possessive, a.caseSuffix), ('aka', null, null));
      expect(a.isRelational, isTrue);
    });
    test('relational with only case: akaga', () {
      final a = best('akaga');
      expect((a.root, a.possessive, a.caseSuffix), ('aka', null, 'ga'));
    });
  });

  group('names', () {
    test('Sardorga -> sardor + ga', () {
      final a = best('sardorga');
      expect((a.root, a.possessive, a.caseSuffix), ('sardor', null, 'ga'));
      expect(a.isRelational, isFalse);
    });
    test(
      'Sardorning -> sardor',
      () => expect(best('sardorning').root, 'sardor'),
    );
    test('Sardorni -> sardor', () => expect(best('sardorni').root, 'sardor'));
    test('Madinadan -> madina', () => expect(best('madinadan').root, 'madina'));
    test('Madinada -> madina', () => expect(best('madinada').root, 'madina'));
    test('names ending in -im keep it: Karim', () {
      expect(
        stripper.analyze('karim').map((a) => a.root),
        isNot(contains('kar')),
      );
      expect(best('karim').root, 'karim');
    });
    test(
      'names ending in -am keep it: Rustam',
      () => expect(best('rustam').root, 'rustam'),
    );
    test('Karimga never becomes kar', () {
      expect(
        stripper.analyze('karimga').map((a) => a.root),
        everyElement(isNot('kar')),
      );
    });
    test('-ka needs a stem ending in k', () {
      expect(best('malikka').root, 'malik');
      expect(best('anika').caseSuffix, isNull);
    });
    test(
      '-qa needs a stem ending in q',
      () => expect(best('ishtiyoqqa').root, 'ishtiyoq'),
    );
    test(
      'too short stems are not stripped',
      () => expect(best('nga').caseSuffix, isNull),
    );
  });

  group('helpers', () {
    test(
      'hasDative true for -ga',
      () => expect(stripper.hasDative('sardorga'), isTrue),
    );
    test(
      'hasDative true for akamga',
      () => expect(stripper.hasDative('akamga'), isTrue),
    );
    test(
      'hasDative false for nominative',
      () => expect(stripper.hasDative('sardor'), isFalse),
    );
    test(
      'hasDative false for -ni',
      () => expect(stripper.hasDative('sardorni'), isFalse),
    );
    test('isRelational', () {
      expect(stripper.isRelational('onamga'), isTrue);
      expect(stripper.isRelational('sardorga'), isFalse);
    });
    test('phraseForms strips the last word only', () {
      expect(
        stripper.phraseForms('sardor karimovga'),
        contains('sardor karimov'),
      );
    });
    test(
      'phraseForms on empty string',
      () => expect(stripper.phraseForms(''), isEmpty),
    );
    test('analyses are ranked relational first', () {
      final all = stripper.analyze('akamga');
      expect(all.first.isRelational, isTrue);
      expect(all.last.root, 'akamga');
    });
  });
}
