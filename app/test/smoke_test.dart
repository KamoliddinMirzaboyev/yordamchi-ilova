import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';

void main() {
  test('app resolves workspace packages', () {
    expect(IntentType.values, contains(IntentType.call));
  });
}
