import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakeAudio audio;
  late FakePermissions permissions;
  late FakeDialer dialer;
  late List<Contact> contacts;
  late List<Alias> aliases;

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(audio),
        permissionsProvider.overrideWithValue(permissions),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        contactsRepositoryProvider.overrideWithValue(
          FakeContactsRepository(contacts),
        ),
        aliasStoreProvider.overrideWithValue(MemoryAliasStore(aliases)),
        dialerProvider.overrideWithValue(dialer),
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

  /// Says [text] as one command: tap, speak, end of turn.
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
    audio = FakeAudio();
    permissions = FakePermissions();
    dialer = FakeDialer();
    contacts = const [
      Contact(
        id: '1',
        displayName: 'Anvar Karimov',
        phoneNumber: '+998901112233',
      ),
      Contact(id: '2', displayName: 'Bahrom', phoneNumber: '+998905556677'),
      Contact(id: '3', displayName: 'Dilshod'),
    ];
    aliases = const [Alias('aka', '1')];
  });

  test(
    'a known nickname asks for confirmation and listens for the answer',
    () async {
      final c = await start();
      await say(c, 'Akamga telefon qil');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
      expect(stateOf(c).callPrompt?.first?.contact.id, '1');
      expect(
        stateOf(c).phase,
        AssistantPhase.listening,
        reason: 'waiting for ha/yoq',
      );
      expect(
        dialer.calls,
        isEmpty,
        reason: 'never call before the user agrees',
      );
    },
  );

  test('"ha" places the call', () async {
    final c = await start();
    await say(c, 'Akamga telefon qil');
    await say(c, 'ha');
    expect(dialer.calls, ['+998901112233']);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.dialed);
  });

  test('"yoq" cancels without calling', () async {
    final c = await start();
    await say(c, 'Akamga telefon qil');
    await say(c, "yo'q");
    expect(dialer.calls, isEmpty);
    expect(stateOf(c).callPrompt, isNull);
  });

  test('an unclear answer keeps the question and does not call', () async {
    final c = await start();
    await say(c, 'Akamga telefon qil');
    await say(c, 'bilmadim nima');
    expect(dialer.calls, isEmpty);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
  });

  test('the Yes button works while the app is still listening', () async {
    final c = await start();
    await say(c, 'Akamga telefon qil');
    await ctl(c).confirmCall();
    expect(dialer.calls, ['+998901112233']);
    expect(stateOf(c).phase, AssistantPhase.ready);
  });

  test('the No button clears the question', () async {
    final c = await start();
    await say(c, 'Akamga telefon qil');
    await ctl(c).dismissCall();
    expect(stateOf(c).callPrompt, isNull);
  });

  test('an unknown name is reported, not guessed', () async {
    final c = await start();
    await say(c, 'Xurshidga telefon qil');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.notFound);
    expect(dialer.calls, isEmpty);
  });

  test('a command without a name asks who to call', () async {
    final c = await start();
    await say(c, 'telefon qil');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.noQuery);
  });

  test('a contact without a number is reported', () async {
    final c = await start();
    await say(c, 'Dilshodga telefon qil');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.noNumber);
    expect(dialer.calls, isEmpty);
  });

  test(
    'similar contacts are offered as a list and the pick is called',
    () async {
      contacts = const [
        Contact(id: '1', displayName: 'Anvar Karimov', phoneNumber: '+1'),
        Contact(id: '2', displayName: 'Anvar Rahimov', phoneNumber: '+2'),
      ];
      aliases = const [];
      final c = await start();
      await say(c, 'Anvarga telefon qil');
      final prompt = stateOf(c).callPrompt!;
      expect(prompt.kind, CallPromptKind.choose);
      expect(prompt.candidates.length, 2);
      expect(dialer.calls, isEmpty);
      await ctl(c).chooseCandidate(prompt.candidates[1]);
      expect(dialer.calls.single, prompt.candidates[1].contact.phoneNumber);
    },
  );

  test('without contacts permission nothing is called', () async {
    permissions.fixed[AppPermission.contacts] = PermissionState.denied;
    final c = await start();
    await say(c, 'Akamga telefon qil');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.needsContacts);
  });

  test('without phone permission the call is not placed', () async {
    permissions.fixed[AppPermission.phone] = PermissionState.permanentlyDenied;
    final c = await start();
    await say(c, 'Akamga telefon qil');
    await say(c, 'ha');
    expect(dialer.calls, isEmpty);
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.needsPhone);
  });

  test('a system refusal is shown as a failure', () async {
    dialer.result = false;
    final c = await start();
    await say(c, 'Akamga telefon qil');
    await say(c, 'ha');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.failed);
  });

  test('a new command clears the old question', () async {
    final c = await start();
    await say(c, 'Akamga telefon qil');
    await ctl(c).dismissCall();
    await say(c, 'Xurshidga telefon qil');
    expect(stateOf(c).callPrompt?.kind, CallPromptKind.notFound);
  });
}
