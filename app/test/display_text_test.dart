import 'package:flutter_test/flutter_test.dart';
import 'package:yordamchi/features/assistant/intent_labels.dart';

void main() {
  test('Cyrillic is shown as capitalized Uzbek Latin', () {
    expect(displayText('акамга телефон қил'), 'Akamga telefon qil');
  });

  test('Latin text only gets a capital', () {
    expect(displayText('hey jimi'), 'Hey jimi');
    expect(displayText(''), '');
  });

  test('a long text keeps its newest words', () {
    final long = List.filled(40, 'soz').join(' ');
    final tail = tailText(long, max: 30);
    expect(tail.startsWith('…'), isTrue);
    expect(tail.length, lessThanOrEqualTo(31));
    expect(tail.endsWith('soz'), isTrue);
    expect(tailText('qisqa'), 'qisqa');
  });
}
