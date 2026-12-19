import 'package:material_ui/material_ui.dart' show Switch;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yordamchi/app.dart';
import 'package:yordamchi/core/desktop/desktop_overlay.dart';
import 'package:yordamchi/core/desktop/overlay_window.dart';
import 'package:yordamchi/core/background_bridge.dart' show OverlayMode;
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/core/settings_store.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_page.dart';
import 'package:yordamchi/features/background/background_coordinator.dart';

import 'fakes.dart';

class FakeOverlayWindow implements OverlayWindow {
  int shown = 0;
  int hidden = 0;

  @override
  Stream<bool> get focusChanges => const Stream.empty();

  @override
  Future<bool> isInFront() async => true;

  @override
  Future<void> showCard() async => shown++;

  @override
  Future<void> hideCard() async => hidden++;
}

/// Lets the fakes' futures run (testWidgets does not advance real async work by itself).
Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(() => pumpEventQueue());
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('the switch on a laptop turns listening off and on', (
    tester,
  ) async {
    final settings = MemorySettingsStore(
      const AppSettings(backgroundEnabled: true),
    );
    final audio = FakeAudio();
    final c = ProviderContainer(
      overrides: [
        hostPlatformProvider.overrideWithValue(HostPlatform.linux),
        recognizerProvider.overrideWithValue(FakeRecognizer()),
        audioSourceProvider.overrideWithValue(audio),
        settingsStoreProvider.overrideWithValue(settings),
        permissionsProvider.overrideWithValue(FakePermissions()),
        voiceProvider.overrideWithValue(FakeVoice()),
      ],
    );
    addTearDown(c.dispose);
    c.read(backgroundCoordinatorProvider);
    c.read(assistantControllerProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: const YordamchiApp(home: AssistantPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      audio.startCalls,
      1,
      reason: 'listening for "Hey Jimi" from the start',
    );
    final sw = find.byKey(const ValueKey('listening-switch'));
    expect(tester.widget<Switch>(sw).value, isTrue);

    await tester.tap(sw);
    await settle(tester);
    expect(settings.current.backgroundEnabled, isFalse);
    expect(audio.stopCalls, 1, reason: 'the microphone is released');

    await tester.tap(sw);
    await settle(tester);
    expect(settings.current.backgroundEnabled, isTrue);
    expect(audio.startCalls, 2);
  });

  test(
    'the card shows at once, stays a moment, then the window goes back',
    () async {
      final window = FakeOverlayWindow();
      final overlay = DesktopOverlay(
        window: window,
        linger: const Duration(milliseconds: 20),
      );
      addTearDown(overlay.dispose);
      expect(overlay.mainWindowVisible, isTrue);
      await overlay.show(
        const OverlayCard(
          status: 'Tinglayapman',
          text: '',
          mode: OverlayMode.listening,
        ),
      );
      expect(window.shown, 1);
      expect(overlay.mainWindowVisible, isFalse);
      await overlay.show(
        const OverlayCard(
          status: 'Wi-Fi yoqildi.',
          text: 'Wifini yoq',
          mode: OverlayMode.result,
        ),
      );
      expect(window.shown, 1, reason: 'the same card is updated, not reopened');
      overlay.hideSoon();
      expect(window.hidden, 0);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(window.hidden, 1);
      expect(overlay.card.value, isNull);
    },
  );
}
