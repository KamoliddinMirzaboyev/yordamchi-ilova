import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/core/settings_store.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakeAudio audio;
  late MemorySettingsStore settings;

  Float32List sound(double a, {int ms = 100}) => Float32List.fromList([
    for (var i = 0; i < 16 * ms; i++) a * math.sin(i * 0.3),
  ]);

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(audio),
        permissionsProvider.overrideWithValue(FakePermissions()),
        settingsStoreProvider.overrideWithValue(settings),
        contactsRepositoryProvider.overrideWithValue(
          FakeContactsRepository(const [
            Contact(id: '1', displayName: 'Anvar', phoneNumber: '+1'),
          ]),
        ),
        aliasStoreProvider.overrideWithValue(
          MemoryAliasStore(const [Alias('aka', '1')]),
        ),
        dialerProvider.overrideWithValue(FakeDialer()),
      ],
    );
    addTearDown(c.dispose);
    c.listen(assistantControllerProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  Future<void> quiet(int chunks) async {
    for (var i = 0; i < chunks; i++) {
      audio.emit(sound(0.002));
    }
    await pumpEventQueue();
  }

  setUp(() {
    recognizer = FakeRecognizer();
    audio = FakeAudio();
    settings = MemorySettingsStore();
  });

  test('a second of silence after speech runs the command', () async {
    final c = await start();
    await c.read(assistantControllerProvider.notifier).toggle();
    await pumpEventQueue();
    recognizer.emit('Akamga telefon qil'); // no end-of-turn from the engine
    audio.emit(sound(0.2));
    await pumpEventQueue();
    expect(c.read(assistantControllerProvider).phase, AssistantPhase.listening);
    await quiet(11); // 1.1 s
    expect(
      c.read(assistantControllerProvider).callPrompt?.kind,
      CallPromptKind.confirm,
    );
  });

  test('constant loud noise: no new words for a second ends it', () async {
    final c = await start();
    await c.read(assistantControllerProvider.notifier).toggle();
    await pumpEventQueue();
    recognizer.emit('Akamga telefon qil');
    audio.emit(sound(0.2));
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    audio.emit(sound(0.2)); // the noise never stops
    await pumpEventQueue();
    expect(
      c.read(assistantControllerProvider).callPrompt?.kind,
      CallPromptKind.confirm,
    );
  });

  test('a short pause does not cut the sentence', () async {
    final c = await start();
    await c.read(assistantControllerProvider.notifier).toggle();
    await pumpEventQueue();
    recognizer.emit('Akamga');
    audio.emit(sound(0.2));
    await quiet(6); // 0.6 s
    expect(c.read(assistantControllerProvider).phase, AssistantPhase.listening);
    audio.emit(sound(0.2));
    await quiet(6);
    expect(c.read(assistantControllerProvider).phase, AssistantPhase.listening);
  });

  test('silence with nothing recognized does not end it', () async {
    final c = await start();
    await c.read(assistantControllerProvider.notifier).toggle();
    await pumpEventQueue();
    audio.emit(sound(0.2));
    await quiet(15);
    expect(c.read(assistantControllerProvider).phase, AssistantPhase.listening);
  });

  test('respects the "stop by itself" switch for manual commands', () async {
    settings = MemorySettingsStore(
      const AppSettings(autoStopOnEndOfTurn: false),
    );
    final c = await start();
    await c.read(assistantControllerProvider.notifier).toggle();
    await pumpEventQueue();
    recognizer.emit('Akamga telefon qil');
    audio.emit(sound(0.2));
    await quiet(15);
    expect(c.read(assistantControllerProvider).phase, AssistantPhase.listening);
  });

  test('works after "Hey Jimi" too', () async {
    settings = MemorySettingsStore(const AppSettings(backgroundEnabled: true));
    final c = await start();
    expect(c.read(assistantControllerProvider).phase, AssistantPhase.armed);
    audio.emit(sound(0.2));
    recognizer.emit('hey jimi akamga telefon qil');
    await pumpEventQueue();
    expect(c.read(assistantControllerProvider).phase, AssistantPhase.listening);
    await quiet(11);
    expect(
      c.read(assistantControllerProvider).callPrompt?.kind,
      CallPromptKind.confirm,
    );
  });
}
