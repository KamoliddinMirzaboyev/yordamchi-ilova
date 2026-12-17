import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/core/settings_store.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';
import 'package:yordamchi/features/settings/settings_controller.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakeAudio audio;
  late FakePermissions permissions;
  late MemorySettingsStore settings;
  late FakeDialer dialer;

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(audio),
        permissionsProvider.overrideWithValue(permissions),
        settingsStoreProvider.overrideWithValue(settings),
        contactsRepositoryProvider.overrideWithValue(
          FakeContactsRepository(const [
            Contact(
              id: '1',
              displayName: 'Anvar',
              phoneNumber: '+998901112233',
            ),
          ]),
        ),
        aliasStoreProvider.overrideWithValue(
          MemoryAliasStore(const [Alias('aka', '1')]),
        ),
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

  Future<void> hear(String text, {bool endOfTurn = true}) async {
    recognizer.emit(text, isFinal: endOfTurn, endOfTurn: endOfTurn);
    await pumpEventQueue();
  }

  setUp(() {
    recognizer = FakeRecognizer();
    audio = FakeAudio();
    permissions = FakePermissions();
    dialer = FakeDialer();
    settings = MemorySettingsStore(const AppSettings(backgroundEnabled: true));
  });

  group('arming', () {
    test('waits for the wake word once background mode is on', () async {
      final c = await start();
      expect(stateOf(c).phase, AssistantPhase.armed);
      expect(audio.startCalls, 1);
    });

    test('stays idle when background mode is off', () async {
      settings = MemorySettingsStore();
      final c = await start();
      expect(stateOf(c).phase, AssistantPhase.ready);
      expect(audio.startCalls, 0);
    });

    test('stays idle when the wake word is switched off', () async {
      settings = MemorySettingsStore(
        const AppSettings(backgroundEnabled: true, wakeEnabled: false),
      );
      final c = await start();
      expect(stateOf(c).phase, AssistantPhase.ready);
    });

    test('stays idle without the microphone permission', () async {
      permissions = FakePermissions(current: PermissionState.denied);
      final c = await start();
      expect(stateOf(c).phase, AssistantPhase.ready);
      expect(audio.startCalls, 0);
    });

    test('switching the setting on or off arms and disarms', () async {
      settings = MemorySettingsStore();
      final c = await start();
      await c
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(backgroundEnabled: true));
      await pumpEventQueue();
      expect(stateOf(c).phase, AssistantPhase.armed);
      await c
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(wakeEnabled: false));
      await pumpEventQueue();
      expect(stateOf(c).phase, AssistantPhase.ready);
      expect(audio.stopCalls, 1);
    });

    test('a new name is listened for after it changes', () async {
      final c = await start();
      await c
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(wakeName: 'Sirius'));
      await pumpEventQueue();
      expect(stateOf(c).phase, AssistantPhase.armed);
      expect(audio.startCalls, 2);
      await hear('hey sirius akamga telefon qil');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
    });
  });

  Float32List sound(double amplitude, {int ms = 100}) => Float32List.fromList([
    for (var i = 0; i < 16 * ms; i++) amplitude * math.sin(i * 0.3),
  ]);

  group('saving battery', () {
    test('silence is not sent to the recognizer at all', () async {
      await start();
      for (var i = 0; i < 50; i++) {
        audio.emit(sound(0.002));
      }
      await pumpEventQueue();
      expect(recognizer.pushed, isEmpty);
    });

    test('speech is sent, with the beginning not cut off', () async {
      await start();
      for (var i = 0; i < 10; i++) {
        audio.emit(sound(0.002));
      }
      audio.emit(sound(0.2));
      await pumpEventQueue();
      expect(
        recognizer.pushed.length,
        greaterThan(1),
        reason: 'pre-roll + speech',
      );
    });

    test(
      'a finished utterance without the wake word starts a fresh session',
      () async {
        final c = await start();
        audio.emit(sound(0.2));
        for (var i = 0; i < 15; i++) {
          audio.emit(sound(0.002));
        }
        await pumpEventQueue();
        expect(recognizer.startCalls, 2);
        expect(recognizer.finishCalls, 1);
        expect(stateOf(c).phase, AssistantPhase.armed);
      },
    );

    test('after the wake word everything is sent, even quiet speech', () async {
      await start();
      await hear('hey jimi', endOfTurn: false);
      recognizer.pushed.clear();
      audio.emit(sound(0.002));
      await pumpEventQueue();
      expect(recognizer.pushed, isNotEmpty);
    });
  });

  group('while armed', () {
    test('ordinary speech is ignored and the session is renewed', () async {
      final c = await start();
      await hear('bugun havo juda yaxshi');
      expect(stateOf(c).phase, AssistantPhase.armed);
      expect(stateOf(c).transcript, isEmpty, reason: 'noise must not show up');
      expect(recognizer.startCalls, 2);
      expect(audio.startCalls, 1, reason: 'the microphone stays open');
    });

    test('a long stretch without a pause also renews the session', () async {
      final c = await start();
      await hear('bugun havo', endOfTurn: false);
      expect(stateOf(c).phase, AssistantPhase.armed);
      expect(recognizer.startCalls, 1);
    });

    test(
      '"Hey Jimi" with the command in one breath runs the command',
      () async {
        final c = await start();
        await hear('hey jimi akamga telefon qil');
        expect(stateOf(c).transcript, 'akamga telefon qil');
        expect(stateOf(c).intent?.type, IntentType.call);
        expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
      },
    );

    test('Cyrillic output works too', () async {
      final c = await start();
      await hear('хей жими акамга телефон қил');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
    });

    test('the whole call can be done by voice only', () async {
      await start();
      await hear('hey jimi akamga telefon qil');
      await hear('ha');
      expect(dialer.calls, ['+998901112233']);
    });

    test('"Hey Jimi" alone waits for the command that follows', () async {
      final c = await start();
      await hear('hey jimi', endOfTurn: false);
      expect(stateOf(c).phase, AssistantPhase.listening);
      await hear('hey jimi', endOfTurn: true);
      expect(
        stateOf(c).phase,
        AssistantPhase.listening,
        reason: 'a pause is not the end',
      );
      await hear('hey jimi akamga telefon qil');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
    });

    test('goes back to waiting after a command', () async {
      final c = await start();
      await hear('hey jimi bekor qil');
      expect(stateOf(c).phase, AssistantPhase.armed);
    });

    test('a tap on the mic starts a manual command', () async {
      final c = await start();
      await c.read(assistantControllerProvider.notifier).toggle();
      await pumpEventQueue();
      expect(stateOf(c).phase, AssistantPhase.listening);
      await hear('Akamga telefon qil');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
    });
  });
}
