import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/app_features.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakePermissions permissions;
  late FakeSmsSender sms;
  late FakeDialer dialer;
  late List<Contact> contacts;
  AppFeatures features = AppFeatures.full;

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(FakeAudio()),
        permissionsProvider.overrideWithValue(permissions),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        contactsRepositoryProvider.overrideWithValue(
          FakeContactsRepository(contacts),
        ),
        aliasStoreProvider.overrideWithValue(MemoryAliasStore(const [])),
        dialerProvider.overrideWithValue(dialer),
        smsSenderProvider.overrideWithValue(sms),
        featuresProvider.overrideWith((ref) => features),
      ],
    );
    addTearDown(c.dispose);
    c.listen(assistantControllerProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  AssistantState stateOf(ProviderContainer c) =>
      c.read(assistantControllerProvider);
  AssistantController ctl(ProviderContainer c) =>
      c.read(assistantControllerProvider.notifier);

  Future<void> say(ProviderContainer c, String text) async {
    if (stateOf(c).phase == AssistantPhase.ready) {
      await ctl(c).toggle();
      await pumpEventQueue();
    }
    recognizer.emit(text, isFinal: true, endOfTurn: true);
    await pumpEventQueue();
  }

  setUp(() {
    recognizer = FakeRecognizer();
    permissions = FakePermissions();
    sms = FakeSmsSender();
    dialer = FakeDialer();
    contacts = const [
      Contact(id: '1', displayName: 'Muhammadjon Aka', phoneNumber: '+998901'),
      Contact(id: '2', displayName: 'Muhammadjon Ish', phoneNumber: '+998902'),
      Contact(id: '3', displayName: 'Muhammadjon Uy', phoneNumber: '+998903'),
      Contact(id: '4', displayName: 'Bahrom', phoneNumber: '+998904'),
    ];
  });

  test('everything in one sentence: confirm, then send', () async {
    final c = await start();
    await say(c, 'Bahromga ketyapman deb sms yoz');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsConfirm);
    expect(stateOf(c).callPrompt?.messageText, 'Ketyapman');
    expect(sms.sent, isEmpty, reason: 'never send before the user agrees');
    await say(c, 'ha');
    expect(sms.sent, [('+998904', 'Ketyapman')]);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsSent);
  });

  test('"yoq" at the confirmation sends nothing', () async {
    final c = await start();
    await say(c, 'Bahromga ketyapman deb sms yoz');
    await say(c, "yo'q");
    expect(sms.sent, isEmpty);
    expect(stateOf(c).callPrompt, isNull);
  });

  test('"sms yoz" asks who, then what, then confirms', () async {
    final c = await start();
    await say(c, 'sms yoz');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsAskContact);
    await say(c, 'Bahromga');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsAskBody);
    await say(c, 'ketyapman deb yoz');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsConfirm);
    expect(stateOf(c).callPrompt?.messageText, 'Ketyapman');
    await say(c, 'ha');
    expect(sms.sent, [('+998904', 'Ketyapman')]);
  });

  test(
    'a name with several matches shows a list; "ikkinchisi" picks',
    () async {
      final c = await start();
      await say(c, 'Muhammadjonga ketyapman deb sms yoz');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsChoose);
      expect(stateOf(c).callPrompt?.candidates.length, 3);
      await say(c, 'ikkinchisi');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsConfirm);
      expect(stateOf(c).callPrompt?.first?.contact.id, '2');
      await say(c, 'ha');
      expect(sms.sent.single.$1, '+998902');
    },
  );

  test('the same list works for calls', () async {
    final c = await start();
    await say(c, 'Muhammadjonga telefon qil');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.choose);
    await say(c, '3'); // picking from the list is the confirmation
    expect(dialer.calls, ['+998903']);
  });

  test('a number outside the list asks again', () async {
    final c = await start();
    await say(c, 'Muhammadjonga telefon qil');
    await say(c, '5');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.choose);
    expect(dialer.calls, isEmpty);
  });

  test('without the SMS permission nothing is sent', () async {
    permissions.fixed[AppPermission.sms] = PermissionState.denied;
    final c = await start();
    await say(c, 'Bahromga ketyapman deb sms yoz');
    await say(c, 'ha');
    expect(sms.sent, isEmpty);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.needsSms);
  });

  test('a failed send is reported', () async {
    sms.result = false;
    final c = await start();
    await say(c, 'Bahromga ketyapman deb sms yoz');
    await say(c, 'ha');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsFailed);
  });

  test('the Yes button sends too', () async {
    final c = await start();
    await say(c, 'Bahromga ketyapman deb sms yoz');
    await ctl(c).confirmCall();
    expect(sms.sent.length, 1);
  });

  test('"call" with no name asks who', () async {
    final c = await start();
    await say(c, 'telefon qil');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.noQuery);
    await say(c, 'Bahrom');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
  });

  test(
    'Play build: the SMS app opens with the text, nothing is sent',
    () async {
      features = const AppFeatures(autoSms: false, lockScreen: false);
      permissions.fixed[AppPermission.sms] = PermissionState.denied;
      final c = await start();
      await say(c, 'Bahromga ketyapman deb sms yoz');
      await say(c, 'ha');
      expect(sms.sent, isEmpty);
      expect(sms.composed, [('+998904', 'Ketyapman')]);
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.smsComposeOpened);
    },
  );
}
