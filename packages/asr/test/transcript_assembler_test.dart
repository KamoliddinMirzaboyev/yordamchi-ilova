import 'package:asr/asr.dart';
import 'package:test/test.dart';

const t0 = Duration.zero;

void main() {
  test('partial text is open + tail', () {
    final a = TranscriptAssembler();
    final r = a.apply(
      '[{"type":"partial","open":[{"text":"Akamga","start":0,"end":0.5}],'
      '"tail":[{"text":"telefon","start":0.5,"end":0.9}]}]',
      t0,
    );
    expect(r.single.text, 'Akamga telefon');
    expect(r.single.isFinal, isFalse);
  });

  test('commit appends and clears the partial', () {
    final a = TranscriptAssembler()
      ..apply(
        '[{"type":"partial","open":[{"text":"ak","start":0,"end":1}],"tail":[]}]',
        t0,
      );
    final r = a.apply(
      '[{"type":"commit","words":[{"text":"Akamga","start":0,"end":1}]}]',
      t0,
    );
    expect(r.single.text, 'Akamga');
  });

  test('later partial goes after committed words', () {
    final a = TranscriptAssembler()
      ..apply(
        '[{"type":"commit","words":[{"text":"Akamga","start":0,"end":1}]}]',
        t0,
      );
    final r = a.apply(
      '[{"type":"partial","open":[],"tail":[{"text":"tele","start":1,"end":1.2}]}]',
      t0,
    );
    expect(r.single.text, 'Akamga tele');
  });

  test('eou above 0.5 ends the turn', () {
    final a = TranscriptAssembler();
    final r = a.apply(
      '[{"type":"commit","words":[{"text":"Salom","start":0,"end":1}]},{"type":"eou","at":1.2,"p":0.93}]',
      t0,
    );
    expect(r.last.endOfTurn, isTrue);
    expect(r.last.isFinal, isTrue);
    expect(r.last.text, 'Salom');
  });

  test('eou at or below 0.5 is ignored', () {
    final a = TranscriptAssembler();
    final r = a.apply('[{"type":"eou","at":1.2,"p":0.4}]', t0);
    expect(r, isEmpty);
  });

  test('join=true words attach without a space', () {
    final a = TranscriptAssembler();
    final r = a.apply(
      '[{"type":"commit","words":[{"text":"a","start":0,"end":1},{"text":"b","start":1,"end":2,"join":true}]}]',
      t0,
    );
    expect(r.single.text, 'ab');
  });

  test('replace rewrites committed words', () {
    final a = TranscriptAssembler()
      ..apply(
        '[{"type":"commit","words":[{"text":"old","start":0,"end":1}]}]',
        t0,
      );
    final r = a.apply(
      '[{"type":"replace","words":[{"text":"New.","start":0,"end":1}]}]',
      t0,
    );
    expect(r.single.text, 'New.');
  });

  test('finishing marks the update as final', () {
    final a = TranscriptAssembler();
    final r = a.apply(
      '[{"type":"commit","words":[{"text":"x","start":0,"end":1}]}]',
      t0,
      finishing: true,
    );
    expect(r.single.isFinal, isTrue);
  });

  test(
    'empty input yields nothing',
    () => expect(TranscriptAssembler().apply('', t0), isEmpty),
  );
}
