import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/core/system_controls.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakeSystemControls controls;

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(FakeAudio()),
        permissionsProvider.overrideWithValue(FakePermissions()),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        systemControlsProvider.overrideWithValue(controls),
      ],
    );
    addTearDown(c.dispose);
    c.listen(assistantControllerProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  AssistantState stateOf(ProviderContainer c) =>
      c.read(assistantControllerProvider);

  Future<void> say(ProviderContainer c, String text) async {
    await c.read(assistantControllerProvider.notifier).toggle();
    await pumpEventQueue();
    recognizer.emit(text, isFinal: true, endOfTurn: true);
    await pumpEventQueue();
  }

  setUp(() {
    recognizer = FakeRecognizer();
    controls = FakeSystemControls();
  });

  test('flashlight on and off', () async {
    final c = await start();
    await say(c, 'Fonarni yoq');
    expect(controls.flashes, [true]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.flashOn);
    await say(c, "Fonarni o'chir");
    expect(controls.flashes, [true, false]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.flashOff);
  });

  test('wifi opens its panel', () async {
    final c = await start();
    await say(c, "Wifini o'chir");
    expect(controls.panels, [SystemTarget.wifi]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.panelOpened);
    expect(stateOf(c).callPrompt?.messageText, 'wifi:0');
  });

  test('bluetooth and hotspot open their settings', () async {
    final c = await start();
    await say(c, 'Bluetoothni yoq');
    await say(c, 'Mobil faol nuqtani yoq');
    expect(controls.panels, [SystemTarget.bluetooth, SystemTarget.hotspot]);
  });

  test(
    'with the helper on, hotspot and mobile data are switched and confirmed',
    () async {
      controls.automate = true;
      final c = await start();
      await say(c, 'Mobil tochkani yoq');
      expect(stateOf(c).callPrompt?.messageText, 'hotspot:1:auto');
      await say(c, "Internetni o'chir");
      expect(controls.panels, [SystemTarget.hotspot, SystemTarget.mobileData]);
      expect(controls.panelStates, [true, false]);
      expect(stateOf(c).callPrompt?.messageText, 'mobileData:0:auto');
    },
  );

  test('when the helper could not flip it, "yoqildi" is not said', () async {
    controls
      ..automate = true
      ..automationDone = false;
    final c = await start();
    await say(c, 'Mobil faol nuqtani yoq');
    expect(stateOf(c).callPrompt?.messageText, 'hotspot:1');
  });

  test('lock works when the permission is active', () async {
    final c = await start();
    await say(c, 'Telefonni qulfla');
    expect(controls.locks, 1);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.locked);
  });

  test('lock without the permission opens the activation screen', () async {
    controls.lockResult = LockResult.needsAdmin;
    final c = await start();
    await say(c, 'Telefonni qulfla');
    expect(controls.adminRequests, 1);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.lockNeedsAdmin);
  });

  test('a failing flashlight is reported', () async {
    controls.ok = false;
    final c = await start();
    await say(c, 'Fonarni yoq');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.flashFailed);
  });
}
