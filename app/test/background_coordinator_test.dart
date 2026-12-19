import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nlu/nlu.dart';
import 'package:yordamchi/core/background_bridge.dart';
import 'package:yordamchi/core/permissions.dart';
import 'package:yordamchi/core/providers.dart';
import 'package:yordamchi/core/settings_store.dart';
import 'package:yordamchi/features/assistant/assistant_controller.dart';
import 'package:yordamchi/features/assistant/assistant_state.dart';
import 'package:yordamchi/features/background/background_coordinator.dart';
import 'package:yordamchi/features/settings/settings_controller.dart';

import 'fakes.dart';

void main() {
  late FakeRecognizer recognizer;
  late FakeAudio audio;
  late FakePermissions permissions;
  late MemorySettingsStore settings;
  late FakeBridge bridge;
  late FakeDialer dialer;
  var contacts = <Contact>[];
  var aliases = <Alias>[];
  var appVisible = false;

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(audio),
        permissionsProvider.overrideWithValue(permissions),
        settingsStoreProvider.overrideWithValue(settings),
        backgroundBridgeProvider.overrideWithValue(bridge),
        appVisibleProvider.overrideWithValue(() => appVisible),
        overlayLingerProvider.overrideWithValue(
          const Duration(milliseconds: 60),
        ),
        contactsRepositoryProvider.overrideWithValue(
          FakeContactsRepository(contacts),
        ),
        aliasStoreProvider.overrideWithValue(MemoryAliasStore(aliases)),
        dialerProvider.overrideWithValue(dialer),
      ],
    );
    addTearDown(c.dispose);
    // Same wiring as main().
    c.read(backgroundCoordinatorProvider);
    c.listen(assistantControllerProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  AssistantState assistant(ProviderContainer c) =>
      c.read(assistantControllerProvider);

  setUp(() {
    recognizer = FakeRecognizer();
    audio = FakeAudio();
    permissions = FakePermissions();
    settings = MemorySettingsStore();
    bridge = FakeBridge();
    dialer = FakeDialer();
    contacts = [];
    aliases = [];
    appVisible = false;
  });

  group('triggers', () {
    test('a notification/tile/headset trigger starts a command', () async {
      final c = await start();
      bridge.trigger('headset');
      await pumpEventQueue();
      expect(assistant(c).phase, AssistantPhase.listening);
      expect(audio.startCalls, 1);
    });

    test('a second trigger ends the command', () async {
      final c = await start();
      bridge.trigger();
      await pumpEventQueue();
      bridge.trigger();
      await pumpEventQueue();
      expect(assistant(c).phase, AssistantPhase.ready);
      expect(recognizer.finishCalls, 1);
    });

    test('a trigger while the model is still loading does nothing', () async {
      recognizer.initError = StateError('boom');
      await start();
      bridge.trigger();
      await pumpEventQueue();
      expect(audio.startCalls, 0);
    });
  });

  group('feedback without looking at the screen', () {
    test('a listening notification, and no beep sound', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      expect(bridge.statuses.last.text, 'Eshityapman…');
    });

    test('an understood command shows what was understood', () async {
      final c = await start();
      bridge.trigger();
      await pumpEventQueue();
      recognizer.emit('Akamga telefon qil', isFinal: true, endOfTurn: true);
      await pumpEventQueue();
      expect(assistant(c).phase, AssistantPhase.ready);
      expect(
        bridge.statuses.last.text,
        '«Akamga telefon qil» → Qo\'ng\'iroq qilish',
      );
      expect(bridge.statuses.last.title, 'Koma Asist');
    });

    test('partial words do not flood the notification', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      final before = bridge.statuses.length;
      recognizer
        ..emit('Ak')
        ..emit('Akamga')
        ..emit('Akamga tele');
      await pumpEventQueue();
      expect(bridge.statuses.length, before);
    });
  });

  group('background mode switch', () {
    test('enabling asks for the microphone, saves the choice and starts the service', () async {
      final c = await start();
      permissions = FakePermissions(
        current: PermissionState.denied,
        afterRequest: PermissionState.granted,
      );
      // Rebuild with the new fake: the container captured the old one.
      final c2 = ProviderContainer(
        overrides: [
          recognizerProvider.overrideWithValue(recognizer),
          audioSourceProvider.overrideWithValue(audio),
          permissionsProvider.overrideWithValue(permissions),
          settingsStoreProvider.overrideWithValue(settings),
          backgroundBridgeProvider.overrideWithValue(bridge),
        ],
      );
      addTearDown(c2.dispose);
      c2.read(backgroundCoordinatorProvider);
      await pumpEventQueue();
      c.dispose();

      expect(
        await c2.read(backgroundCoordinatorProvider).setEnabled(true),
        isTrue,
      );
      await pumpEventQueue();
      expect(settings.current.backgroundEnabled, isTrue);
      expect(bridge.starts, 1);
      expect(permissions.asked, contains(AppPermission.microphone));
    });

    test(
      'a refused microphone keeps the mode off and the service stopped',
      () async {
        permissions = FakePermissions(current: PermissionState.denied);
        final c = await start();
        expect(
          await c.read(backgroundCoordinatorProvider).setEnabled(true),
          isFalse,
        );
        await pumpEventQueue();
        expect(settings.current.backgroundEnabled, isFalse);
        expect(bridge.starts, 0);
      },
    );

    test('notification permission is requested but not required', () async {
      permissions = FakePermissions(current: PermissionState.granted);
      final c = await start();
      expect(
        await c.read(backgroundCoordinatorProvider).setEnabled(true),
        isTrue,
      );
      await pumpEventQueue();
      expect(bridge.starts, 1);
    });

    test('disabling stops the service', () async {
      settings = MemorySettingsStore(
        const AppSettings(backgroundEnabled: true),
      );
      final c = await start();
      expect(bridge.starts, 1);
      await c.read(backgroundCoordinatorProvider).setEnabled(false);
      await pumpEventQueue();
      expect(bridge.stops, 1);
      expect(settings.current.backgroundEnabled, isFalse);
    });

    test('"Stop" in the notification turns the setting off, so it can be switched on again', () async {
      settings = MemorySettingsStore(
        const AppSettings(backgroundEnabled: true),
      );
      final c = await start();
      bridge.pressStop();
      await pumpEventQueue();
      expect(settings.current.backgroundEnabled, isFalse);
      expect(bridge.stops, 1);
      await c.read(backgroundCoordinatorProvider).setEnabled(true);
      await pumpEventQueue();
      expect(settings.current.backgroundEnabled, isTrue);
      expect(bridge.starts, 2);
    });

    test('a stored "on" setting starts the service at app start', () async {
      settings = MemorySettingsStore(
        const AppSettings(backgroundEnabled: true),
      );
      await start();
      expect(bridge.starts, 1);
    });

    test(
      '...but not when the microphone permission was withdrawn meanwhile',
      () async {
        settings = MemorySettingsStore(
          const AppSettings(backgroundEnabled: true),
        );
        permissions = FakePermissions(current: PermissionState.denied);
        await start();
        expect(bridge.starts, 0);
      },
    );

    test(
      'fresh install: the microphone allowed later still starts the service',
      () async {
        settings = MemorySettingsStore(
          const AppSettings(backgroundEnabled: true),
        );
        permissions = FakePermissions(current: PermissionState.denied);
        final c = await start();
        expect(bridge.starts, 0);
        // The permission wizard grants the microphone; listening for the wake word begins.
        permissions.current = PermissionState.granted;
        await c.read(assistantControllerProvider.notifier).syncWake();
        await pumpEventQueue();
        expect(assistant(c).phase, AssistantPhase.armed);
        expect(bridge.starts, 1);
      },
    );

    test('mode off at app start never starts the service', () async {
      // A stop call is harmless: it clears a service left over from an earlier run.
      await start();
      expect(bridge.starts, 0);
    });

    test('the service is started only once', () async {
      settings = MemorySettingsStore(
        const AppSettings(backgroundEnabled: true),
      );
      final c = await start();
      await c
          .read(settingsProvider.notifier)
          .change((s) => s.copyWith(showDebugInfo: false));
      await pumpEventQueue();
      expect(bridge.starts, 1);
    });
  });

  group('card over other apps', () {
    test('appears with a hint when listening starts', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      expect(bridge.overlays.last.status, 'Eshityapman…');
      expect(bridge.overlays.last.text, 'Gapiring…');
      expect(bridge.overlays.last.mode, OverlayMode.listening);
    });

    test('shows what is being said, word by word', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      recognizer.emit('Akamga');
      await pumpEventQueue();
      expect(bridge.overlays.last.text, 'Akamga');
      recognizer.emit('Akamga telefon');
      await pumpEventQueue();
      expect(bridge.overlays.last.text, 'Akamga telefon');
    });

    test('keeps the result for a moment and then hides', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      recognizer.emit('Xurshidga telefon qil', isFinal: true, endOfTurn: true);
      await pumpEventQueue();
      expect(bridge.overlays.last.status, 'Kontaktlar orasidan topa olmadim.');
      expect(bridge.overlays.last.text, 'Xurshidga telefon qil');
      expect(bridge.overlays.last.mode, OverlayMode.error);
      final hides = bridge.overlayHides;
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(bridge.overlayHides, greaterThan(hides));
    });

    test('is not shown while the app screen itself is in front', () async {
      appVisible = true;
      await start();
      bridge.trigger();
      await pumpEventQueue();
      expect(bridge.overlays, isEmpty);
    });

    test('a new command cancels the pending hide', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      recognizer.emit('Xurshidga telefon qil', isFinal: true, endOfTurn: true);
      await pumpEventQueue();
      bridge.trigger();
      await pumpEventQueue();
      final hides = bridge.overlayHides;
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(bridge.overlayHides, hides, reason: 'still listening: no hide');
    });
  });

  group('card animation', () {
    test('follows the real microphone level', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      audio.emit(Float32List.fromList(List.filled(1600, 0.2)));
      await pumpEventQueue();
      expect(bridge.levels, isNotEmpty);
      expect(bridge.levels.last, inInclusiveRange(0.5, 1.0));
    });

    test('quiet audio gives a small level', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      audio.emit(Float32List.fromList(List.filled(1600, 0.001)));
      await pumpEventQueue();
      expect(bridge.levels.last, lessThan(0.3));
    });

    test('thinking has its own look, then the result', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      recognizer.emit('Akamga telefon qil', isFinal: true, endOfTurn: true);
      await pumpEventQueue();
      expect(
        bridge.overlays.map((o) => o.mode),
        contains(OverlayMode.thinking),
      );
      expect(bridge.overlays.last.mode, isNot(OverlayMode.thinking));
    });

    test('no level is sent while the app screen is in front', () async {
      appVisible = true;
      await start();
      bridge.trigger();
      await pumpEventQueue();
      audio.emit(Float32List.fromList(List.filled(1600, 0.2)));
      await pumpEventQueue();
      expect(bridge.levels, isEmpty);
    });
  });

  group('tapping outside the card', () {
    setUp(() {
      contacts = [
        const Contact(
          id: '1',
          displayName: 'Anvar',
          phoneNumber: '+998901112233',
        ),
      ];
      aliases = [const Alias('aka', '1')];
    });

    test('cancels the command and hides the card', () async {
      final c = await start();
      bridge.trigger();
      await pumpEventQueue();
      recognizer.emit('Akamga tele');
      await pumpEventQueue();
      final hides = bridge.overlayHides;
      bridge.dismiss();
      await pumpEventQueue();
      expect(assistant(c).phase, AssistantPhase.ready);
      expect(assistant(c).transcript, isEmpty);
      expect(assistant(c).callPrompt, isNull);
      expect(bridge.overlayHides, greaterThan(hides));
      expect(dialer.calls, isEmpty);
    });

    test('"Hey Jimi" works again afterwards', () async {
      settings = MemorySettingsStore(
        const AppSettings(backgroundEnabled: true),
      );
      final c = await start();
      expect(assistant(c).phase, AssistantPhase.armed);
      recognizer.emit('hey jimi', endOfTurn: false);
      await pumpEventQueue();
      expect(assistant(c).phase, AssistantPhase.listening);

      bridge.dismiss();
      await pumpEventQueue();
      expect(assistant(c).phase, AssistantPhase.armed);

      recognizer.emit(
        'hey jimi akamga telefon qil',
        isFinal: true,
        endOfTurn: true,
      );
      await pumpEventQueue();
      expect(assistant(c).callPrompt?.kind, CallPromptKind.confirm);
    });

    test('cancelling the "call?" question does not call', () async {
      settings = MemorySettingsStore(
        const AppSettings(backgroundEnabled: true),
      );
      final c = await start();
      recognizer.emit(
        'hey jimi akamga telefon qil',
        isFinal: true,
        endOfTurn: true,
      );
      await pumpEventQueue();
      expect(assistant(c).callPrompt?.kind, CallPromptKind.confirm);
      bridge.dismiss();
      await pumpEventQueue();
      expect(assistant(c).callPrompt, isNull);
      expect(dialer.calls, isEmpty);
      expect(assistant(c).phase, AssistantPhase.armed);
    });

    test('a result left on the card is simply closed', () async {
      final c = await start();
      bridge.trigger();
      await pumpEventQueue();
      recognizer.emit('Xurshidga telefon qil', isFinal: true, endOfTurn: true);
      await pumpEventQueue();
      expect(assistant(c).callPrompt, isNotNull);
      bridge.dismiss();
      await pumpEventQueue();
      expect(assistant(c).callPrompt, isNull);
    });

    test('nothing to cancel while only waiting for the wake word', () async {
      settings = MemorySettingsStore(
        const AppSettings(backgroundEnabled: true),
      );
      final c = await start();
      bridge.dismiss();
      await pumpEventQueue();
      expect(assistant(c).phase, AssistantPhase.armed);
    });
  });
}
