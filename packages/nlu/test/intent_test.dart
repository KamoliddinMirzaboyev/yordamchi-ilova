import 'package:nlu/nlu.dart';
import 'package:test/test.dart';

void main() {
  test('Intent keeps its fields', () {
    const intent = Intent(IntentType.call, contactQuery: 'aka');
    expect(intent.type, IntentType.call);
    expect(intent.contactQuery, 'aka');
  });
}
