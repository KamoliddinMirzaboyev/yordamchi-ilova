import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakeVoice voice;

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(FakeAudio()),
        permissionsProvider.overrideWithValue(FakePermissions()),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        voiceProvider.overrideWithValue(voice),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 17, 15, 42)),
      ],
    );
    addTearDown(c.dispose);
    c.listen(assistantControllerProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  Future<AssistantState> say(ProviderContainer c, String text) async {
    await c.read(assistantControllerProvider.notifier).toggle();
    await pumpEventQueue();
    recognizer.emit(text, isFinal: true, endOfTurn: true);
    await pumpEventQueue();
    return c.read(assistantControllerProvider);
  }

  setUp(() {
    recognizer = FakeRecognizer();
    voice = FakeVoice();
  });

  test('"Soat nechi" shows and speaks the time', () async {
    final s = await say(await start(), "Soat nechi bo'ldi");
    expect(s.callPrompt?.kind, CallPromptKind.timeIs);
    expect(s.callPrompt?.messageText, 'Soat 16 ga 18 daqiqa qoldi');
    expect(voice.spoken, ["Soat o'n oltiga o'n sakkiz daqiqa qoldi."]);
  });

  test('"Bugun sana qaysi" shows and speaks the date', () async {
    final s = await say(await start(), 'Bugun sana qaysi');
    expect(s.callPrompt?.kind, CallPromptKind.dateIs);
    expect(s.callPrompt?.messageText, 'Payshanba, 17-dekabr, 2026-yil');
    expect(voice.spoken.single, contains("o'n yettinchi dekabr"));
  });
}
