import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:flutter_test/flutter_test.dart';
import 'package:yordamchi/core/contacts_repository.dart';

fc.Phone phone(
  String n, {
  fc.PhoneLabel label = fc.PhoneLabel.mobile,
  bool? primary,
}) => fc.Phone(number: n, label: fc.Label(label), isPrimary: primary);

void main() {
  test('no numbers', () => expect(bestNumber([]), isNull));

  test('a mobile number beats a landline listed first', () {
    expect(
      bestNumber([phone('111', label: fc.PhoneLabel.home), phone('222')]),
      '222',
    );
  });

  test('the primary number wins over everything', () {
    expect(
      bestNumber([
        phone('111'),
        phone('222', label: fc.PhoneLabel.work, primary: true),
      ]),
      '222',
    );
  });

  test('without any hint the first number is used', () {
    expect(
      bestNumber([
        phone('111', label: fc.PhoneLabel.home),
        phone('222', label: fc.PhoneLabel.work),
      ]),
      '111',
    );
  });
}
