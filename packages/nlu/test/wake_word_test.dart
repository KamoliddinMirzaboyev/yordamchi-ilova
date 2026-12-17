import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  final wake = WakeWord('Jimi');

  group('matches', () {
    for (final text in [
      'hey jimi',
      'Hey Jimi',
      'hey jimmy',
      'хей жими',
      'ҳей жими',
      'хэй джими',
      'hay jimi',
      'heyjimi',
      'jimi',
      'жими',
      'hey jimmi',
      'hey jimi,',
    ]) {
      test(text, () => expect(wake.match(text), isNotNull));
    }
  });

  group('rejects', () {
    for (final text in [
      '',
      'hey',
      'jim',
      'жим',
      'akamga telefon qil',
      'hey akam',
      'bu jimi emas',
      'xayrli tong',
    ]) {
      test('"$text"', () => expect(wake.match(text), isNull));
    }
  });

  group('remainder', () {
    test('the command after the wake phrase is returned', () {
      expect(
        wake.match('hey jimi akamga telefon qil')!.remainder,
        'akamga telefon qil',
      );
    });

    test('Cyrillic command is transliterated', () {
      expect(
        wake.match('хей жими акамга телефон қил')!.remainder,
        'akamga telefon qil',
      );
    });

    test('only the wake phrase leaves an empty remainder', () {
      expect(wake.match('hey jimi')!.remainder, isEmpty);
    });
  });

  test('a one-letter slip is tolerated only after "hey"', () {
    expect(wake.match('hey jimo'), isNotNull);
    expect(wake.match('jimo'), isNull);
  });

  test('another name works the same', () {
    final w = WakeWord('Yordamchi');
    expect(
      w.match('hey yordamchi akamga qo\'ng\'iroq qil')!.remainder,
      "akamga qo'ng'iroq qil",
    );
    expect(w.match('Jimi'), isNull);
  });

  test('the remainder feeds the intent parser', () {
    final intent = IntentParser().parse(
      wake.match('hey jimi akamga telefon qil')!.remainder,
    );
    expect(intent.type, IntentType.call);
  });
}
