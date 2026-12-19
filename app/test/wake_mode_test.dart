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
  late FakeBridge bridge;
  var now = DateTime(2026, 12, 17, 12);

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
        clockProvider.overrideWithValue(() => now),
        backgroundBridgeProvider.overrideWithValue(bridge),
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
    bridge = FakeBridge();
    settings = MemorySettingsStore(const AppSettings(backgroundEnabled: true));
  });

  group('watchdog', () {
    Float32List quiet() => Float32List(1600);

    test('a silent microphone while armed is restarted', () async {
      final c = await start();
      expect(audio.startCalls, 1);
      now = now.add(const Duration(seconds: 5)); // no audio for 5 s
      await c.read(assistantControllerProvider.notifier).checkHealth();
      await pumpEventQueue();
      expect(audio.stopCalls, 1);
      expect(audio.startCalls, 2);
      expect(stateOf(c).phase, AssistantPhase.armed);
    });

    test('a microphone that keeps delivering is left alone', () async {
      final c = await start();
      now = now.add(const Duration(seconds: 5));
      audio.emit(quiet());
      await pumpEventQueue();
      await c.read(assistantControllerProvider.notifier).checkHealth();
      expect(audio.startCalls, 1);
      expect(audio.stopCalls, 0);
    });

    test('a wake word with nothing after it does not listen forever', () async {
      final c = await start();
      await hear('hey jimi', endOfTurn: false);
      expect(stateOf(c).phase, AssistantPhase.listening);
      for (var i = 0; i < 12; i++) {
        now = now.add(const Duration(seconds: 1));
        audio.emit(quiet());
        await pumpEventQueue();
      }
      await c.read(assistantControllerProvider.notifier).checkHealth();
      await pumpEventQueue();
      expect(stateOf(c).phase, AssistantPhase.armed);
    });

    test('not armed for too long: listening starts again', () async {
      final c = await start();
      // Something went wrong: the assistant is idle although it should listen.
      await c
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(wakeEnabled: false));
      await pumpEventQueue();
      expect(stateOf(c).phase, AssistantPhase.ready);
      // Simulate the stuck state: settings say "listen" but nothing re-armed it.
      settings.current = settings.current.copyWith(wakeEnabled: true);
      c.invalidate(settingsProvider);
      await pumpEventQueue();
      await c.read(assistantControllerProvider.notifier).checkHealth();
      now = now.add(const Duration(seconds: 9));
      await c.read(assistantControllerProvider.notifier).checkHealth();
      await pumpEventQueue();
      expect(stateOf(c).phase, AssistantPhase.armed);
    });
  });

  group('silenced microphone', () {
    // Real room noise: tiny, but never exactly zero.
    Float32List noise() => Float32List.fromList(List.filled(1600, 0.0002));

    Future<void> feed(ProviderContainer c, Float32List Function() chunk) async {
      for (var i = 0; i < 4; i++) {
        now = now.add(const Duration(seconds: 2));
        audio.emit(chunk());
        await pumpEventQueue();
        await c.read(assistantControllerProvider.notifier).checkHealth();
        await pumpEventQueue();
      }
    }

    test('quiet but real sound is left alone', () async {
      final c = await start();
      await feed(c, noise);
      expect(audio.startCalls, 1);
    });

    test(
      'only zeros and nobody else recording: the microphone is restarted',
      () async {
        final c = await start();
        await feed(c, () => Float32List(1600));
        expect(audio.startCalls, greaterThan(1));
        expect(stateOf(c).phase, AssistantPhase.armed);
      },
    );

    test(
      'a call or voice message has the microphone: it is not taken back',
      () async {
        bridge.otherRecording = true;
        final c = await start();
        await feed(c, () => Float32List(1600));
        expect(audio.startCalls, 1);
        expect(audio.stopCalls, 0);
      },
    );
  });

  group('watchdog after a busy microphone', () {
    test('mic taken by a call after a command: listening comes back', () async {
      final c = await start();
      // The call itself takes the microphone: re-arming right after the command fails.
      await hear('hey jimi akamga telefon qil');
      audio.startError = StateError('microphone busy');
      await hear('ha');
      expect(dialer.calls, ['+998901112233']);
      expect(stateOf(c).phase, isNot(AssistantPhase.armed));
      // The call is over: the microphone is free again.
      audio.startError = null;
      for (var i = 0; i < 4; i++) {
        now = now.add(const Duration(seconds: 3));
        await c.read(assistantControllerProvider.notifier).checkHealth();
        await pumpEventQueue();
      }
      expect(stateOf(c).phase, AssistantPhase.armed);
    });
  });

  group('not understood and goodbye', () {
    test('asks again, takes the next try, and "hayr" closes it', () async {
      final c = await start();
      await hear('hey jimi blah blah blah');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.notUnderstood);
      expect(stateOf(c).phase, AssistantPhase.listening);
      await hear('hayr');
      expect(stateOf(c).callPrompt, isNull);
      expect(stateOf(c).phase, AssistantPhase.armed);
    });

    test('missing twice: says it did not understand and stops', () async {
      final c = await start();
      await hear('hey jimi blah blah blah');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.notUnderstood);
      await hear('qwerty asdf');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.giveUp);
      expect(stateOf(c).phase, isNot(AssistantPhase.listening));
    });

    test('a second try is understood', () async {
      final c = await start();
      await hear('hey jimi blah blah blah');
      await hear('soat nechchi');
      expect(stateOf(c).callPrompt?.kind, CallPromptKind.timeIs);
    });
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

    test(
      'the name heard differently later in the session is not the command',
      () async {
        // Seen on a laptop: "Ҳей жима." matched, then the model rewrote it as
        // "Ҳей демабди." and that was taken for the command (and ended listening).
        final c = await start();
        await hear('Ҳей жима.', endOfTurn: false);
        expect(stateOf(c).phase, AssistantPhase.listening);
        await hear('Ҳей демабди.', endOfTurn: false);
        expect(stateOf(c).transcript, isEmpty);
        await hear('Ҳей демабди. Акамга телефон қил');
        expect(stateOf(c).callPrompt?.kind, CallPromptKind.confirm);
      },
    );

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
