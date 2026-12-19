import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Size, Text;
import 'package:yordamchi/app.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/core/settings_store.dart';
import 'package:yordamchi/features/assistant/assistant_page.dart';
import 'package:yordamchi/features/onboarding/onboarding_page.dart';
import 'package:yordamchi/features/settings/settings_controller.dart';

import 'fakes.dart';

void main() {
  late FakePermissions permissions;
  late FakeBridge bridge;
  late FakeSystemControls controls;
  late FakeMessageReader reader;
  late MemorySettingsStore store;

  Future<ProviderContainer> show(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 4000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final container = ProviderContainer(
      overrides: [
        permissionsProvider.overrideWithValue(permissions),
        backgroundBridgeProvider.overrideWithValue(bridge),
        systemControlsProvider.overrideWithValue(controls),
        messageReaderProvider.overrideWithValue(reader),
        settingsStoreProvider.overrideWithValue(store),
        recognizerProvider.overrideWithValue(FakeRecognizer()),
        audioSourceProvider.overrideWithValue(FakeAudio()),
        voiceProvider.overrideWithValue(FakeVoice()),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const YordamchiApp(home: LaunchGate(home: AssistantPage())),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  setUp(() {
    permissions = FakePermissions(current: PermissionState.denied);
    bridge = FakeBridge()..overlayAllowed = false;
    controls = FakeSystemControls()..adminActive = false;
    reader = FakeMessageReader()..enabled = false;
    store = MemorySettingsStore(const AppSettings(introDone: true));
  });

  testWidgets('the first launch shows the permission screen', (tester) async {
    await show(tester);
    expect(find.text('Hammasiga ruxsat berish'), findsOneWidget);
    expect(find.text('Mikrofon'), findsOneWidget);
    expect(find.text('Telefonni qulflash'), findsOneWidget);
  });

  testWidgets(
    '"grant all" asks for the runtime permissions and the special screens',
    (tester) async {
      await show(tester);
      await tester.tap(find.text('Hammasiga ruxsat berish'));
      for (var i = 0; i < 14; i++) {
        await tester.pump(
          const Duration(seconds: 1),
        ); // the waits between the steps
      }
      expect(
        permissions.asked,
        containsAll([
          AppPermission.microphone,
          AppPermission.contacts,
          AppPermission.phone,
          AppPermission.sms,
          AppPermission.notifications,
        ]),
      );
      expect(bridge.overlaySettingsOpened, 1);
      expect(bridge.batteryRequests, 1);
      expect(reader.settingsOpened, 1);
      expect(controls.adminRequests, 1);
    },
  );

  testWidgets('finishing opens the assistant and is remembered', (
    tester,
  ) async {
    final c = await show(tester);
    await tester.tap(find.text('Keyinroq'));
    await tester.pumpAndSettle();
    expect(c.read(settingsProvider).value?.onboardingDone, isTrue);
    expect(find.byType(AssistantPage), findsOneWidget);
    expect(find.byType(Text), findsWidgets);
  });

  testWidgets('it is not shown again once done', (tester) async {
    store = MemorySettingsStore(
      const AppSettings(introDone: true, onboardingDone: true),
    );
    await show(tester);
    expect(find.text('Hammasiga ruxsat berish'), findsNothing);
    expect(find.byType(AssistantPage), findsOneWidget);
  });

  testWidgets('a brand-new install starts with the intro tour', (tester) async {
    store = MemorySettingsStore();
    final c = await show(tester);
    expect(find.text('Koma Asistga salom'), findsOneWidget);
    await tester.tap(find.text('Keyingi'));
    await tester.pumpAndSettle();
    expect(find.text('«Hey Jimi» deng'), findsOneWidget);
    await tester.tap(find.text("O'tkazib yuborish"));
    await tester.pumpAndSettle();
    expect(c.read(settingsProvider).value?.introDone, isTrue);
    expect(find.text('Hammasiga ruxsat berish'), findsOneWidget);
  });
}
