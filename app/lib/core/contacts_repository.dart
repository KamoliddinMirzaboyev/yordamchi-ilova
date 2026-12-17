import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:nlu/nlu.dart';

/// Device contacts as the NLU sees them. Needs READ_CONTACTS (checked by the caller).
abstract interface class ContactsRepository {
  Future<List<Contact>> loadAll();
}

/// The number to call: the contact's primary one, else a mobile one, else the first.
/// (A landline or fax listed first must not win over the mobile phone.)
String? bestNumber(List<fc.Phone> phones) {
  if (phones.isEmpty) {
    return null;
  }
  for (final p in phones) {
    if (p.isPrimary ?? false) {
      return p.number;
    }
  }
  for (final p in phones) {
    if (p.label.label == fc.PhoneLabel.mobile) {
      return p.number;
    }
  }
  return phones.first.number;
}

class DeviceContactsRepository implements ContactsRepository {
  @override
  Future<List<Contact>> loadAll() async {
    final raw = await fc.FlutterContacts.getAll(
      properties: {fc.ContactProperty.phone},
    );
    final contacts = <Contact>[
      for (final c in raw)
        if ((c.id ?? '').isNotEmpty && (c.displayName ?? '').trim().isNotEmpty)
          Contact(
            id: c.id!,
            displayName: c.displayName!.trim(),
            phoneNumber: bestNumber(c.phones),
          ),
    ];
    contacts.sort(
      (a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
    );
    return contacts;
  }
}
