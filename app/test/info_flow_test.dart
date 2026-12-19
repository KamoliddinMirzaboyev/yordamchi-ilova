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
  late FakeOnlineInfo online;
  late FakeDialer dialer;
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
        onlineInfoProvider.overrideWithValue(online),
        dialerProvider.overrideWithValue(dialer),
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
    online = FakeOnlineInfo();
    dialer = FakeDialer();
    now = DateTime(2026, 12, 19, 13, 0);
  });

  test('weather today and tomorrow, for the chosen city', () async {
    final c = await start();
    await say(c, 'ob havo qanday');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.weatherIs);
    expect(stateOf(c).callPrompt?.messageText, contains('Toshkent'));
    expect(online.askedDay, 0);
    await say(c, "ertaga ob havo qanday bo'ladi");
    expect(online.askedDay, 1);
  });

  test('offline weather says so', () async {
    online.offline = true;
    final c = await start();
    await say(c, 'ob havo qanday');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.noInternet);
  });

  test('currency: 23 u 4 dollar', () async {
    final c = await start();
    await say(c, "23 u 4 dollar so'mda qancha");
    final prompt = stateOf(c).callPrompt!;
    expect(prompt.kind, CallPromptKind.currencyIs);
    // 23.4 * 12150 = 284 310
    expect(prompt.messageText, contains('284 310'));
  });

  test('currency the other way', () async {
    final c = await start();
    await say(c, "1 000 000 so'm dollarda qancha");
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.currencyIs);
    expect(stateOf(c).callPrompt?.messageText, contains('82,3'));
  });

  test('next prayer after 13:00 is Asr', () async {
    final c = await start();
    await say(c, 'keyingi namoz qachon');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.prayerIs);
    expect(stateOf(c).callPrompt?.messageText, contains('Asr'));
  });

  test('a named prayer', () async {
    final c = await start();
    await say(c, 'shom namozi qachon');
    expect(stateOf(c).callPrompt?.messageText, contains('Shom'));
  });

  test('reminder at 8 sets the next 8:00 / 20:00', () async {
    final c = await start();
    await say(c, 'bugun soat 8 da dars qilishim kerak');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.reminderSet);
    expect(launcher.reminders.single.$1, DateTime(2026, 12, 19, 20, 0));
    expect(launcher.reminders.single.$2.toLowerCase(), contains('dars'));
  });

  test('reminder tomorrow', () async {
    final c = await start();
    await say(c, 'ertaga soat 9 da uchrashuv kerak');
    expect(launcher.reminders.single.$1.day, 20);
  });

  test('screenshot', () async {
    final c = await start();
    await say(c, "skrinshot olib qo'y");
    await Future<void>.delayed(
      const Duration(milliseconds: 800),
    ); // the card goes first
    await pumpEventQueue();
    expect(launcher.screenshots, 1);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.screenshotDone);
  });

  test('dictated number is confirmed, then dialled', () async {
    final c = await start();
    await say(
      c,
      "sakson sakkizli to'qqiz yuz ellik yetti oltmish olti yetmish bir raqamga telefon qil",
    );
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
    expect(
      stateOf(c).callPrompt?.candidates.single.contact.phoneNumber,
      '+998889576671',
    );
    await say(c, 'ha');
    expect(dialer.calls, ['+998889576671']);
  });

  test('silent mode on, off, and vibrate-until-access', () async {
    final c = await start();
    await say(c, "telefonni ovozsiz rejimga o'tkaz");
    expect(launcher.silentCalls, [true]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.silentOn);
    await say(c, 'telefonni bezzvukdan chiqar');
    expect(launcher.silentCalls, [true, false]);
    launcher.silentResult = 'vibrate';
    await say(c, 'telefonni bezzvuk qil');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.silentVibrate);
    expect(launcher.policyOpened, 1);
  });

  test('a short number is dialled as said', () async {
    final c = await start();
    await say(c, "0611 ga qo'ng'iroq qil");
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
    await say(c, 'ha');
    expect(dialer.calls, ['0611']);
  });

  test('88 lik number', () async {
    final c = await start();
    await say(c, "88 lik 773 32 12 ga qo'ng'iroq qil");
    await say(c, 'ha');
    expect(dialer.calls, ['+998887733212']);
  });

  test('silent mode on, off, and vibrate-until-access', () async {
    final c = await start();
    await say(c, "telefonni ovozsiz rejimga o'tkaz");
    expect(launcher.silentCalls, [true]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.silentOn);
    await say(c, 'telefonni bezzvukdan chiqar');
    expect(launcher.silentCalls, [true, false]);
    launcher.silentResult = 'vibrate';
    await say(c, 'telefonni bezzvuk qil');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.silentVibrate);
    expect(launcher.policyOpened, 1);
  });

  test('a short number is dialled as said', () async {
    final c = await start();
    await say(c, "0611 ga qo'ng'iroq qil");
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
    await say(c, 'ha');
    expect(dialer.calls, ['0611']);
  });

  test('88 lik number', () async {
    final c = await start();
    await say(c, "88 lik 773 32 12 ga qo'ng'iroq qil");
    await say(c, 'ha');
    expect(dialer.calls, ['+998887733212']);
  });
}
