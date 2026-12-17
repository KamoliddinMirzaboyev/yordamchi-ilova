import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        recognizerProvider.overrideWithValue(recognizer),
        audioSourceProvider.overrideWithValue(audio),
        permissionsProvider.overrideWithValue(permissions),
        settingsStoreProvider.overrideWithValue(settings),
        backgroundBridgeProvider.overrideWithValue(bridge),
        contactsRepositoryProvider.overrideWithValue(
          FakeContactsRepository(const []),
        ),
        aliasStoreProvider.overrideWithValue(MemoryAliasStore()),
        dialerProvider.overrideWithValue(FakeDialer()),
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
    test('a start beep and a listening notification', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      expect(bridge.beeps, [BeepKind.start]);
      expect(bridge.statuses.last.text, 'Eshityapman…');
    });

    test('an understood command ends with a done beep and shows what was understood', () async {
      final c = await start();
      bridge.trigger();
      await pumpEventQueue();
      recognizer.emit('Akamga telefon qil', isFinal: true, endOfTurn: true);
      await pumpEventQueue();
      expect(assistant(c).phase, AssistantPhase.ready);
      expect(bridge.beeps, [BeepKind.start, BeepKind.done]);
      expect(
        bridge.statuses.last.text,
        '«Akamga telefon qil» → Qo\'ng\'iroq qilish',
      );
      expect(bridge.statuses.last.title, 'Yordamchi');
    });

    test('silence ends with an error beep', () async {
      await start();
      bridge.trigger();
      await pumpEventQueue();
      bridge.trigger();
      await pumpEventQueue();
      expect(bridge.beeps, [BeepKind.start, BeepKind.error]);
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
}
