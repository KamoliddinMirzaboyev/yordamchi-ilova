import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:nlu/nlu.dart';

/// Device contacts as the NLU sees them. Needs READ_CONTACTS (checked by the caller).
abstract interface class ContactsRepository {
  Future<List<Contact>> loadAll();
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
            phoneNumber: c.phones.isEmpty ? null : c.phones.first.number,
          ),
    ];
    contacts.sort(
      (a, b) =>
          a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
    );
    return contacts;
  }
}
