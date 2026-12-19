import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size, SwitchListTile;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yordamchi/app.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/core/settings_store.dart';
import 'package:yordamchi/features/settings/settings_controller.dart';
import 'package:yordamchi/features/settings/settings_page.dart';

import 'fakes.dart';

void main() {
  group('AppSettings', () {
    test('defaults', () {
      const s = AppSettings();
      expect(
        (s.asrLanguage, s.autoStopOnEndOfTurn, s.showDebugInfo),
        ('uz-Cyrl', true, true),
      );
    });

    test('json round trip', () {
      const s = AppSettings(
        asrLanguage: 'uz-Latn',
        autoStopOnEndOfTurn: false,
        showDebugInfo: false,
      );
      expect(
        AppSettings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>,
        ),
        s,
      );
    });

    test('unknown language falls back to the default', () {
      expect(
        AppSettings.fromJson({'asrLanguage': 'xx-YY'}).asrLanguage,
        'uz-Cyrl',
      );
    });

    test('wrong types fall back to the defaults', () {
      final s = AppSettings.fromJson({
        'autoStopOnEndOfTurn': 'yes',
        'showDebugInfo': 3,
      });
      expect(s, const AppSettings());
    });

    test('copyWith changes only what is given', () {
      expect(
        const AppSettings().copyWith(showDebugInfo: false).autoStopOnEndOfTurn,
        isTrue,
      );
    });
  });

  group('SharedPrefsSettingsStore', () {
    test('returns defaults when nothing is saved', () async {
      SharedPreferences.setMockInitialValues({});
      expect(
        await SharedPrefsSettingsStore().load(),
        SharedPrefsSettingsStore.firstRun,
      );
    });

    test('saves and loads', () async {
      SharedPreferences.setMockInitialValues({});
      final store = SharedPrefsSettingsStore();
      await store.save(
        const AppSettings(asrLanguage: 'uz-Latn', showDebugInfo: false),
      );
      final loaded = await store.load();
      expect(loaded.asrLanguage, 'uz-Latn');
      expect(loaded.showDebugInfo, isFalse);
    });

    test('a corrupted value does not crash', () async {
      SharedPreferences.setMockInitialValues({'settings_v1': '{not json'});
      expect(
        await SharedPrefsSettingsStore().load(),
        SharedPrefsSettingsStore.firstRun,
      );
    });
  });

  group('SettingsController', () {
    test('change updates state and persists', () async {
      final store = MemorySettingsStore();
      final c = ProviderContainer(
        overrides: [settingsStoreProvider.overrideWithValue(store)],
      );
      addTearDown(c.dispose);
      await c.read(settingsProvider.future);
      await c
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(asrLanguage: 'uz-Latn'));
      expect(c.read(settingsProvider).value!.asrLanguage, 'uz-Latn');
      expect(store.current.asrLanguage, 'uz-Latn');
    });
  });

  group('SettingsPage', () {
    late MemorySettingsStore store;
    late FakePermissions permissions;
    late FakeBridge bridge;

    Future<void> pump(WidgetTester tester) async {
      // A tall screen: the whole settings list is built at once (it is a lazy ListView).
      tester.view.physicalSize = const Size(1000, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsStoreProvider.overrideWithValue(store),
            permissionsProvider.overrideWithValue(permissions),
            backgroundBridgeProvider.overrideWithValue(bridge),
          ],
          child: const YordamchiApp(home: SettingsPage()),
        ),
      );
      await tester.pumpAndSettle();
    }

    setUp(() {
      store = MemorySettingsStore();
      permissions = FakePermissions();
      bridge = FakeBridge();
    });

    testWidgets('shows the saved language as selected', (tester) async {
      store = MemorySettingsStore(const AppSettings(asrLanguage: 'uz-Latn'));
      await pump(tester);
      expect(find.text('Lotin'), findsOneWidget);
      expect(find.text('Kirill (tavsiya etiladi)'), findsOneWidget);
    });

    testWidgets('choosing a language saves it', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Lotin'));
      await tester.pumpAndSettle();
      expect(store.current.asrLanguage, 'uz-Latn');
    });

    testWidgets('the auto-stop switch saves', (tester) async {
      await pump(tester);
      await tester.tap(
        find.widgetWithText(SwitchListTile, "Gap tugaganda o'zi to'xtasin"),
      );
      await tester.pumpAndSettle();
      expect(store.current.autoStopOnEndOfTurn, isFalse);
    });

    testWidgets('the debug switch saves', (tester) async {
      await pump(tester);
      await tester.tap(
        find.widgetWithText(SwitchListTile, "Texnik ma'lumotlar"),
      );
      await tester.pumpAndSettle();
      expect(store.current.showDebugInfo, isFalse);
    });

    testWidgets(
      'the background switch turns the mode on and starts the service',
      (tester) async {
        await pump(tester);
        await tester.tap(
          find.widgetWithText(
            SwitchListTile,
            "Ilova yopiq bo'lganda ham ishlasin",
          ),
        );
        await tester.pumpAndSettle();
        expect(store.current.backgroundEnabled, isTrue);
        expect(bridge.starts, 1);
      },
    );

    testWidgets('a refused microphone leaves the mode off and explains why', (
      tester,
    ) async {
      permissions = FakePermissions(current: PermissionState.denied);
      await pump(tester);
      await tester.tap(
        find.widgetWithText(
          SwitchListTile,
          "Ilova yopiq bo'lganda ham ishlasin",
        ),
      );
      await tester.pumpAndSettle();
      expect(store.current.backgroundEnabled, isFalse);
      expect(bridge.starts, 0);
      expect(
        find.text('Fonda ishlash uchun mikrofon ruxsati kerak.'),
        findsOneWidget,
      );
    });

    testWidgets('the overlay tile shows its state and opens the system page', (
      tester,
    ) async {
      bridge.overlayAllowed = false;
      await pump(tester);
      expect(find.text("O'chiq. Ochish uchun bosing"), findsOneWidget);
      await tester.tap(find.text("Boshqa ilovalar ustida ko'rsatish"));
      await tester.pumpAndSettle();
      expect(bridge.overlaySettingsOpened, 1);
    });

    testWidgets('the battery tile opens the system list', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Batareya tejash rejimi'));
      await tester.pumpAndSettle();
      expect(bridge.batteryOpened, 1);
    });

    testWidgets('a granted permission shows no button', (tester) async {
      await pump(tester);
      expect(find.text('Berilgan'), findsNWidgets(4));
    });

    testWidgets('a denied permission can be requested from here', (
      tester,
    ) async {
      permissions = FakePermissions(
        current: PermissionState.denied,
        afterRequest: PermissionState.granted,
      );
      await pump(tester);
      await tester.tap(find.text('Ruxsat berish').first);
      await tester.pumpAndSettle();
      expect(permissions.asked, contains(AppPermission.microphone));
    });

    testWidgets("a 'don't ask again' permission opens system Settings", (
      tester,
    ) async {
      permissions = FakePermissions(current: PermissionState.permanentlyDenied);
      await pump(tester);
      await tester.tap(find.text('Sozlamalarni ochish').first);
      await tester.pumpAndSettle();
      expect(permissions.settingsOpened, 1);
      expect(permissions.requests, 0);
    });
  });
}
