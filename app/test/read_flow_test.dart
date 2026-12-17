import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/message_reader.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakeMessageReader reader;

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(FakeAudio()),
        permissionsProvider.overrideWithValue(FakePermissions()),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        messageReaderProvider.overrideWithValue(reader),
        appLauncherProvider.overrideWithValue(
          FakeAppLauncher(const [
            AppInfo(label: 'Telegram', packageName: 'org.telegram.messenger'),
          ]),
        ),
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
    reader = FakeMessageReader(const [
      IncomingMessage(
        packageName: 'org.telegram.messenger',
        appLabel: 'Telegram',
        sender: 'Anvar',
        text: 'Qayerdasan?',
        timeMs: 3,
      ),
      IncomingMessage(
        packageName: 'com.samsung.android.messaging',
        appLabel: 'Xabarlar',
        sender: 'Bank',
        text: 'Kod 1234',
        timeMs: 2,
        isSms: true,
      ),
      IncomingMessage(
        packageName: 'org.telegram.messenger',
        appLabel: 'Telegram',
        sender: 'Dilshod',
        text: 'Salom',
        timeMs: 1,
      ),
    ]);
  });

  test('latest sms', () async {
    final s = await say(await start(), "Oxirgi sms habarni o'qi");
    expect(s.callPrompt?.kind, CallPromptKind.messagesRead);
    expect(s.callPrompt?.messageText, 'Bank: Kod 1234');
  });

  test('latest from telegram', () async {
    final s = await say(await start(), "Telegramdan kelgan habarni o'qi");
    expect(s.callPrompt?.messageText, 'Anvar: Qayerdasan?');
  });

  test('plural reads up to three', () async {
    final s = await say(await start(), "Telegramdagi xabarlarni o'qi");
    expect(s.callPrompt?.messageText, 'Anvar: Qayerdasan?\nDilshod: Salom');
  });

  test('without access it opens the settings and says why', () async {
    reader.enabled = false;
    final s = await say(await start(), "Xabarni o'qi");
    expect(s.callPrompt?.kind, CallPromptKind.needsListener);
    expect(reader.settingsOpened, 1);
  });

  test('nothing from that source', () async {
    reader.messages = const [];
    final s = await say(await start(), "Oxirgi sms ni o'qi");
    expect(s.callPrompt?.kind, CallPromptKind.noMessages);
  });
}
