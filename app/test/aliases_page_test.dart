import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show FilledButton, TextField;
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/app.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/features/aliases/aliases_page.dart';

import 'fakes.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    List<Alias> aliases = const [],
    PermissionState perm = PermissionState.granted,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          aliasStoreProvider.overrideWithValue(MemoryAliasStore(aliases)),
          contactsRepositoryProvider.overrideWithValue(
            FakeContactsRepository(const [
              Contact(id: '4', displayName: 'Akmal Rahimov'),
            ]),
          ),
          permissionsProvider.overrideWithValue(FakePermissions(current: perm)),
        ],
        child: const YordamchiApp(home: AliasesPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('empty state explains what nicknames are', (tester) async {
    await pump(tester);
    expect(find.text("Taxalluslar hali yo'q"), findsOneWidget);
  });

  testWidgets('shows the nickname and the contact name', (tester) async {
    await pump(tester, aliases: [const Alias('akam', '4')]);
    expect(find.text('akam'), findsOneWidget);
    expect(find.text('Akmal Rahimov'), findsOneWidget);
  });

  testWidgets('without contacts permission the contact name is not shown', (
    tester,
  ) async {
    await pump(
      tester,
      aliases: [const Alias('akam', '4')],
      perm: PermissionState.denied,
    );
    expect(find.text('Akmal Rahimov'), findsNothing);
    expect(find.text('Kontaktlarga ruxsat berilmagan'), findsOneWidget);
  });

  testWidgets('a nickname whose contact was deleted is flagged', (
    tester,
  ) async {
    await pump(tester, aliases: [const Alias('akam', '999')]);
    expect(find.text('Kontakt topilmadi'), findsOneWidget);
  });

  testWidgets('the delete button removes the nickname', (tester) async {
    await pump(tester, aliases: [const Alias('akam', '4')]);
    await tester.tap(find.byTooltip("O'chirish"));
    await tester.pumpAndSettle();
    expect(find.text('akam'), findsNothing);
    expect(find.text("Taxalluslar hali yo'q"), findsOneWidget);
  });

  testWidgets('add flow: type a nickname, pick a contact, save', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text("Taxallus qo'shish"));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'akam');
    await tester.tap(find.text('Akmal Rahimov'));
    await tester.pump();
    await tester.tap(find.text('Saqlash'));
    await tester.pumpAndSettle();
    expect(find.text('akam'), findsOneWidget);
  });

  testWidgets('save stays disabled until both nickname and contact are set', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text("Taxallus qo'shish"));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Saqlash');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(find.byType(TextField).first, 'akam');
    await tester.pump();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
  });
}
