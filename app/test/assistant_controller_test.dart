import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/core/settings_store.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakeAudio audio;
  late FakePermissions permissions;
  late MemorySettingsStore settings;

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(audio),
        permissionsProvider.overrideWithValue(permissions),
        settingsStoreProvider.overrideWithValue(settings),
        contactsRepositoryProvider.overrideWithValue(
          FakeContactsRepository(const []),
        ),
        aliasStoreProvider.overrideWithValue(MemoryAliasStore()),
        dialerProvider.overrideWithValue(FakeDialer()),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    recognizer = FakeRecognizer();
    audio = FakeAudio();
    permissions = FakePermissions();
    settings = MemorySettingsStore();
  });

  Future<ProviderContainer> readyContainer() async {
    final container = makeContainer();
    container.listen(assistantControllerProvider, (_, _) {});
    await pumpEventQueue();
    return container;
  }

  AssistantState stateOf(ProviderContainer c) =>
      c.read(assistantControllerProvider);

  group('model loading', () {
    test('loads the model once at startup', () async {
      final c = await readyContainer();
      expect(stateOf(c).phase, AssistantPhase.ready);
      expect(recognizer.initCalls, 1);
    });

    test('a load failure is shown and can be retried', () async {
      recognizer.initError = StateError('boom');
      final c = await readyContainer();
      expect(stateOf(c).phase, AssistantPhase.modelError);
      expect(stateOf(c).error, contains('boom'));

      recognizer.initError = null;
      await c.read(assistantControllerProvider.notifier).loadModel();
      expect(stateOf(c).phase, AssistantPhase.ready);
      expect(stateOf(c).error, isNull);
    });

    test('the button does nothing while loading or broken', () async {
      recognizer.initError = StateError('boom');
      final c = await readyContainer();
      await c.read(assistantControllerProvider.notifier).toggle();
      expect(audio.startCalls, 0);
    });
  });

  group('permissions', () {
    test('denied: asks once, does not record', () async {
      permissions = FakePermissions(current: PermissionState.denied);
      final c = await readyContainer();
      await c.read(assistantControllerProvider.notifier).toggle();
      expect(permissions.requests, 1);
      expect(stateOf(c).permission, PermissionState.denied);
      expect(stateOf(c).phase, AssistantPhase.ready);
      expect(audio.startCalls, 0);
    });

    test(
      '"don\'t ask again" is reported so the UI can open Settings',
      () async {
        permissions = FakePermissions(
          current: PermissionState.denied,
          afterRequest: PermissionState.permanentlyDenied,
        );
        final c = await readyContainer();
        final controller = c.read(assistantControllerProvider.notifier);
        await controller.toggle();
        expect(stateOf(c).permission, PermissionState.permanentlyDenied);
        await controller.openSettings();
        expect(permissions.settingsOpened, 1);
      },
    );

    test('granted in the dialog continues straight to listening', () async {
      permissions = FakePermissions(
        current: PermissionState.denied,
        afterRequest: PermissionState.granted,
      );
      final c = await readyContainer();
      await c.read(assistantControllerProvider.notifier).toggle();
      expect(stateOf(c).phase, AssistantPhase.listening);
    });
  });

  group('a voice command', () {
    test('live transcript and parsed intent follow the ASR', () async {
      final c = await readyContainer();
      await c.read(assistantControllerProvider.notifier).toggle();
      expect(stateOf(c).phase, AssistantPhase.listening);

      recognizer.emit('Akamga telefon');
      await pumpEventQueue();
      expect(stateOf(c).transcript, 'Akamga telefon');
      expect(stateOf(c).intent?.type, IntentType.call);
      expect(stateOf(c).intent?.contactQuery, 'akamga');
    });

    test('microphone audio is forwarded to the recognizer', () async {
      final c = await readyContainer();
      await c.read(assistantControllerProvider.notifier).toggle();
      audio.emit(Float32List.fromList([0.1, 0.2]));
      await pumpEventQueue();
      expect(recognizer.pushed.single, [
        closeTo(0.1, 1e-6),
        closeTo(0.2, 1e-6),
      ]);
    });

    test('end of turn stops listening by itself', () async {
      final c = await readyContainer();
      await c.read(assistantControllerProvider.notifier).toggle();
      recognizer.emit(
        "Sardorga qo'ng'iroq qil",
        isFinal: true,
        endOfTurn: true,
      );
      await pumpEventQueue();
      expect(stateOf(c).phase, AssistantPhase.ready);
      expect(audio.stopCalls, 1);
      expect(recognizer.finishCalls, 1);
      expect(stateOf(c).intent?.type, IntentType.call);
      expect(stateOf(c).latencyMs, isNotNull);
    });

    test('pressing the button again stops early', () async {
      final c = await readyContainer();
      final controller = c.read(assistantControllerProvider.notifier);
      await controller.toggle();
      await controller.toggle();
      expect(stateOf(c).phase, AssistantPhase.ready);
      expect(recognizer.finishCalls, 1);
    });

    test('the end is only handled once', () async {
      final c = await readyContainer();
      final controller = c.read(assistantControllerProvider.notifier);
      await controller.toggle();
      recognizer.emit('ha', endOfTurn: true);
      await controller.toggle();
      await pumpEventQueue();
      expect(recognizer.finishCalls, 1);
    });

    test('a new command clears the previous result', () async {
      final c = await readyContainer();
      final controller = c.read(assistantControllerProvider.notifier);
      await controller.toggle();
      recognizer.emit('salom', endOfTurn: true);
      await pumpEventQueue();
      expect(stateOf(c).transcript, 'salom');
      await controller.toggle();
      expect(stateOf(c).transcript, isEmpty);
      expect(stateOf(c).intent, isNull);
    });

    test('the chosen ASR language is passed to the recognizer', () async {
      settings = MemorySettingsStore(const AppSettings(asrLanguage: 'uz-Latn'));
      final c = await readyContainer();
      await c.read(assistantControllerProvider.notifier).toggle();
      expect(recognizer.startedWith, ['uz-Latn']);
    });

    test('with auto-stop off, end of turn does not stop listening', () async {
      settings = MemorySettingsStore(
        const AppSettings(autoStopOnEndOfTurn: false),
      );
      final c = await readyContainer();
      await c.read(assistantControllerProvider.notifier).toggle();
      recognizer.emit('salom', endOfTurn: true);
      await pumpEventQueue();
      expect(stateOf(c).phase, AssistantPhase.listening);
      expect(recognizer.finishCalls, 0);
      await c.read(assistantControllerProvider.notifier).toggle();
      expect(stateOf(c).phase, AssistantPhase.ready);
    });

    test('a microphone failure returns to ready with an error', () async {
      audio.startError = StateError('mic busy');
      final c = await readyContainer();
      await c.read(assistantControllerProvider.notifier).toggle();
      expect(stateOf(c).phase, AssistantPhase.ready);
      expect(stateOf(c).error, contains('mic busy'));
    });
  });
}
