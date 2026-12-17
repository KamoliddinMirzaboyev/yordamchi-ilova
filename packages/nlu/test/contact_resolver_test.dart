import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

const sardorK = Contact(id: '1', displayName: 'Sardor Karimov');
const sardorI = Contact(id: '2', displayName: 'Sardor Ishxona');
const madina = Contact(id: '3', displayName: 'Madina');
const akmal = Contact(id: '4', displayName: 'Akmal Rahimov');
const dilshod = Contact(id: '5', displayName: 'Dilshod Tursunov');
const bahrom = Contact(id: '6', displayName: 'Bahrom Aliyev');
const cyrillic = Contact(id: '7', displayName: 'Жасур Эргашев');

final all = [sardorK, sardorI, madina, akmal, dilshod, bahrom, cyrillic];

ResolveResult resolve(
  String q, {
  List<Alias> aliases = const [],
  List<Contact>? contacts,
}) => ContactResolver(contacts: contacts ?? all, aliases: aliases).resolve(q);

void main() {
  group('aliases come first', () {
    test('akamga -> alias akam', () {
      final r = resolve('akamga', aliases: [const Alias('akam', '6')]);
      expect(r.status, ResolveStatus.resolved);
      expect(r.best!.contact, bahrom);
      expect(r.best!.source, MatchSource.alias);
      expect(r.best!.score, 1);
    });
    test('alias matches without the possessive: aka', () {
      final r = resolve('akani', aliases: [const Alias('akam', '6')]);
      expect(r.best!.contact, bahrom);
    });
    test('Cyrillic query hits a Latin alias', () {
      final r = resolve('акамга', aliases: [const Alias('akam', '6')]);
      expect(r.best!.contact, bahrom);
    });
    test('Cyrillic alias hits a Latin query', () {
      final r = resolve('onamga', aliases: [const Alias('онам', '3')]);
      expect(r.best!.contact, madina);
    });
    test('alias beats a fuzzy name match', () {
      // "Akmal" looks like "akam", but the alias wins.
      final r = resolve('akamga', aliases: [const Alias('akam', '3')]);
      expect(r.best!.contact, madina);
      expect(r.best!.source, MatchSource.alias);
    });
    test('alias with a spoken two-word form', () {
      final r = resolve(
        'katta akamga',
        aliases: [const Alias('katta akam', '6')],
      );
      expect(r.best!.contact, bahrom);
    });
    test('same alias on two contacts is ambiguous', () {
      final r = resolve(
        'akamga',
        aliases: [const Alias('akam', '6'), const Alias('akam', '4')],
      );
      expect(r.status, ResolveStatus.ambiguous);
      expect(r.candidates.length, 2);
    });
    test('alias to a missing contact is ignored', () {
      final r = resolve('akamga', aliases: [const Alias('akam', '999')]);
      expect(r.best?.source, isNot(MatchSource.alias));
    });
    test('a plain name does not match a relational alias', () {
      final r = resolve('madinaga', aliases: [const Alias('akam', '6')]);
      expect(r.best!.contact, madina);
      expect(r.best!.source, MatchSource.fuzzy);
    });
  });

  group('fuzzy matching', () {
    test('exact first name', () {
      final r = resolve('dilshodga');
      expect(r.status, ResolveStatus.resolved);
      expect(r.best!.contact, dilshod);
    });
    test(
      'single-word contact',
      () => expect(resolve('madinaga').best!.contact, madina),
    );
    test('ASR typo: dilshot', () {
      final r = resolve('dilshot');
      expect(r.status, ResolveStatus.resolved);
      expect(r.best!.contact, dilshod);
    });
    test('ASR vowel typo: bahram', () {
      final r = resolve('bahram');
      expect(r.status, ResolveStatus.resolved);
      expect(r.best!.contact, bahrom);
    });
    test('apostrophe-less match: Oktam', () {
      final r = resolve(
        'oktamga',
        contacts: [const Contact(id: '9', displayName: "O'ktam")],
      );
      expect(r.status, ResolveStatus.resolved);
    });
    test('Cyrillic contact name, Latin query', () {
      final r = resolve('jasurga');
      expect(r.status, ResolveStatus.resolved);
      expect(r.best!.contact, cyrillic);
    });
    test('Latin contact name, Cyrillic query', () {
      final r = resolve('Мадинага');
      expect(r.best!.contact, madina);
    });
    test('full name picks the right Sardor', () {
      final r = resolve('sardor karimovga');
      expect(r.status, ResolveStatus.resolved);
      expect(r.best!.contact, sardorK);
    });
    test('second Sardor by surname', () {
      final r = resolve('sardor ishxonaga');
      expect(r.status, ResolveStatus.resolved);
      expect(r.best!.contact, sardorI);
    });
    test(
      'surname alone is enough',
      () => expect(resolve('tursunovga').best!.contact, dilshod),
    );
  });

  group('never guess', () {
    test('two Sardors -> ambiguous with both candidates', () {
      final r = resolve('sardorga');
      expect(r.status, ResolveStatus.ambiguous);
      expect(
        r.candidates.map((c) => c.contact),
        containsAll([sardorK, sardorI]),
      );
    });
    test('ambiguous result lists at most maxCandidates', () {
      final many = [
        for (var i = 0; i < 6; i++) Contact(id: '$i', displayName: 'Sardor $i'),
      ];
      final r = resolve('sardor', contacts: many);
      expect(r.status, ResolveStatus.ambiguous);
      expect(r.candidates.length, 6);
    });
    test('exact full name beats a longer name sharing the word', () {
      const plain = Contact(id: 'a', displayName: 'Sardor');
      const long = Contact(id: 'b', displayName: 'Sardor Karimov');
      final r = resolve('sardor', contacts: [long, plain]);
      expect(r.status, ResolveStatus.resolved);
      expect(r.best!.contact, plain);
    });
    test('weak match is ambiguous, not resolved', () {
      final r = resolve('dilmurod');
      expect(r.status, ResolveStatus.ambiguous);
      expect(r.best!.contact, dilshod);
    });
    test('unknown name -> notFound', () {
      final r = resolve('zebo');
      expect(r.status, ResolveStatus.notFound);
      expect(r.candidates, isEmpty);
    });
    test(
      'empty query -> notFound',
      () => expect(resolve('').status, ResolveStatus.notFound),
    );
    test(
      'no contacts -> notFound',
      () => expect(
        resolve('akamga', contacts: const []).status,
        ResolveStatus.notFound,
      ),
    );
    test('candidates are sorted best first', () {
      final r = resolve('sardor');
      final scores = r.candidates.map((c) => c.score).toList();
      expect(scores, [...scores]..sort((a, b) => b.compareTo(a)));
    });
    test('a stricter threshold turns a clear match into ambiguous', () {
      final strict = ContactResolver(
        contacts: all,
        config: const ResolverConfig(threshold: 1.1),
      );
      expect(strict.resolve('dilshot').status, ResolveStatus.ambiguous);
    });
  });

  group('parser + resolver end to end', () {
    ResolveResult run(String speech, {List<Alias> aliases = const []}) {
      final intent = const IntentParser().parse(speech);
      return ContactResolver(
        contacts: all,
        aliases: aliases,
      ).resolve(intent.contactQuery ?? '');
    }

    test('"Akamga telefon qil" with alias', () {
      expect(
        run(
          'Akamga telefon qil',
          aliases: [const Alias('akam', '6')],
        ).best!.contact,
        bahrom,
      );
    });
    test(
      '"Дилшодга қўнғироқ қил"',
      () => expect(run('Дилшодга қўнғироқ қил').best!.contact, dilshod),
    );
    test('"Sardorga qongiroq qil" asks which Sardor', () {
      expect(run('Sardorga qongiroq qil').status, ResolveStatus.ambiguous);
    });
  });
}
