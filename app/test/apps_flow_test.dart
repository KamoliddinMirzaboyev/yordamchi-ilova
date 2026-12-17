import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakeAppLauncher launcher;

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(FakeAudio()),
        permissionsProvider.overrideWithValue(FakePermissions()),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        appLauncherProvider.overrideWithValue(launcher),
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
    if (stateOf(c).phase == AssistantPhase.ready) {
      await c.read(assistantControllerProvider.notifier).toggle();
      await pumpEventQueue();
    }
    recognizer.emit(text, isFinal: true, endOfTurn: true);
    await pumpEventQueue();
  }

  setUp(() {
    recognizer = FakeRecognizer();
    launcher = FakeAppLauncher(const [
      AppInfo(label: 'Telegram', packageName: 'org.telegram.messenger'),
      AppInfo(label: 'Settings', packageName: 'com.android.settings'),
    ]);
  });

  test('"Telegramni och" opens Telegram', () async {
    final c = await start();
    await say(c, 'Telegramni och');
    expect(launcher.opened, ['org.telegram.messenger']);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.appOpened);
    expect(stateOf(c).callPrompt?.messageText, 'Telegram');
  });

  test('Cyrillic speech: "Созламаларни оч"', () async {
    final c = await start();
    await say(c, 'Созламаларни оч');
    expect(launcher.opened, ['com.android.settings']);
  });

  test('an unknown app is reported, nothing is opened', () async {
    final c = await start();
    await say(c, 'Zebrani och');
    expect(launcher.opened, isEmpty);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.appNotFound);
  });

  test('"och" alone asks which app, then opens it', () async {
    final c = await start();
    await say(c, 'och');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.appAsk);
    await say(c, 'Telegram');
    expect(launcher.opened, ['org.telegram.messenger']);
  });

  test('a launcher failure is reported', () async {
    launcher.result = false;
    final c = await start();
    await say(c, 'Telegramni och');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.appFailed);
  });

  test('"rasmga ol" opens the camera for a photo', () async {
    final c = await start();
    await say(c, 'rasmga ol');
    expect(launcher.cameras, [false]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.cameraPhoto);
  });

  test('"videoga ol" opens the camera for a video', () async {
    final c = await start();
    await say(c, 'videoga ol');
    expect(launcher.cameras, [true]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.cameraVideo);
  });
}
