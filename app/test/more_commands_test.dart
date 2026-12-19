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
  late DateTime now;

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(FakeAudio()),
        permissionsProvider.overrideWithValue(FakePermissions()),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        contactsRepositoryProvider.overrideWithValue(
          FakeContactsRepository(const [
            Contact(
              id: '1',
              displayName: 'Inomjon',
              phoneNumber: '+998 90 111',
            ),
          ]),
        ),
        aliasStoreProvider.overrideWithValue(MemoryAliasStore(const [])),
        appLauncherProvider.overrideWithValue(launcher),
        systemControlsProvider.overrideWithValue(FakeSystemControls()),
        voiceProvider.overrideWithValue(FakeVoice()),
        clockProvider.overrideWithValue(() => now),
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
    launcher = FakeAppLauncher();
    now = DateTime(2026, 12, 17, 16, 43);
  });

  test('"6 ga budilnik qo\'y" at 16:43 sets 18:00', () async {
    final c = await start();
    await say(c, "6 ga budilnik qo'y");
    expect(launcher.alarms, [(18, 0)]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.alarmSet);
  });

  test('the same at 20:00 sets 6:00 tomorrow', () async {
    now = DateTime(2026, 12, 17, 20, 0);
    final c = await start();
    await say(c, "6 ga budilnik qo'y");
    expect(launcher.alarms, [(6, 0)]);
    expect(stateOf(c).callPrompt?.messageText, contains('ertaga'));
  });

  test('without a time it asks, then uses the answer', () async {
    final c = await start();
    await say(c, "budilnik qo'y");
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.alarmAsk);
    await say(c, 'yetti yarimga');
    expect(launcher.alarms, [(19, 30)]);
  });

  test('close all apps', () async {
    final c = await start();
    await say(c, 'barcha ilovalarni yop');
    expect(launcher.closed, 1);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.appsClosed);
  });

  test('YouTube search', () async {
    final c = await start();
    await say(c, "youtubedan Sherali Jo'rayevni qo'yib ber");
    expect(launcher.videos, ["Sherali jo'rayev"]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.videoOpened);
  });

  test(
    'Telegram message: confirm, then the chat opens with the text',
    () async {
      final c = await start();
      await say(c, 'Telegramda Inomjonga salom deb yozib yubor');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsConfirm);
      expect(launcher.telegrams, isEmpty);
      await say(c, 'ha');
      expect(launcher.telegrams, [('+998 90 111', 'Salom')]);
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.telegramOpened);
    },
  );
}
