import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nlu/nlu.dart';

import '../../core/permissions.dart';
import '../../core/providers.dart';

/// User-defined nicknames, persisted by the [AliasStore].
final aliasesProvider = AsyncNotifierProvider<AliasesController, List<Alias>>(
  AliasesController.new,
);

class AliasesController extends AsyncNotifier<List<Alias>> {
  @override
  Future<List<Alias>> build() => ref.read(aliasStoreProvider).load();

  /// Adds a nickname. The same nickname + contact pair is stored once.
  /// Returns false when [alias] has no letters (nothing is saved).
  Future<bool> add(String alias, String contactId) async {
    final clean = alias.trim();
    if (normalize(clean).isEmpty) {
      return false;
    }
    final current = [...(state.value ?? const <Alias>[])];
    final key = normalize(clean);
    current.removeWhere(
      (a) => normalize(a.alias) == key && a.contactId == contactId,
    );
    current.add(Alias(clean, contactId));
    await _save(current);
    return true;
  }

  Future<void> remove(Alias alias) async {
    final current = [...(state.value ?? const <Alias>[])]
      ..removeWhere(
        (a) => a.alias == alias.alias && a.contactId == alias.contactId,
      );
    await _save(current);
  }

  Future<void> _save(List<Alias> aliases) async {
    await ref.read(aliasStoreProvider).save(aliases);
    state = AsyncData(aliases);
  }
}

class ContactsState {
  const ContactsState({
    this.permission,
    this.contacts = const [],
    this.loading = false,
    this.error,
  });

  /// Null until the permission was checked once.
  final PermissionState? permission;
  final List<Contact> contacts;
  final bool loading;
  final String? error;

  bool get granted => permission == PermissionState.granted;

  Contact? byId(String id) {
    for (final c in contacts) {
      if (c.id == id) {
        return c;
      }
    }
    return null;
  }
}

final contactsProvider = NotifierProvider<ContactsController, ContactsState>(
  ContactsController.new,
);

class ContactsController extends Notifier<ContactsState> {
  @override
  ContactsState build() => const ContactsState();

  /// Loads contacts. With [askPermission] false it never shows the system dialog
  /// (used to merely display names of saved nicknames).
  Future<void> load({required bool askPermission}) async {
    final permissions = ref.read(permissionsProvider);
    var permission = await permissions.status(AppPermission.contacts);
    if (permission != PermissionState.granted && askPermission) {
      permission = await permissions.request(AppPermission.contacts);
    }
    if (permission != PermissionState.granted) {
      state = ContactsState(permission: permission);
      return;
    }
    state = ContactsState(
      permission: permission,
      contacts: state.contacts,
      loading: true,
    );
    try {
      final contacts = await ref.read(contactsRepositoryProvider).loadAll();
      state = ContactsState(permission: permission, contacts: contacts);
    } on Object catch (e) {
      state = ContactsState(permission: permission, error: e.toString());
    }
  }

  Future<void> openSettings() => ref.read(permissionsProvider).openSettings();
}
