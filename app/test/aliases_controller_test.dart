import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/features/aliases/aliases_controller.dart';

import 'fakes.dart';

const akmal = Contact(
  id: '4',
  displayName: 'Akmal Rahimov',
  phoneNumber: '+998901112233',
);
const madina = Contact(id: '3', displayName: 'Madina');

void main() {
  late MemoryAliasStore store;
  late FakeContactsRepository repo;
  late FakePermissions permissions;

  ProviderContainer make() {
    final c = ProviderContainer(
      overrides: [
        aliasStoreProvider.overrideWithValue(store),
        contactsRepositoryProvider.overrideWithValue(repo),
        permissionsProvider.overrideWithValue(permissions),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    store = MemoryAliasStore();
    repo = FakeContactsRepository([akmal, madina]);
    permissions = FakePermissions();
  });

  group('aliases', () {
    test('loads saved aliases', () async {
      store = MemoryAliasStore([const Alias('akam', '4')]);
      final c = make();
      final list = await c.read(aliasesProvider.future);
      expect(list.single.alias, 'akam');
    });

    test('add persists and updates state', () async {
      final c = make();
      await c.read(aliasesProvider.future);
      expect(
        await c.read(aliasesProvider.notifier).add('  akam ', '4'),
        isTrue,
      );
      expect(c.read(aliasesProvider).value!.single.alias, 'akam');
      expect(store.saved.single.contactId, '4');
    });

    test('the same nickname for the same contact is stored once', () async {
      final c = make();
      await c.read(aliasesProvider.future);
      final n = c.read(aliasesProvider.notifier);
      await n.add('akam', '4');
      await n.add('Akam', '4');
      expect(c.read(aliasesProvider).value!.length, 1);
    });

    test(
      'one nickname may point at two contacts (the resolver will ask)',
      () async {
        final c = make();
        await c.read(aliasesProvider.future);
        final n = c.read(aliasesProvider.notifier);
        await n.add('akam', '4');
        await n.add('akam', '3');
        expect(c.read(aliasesProvider).value!.length, 2);
      },
    );

    test('empty or punctuation-only nicknames are rejected', () async {
      final c = make();
      await c.read(aliasesProvider.future);
      final n = c.read(aliasesProvider.notifier);
      expect(await n.add('   ', '4'), isFalse);
      expect(await n.add('?!', '4'), isFalse);
      expect(store.saves, 0);
    });

    test('remove deletes only that pair', () async {
      store = MemoryAliasStore([
        const Alias('akam', '4'),
        const Alias('onam', '3'),
      ]);
      final c = make();
      await c.read(aliasesProvider.future);
      await c.read(aliasesProvider.notifier).remove(const Alias('akam', '4'));
      expect(c.read(aliasesProvider).value!.map((a) => a.alias), ['onam']);
      expect(store.saved.map((a) => a.alias), ['onam']);
    });

    test('a Cyrillic nickname is accepted and kept as typed', () async {
      final c = make();
      await c.read(aliasesProvider.future);
      await c.read(aliasesProvider.notifier).add('акам', '4');
      expect(c.read(aliasesProvider).value!.single.alias, 'акам');
    });

    test('saved aliases feed the resolver', () async {
      final c = make();
      await c.read(aliasesProvider.future);
      await c.read(aliasesProvider.notifier).add('akam', '4');
      final resolver = ContactResolver(
        contacts: [akmal, madina],
        aliases: c.read(aliasesProvider).value!,
      );
      expect(resolver.resolve('akamga').best!.contact, akmal);
    });
  });

  group('contacts', () {
    test('loads contacts when permitted', () async {
      final c = make();
      await c.read(contactsProvider.notifier).load(askPermission: true);
      expect(c.read(contactsProvider).contacts.length, 2);
      expect(c.read(contactsProvider).byId('4'), akmal);
      expect(c.read(contactsProvider).byId('nope'), isNull);
    });

    test(
      'without asking, a missing permission shows no dialog and loads nothing',
      () async {
        permissions = FakePermissions(
          current: PermissionState.denied,
          afterRequest: PermissionState.granted,
        );
        final c = make();
        await c.read(contactsProvider.notifier).load(askPermission: false);
        expect(permissions.requests, 0);
        expect(repo.loads, 0);
        expect(c.read(contactsProvider).granted, isFalse);
      },
    );

    test(
      'asking: the dialog is shown and contacts load after the user agrees',
      () async {
        permissions = FakePermissions(
          current: PermissionState.denied,
          afterRequest: PermissionState.granted,
        );
        final c = make();
        await c.read(contactsProvider.notifier).load(askPermission: true);
        expect(permissions.asked, [AppPermission.contacts]);
        expect(c.read(contactsProvider).contacts, isNotEmpty);
      },
    );

    test("'don't ask again' is reported", () async {
      permissions = FakePermissions(
        current: PermissionState.denied,
        afterRequest: PermissionState.permanentlyDenied,
      );
      final c = make();
      await c.read(contactsProvider.notifier).load(askPermission: true);
      expect(
        c.read(contactsProvider).permission,
        PermissionState.permanentlyDenied,
      );
      expect(c.read(contactsProvider).contacts, isEmpty);
    });

    test('a read failure is reported, not thrown', () async {
      repo.error = StateError('db locked');
      final c = make();
      await c.read(contactsProvider.notifier).load(askPermission: true);
      expect(c.read(contactsProvider).error, contains('db locked'));
    });
  });
}
