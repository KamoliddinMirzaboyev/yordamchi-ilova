import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show DebugPrintCallback, debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/desktop/desktop_audio.dart'
    show ProcessPcmPlayer, WindowsPcmPlayer, chimePcm;
import 'core/desktop/desktop_overlay.dart';
import 'core/desktop/desktop_tray.dart';
import 'core/desktop/overlay_window.dart';
import 'core/host_platform.dart';
import 'core/providers.dart' show desktopOverlayProvider;
import 'features/settings/settings_controller.dart';
import 'l10n/app_localizations.dart';
import 'features/assistant/assistant_controller.dart';
import 'features/assistant/assistant_page.dart';
import 'features/assistant/assistant_state.dart' show AssistantPhase;
import 'features/background/background_coordinator.dart';
import 'features/onboarding/onboarding_page.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final platform = HostPlatform.current;
  DesktopOverlay? overlay;
  if (platform.isDesktop) {
    await _logToFile();
    await WindowManagerOverlayWindow.initialize();
    overlay = DesktopOverlay(window: WindowManagerOverlayWindow(), poll: true);
  }
  // The container lives as long as the Flutter engine. On Android the engine is kept alive by
  // the foreground service, so the model and the voice pipeline keep working after the screen
  // is closed; the UI is only a view on this state.
  // On a laptop (Windows, Linux) the tray icon keeps the assistant listening with the window
  // closed; the switch in the window (or the tray menu) turns listening off.
  final container = ProviderContainer(
    overrides: [
      hostPlatformProvider.overrideWithValue(platform),
      if (overlay != null) desktopOverlayProvider.overrideWithValue(overlay),
    ],
  );
  container.read(backgroundCoordinatorProvider);
  container.read(
    assistantControllerProvider,
  ); // starts loading the ASR model right away
  if (platform.isDesktop) {
    final l10n = lookupAppLocalizations(const Locale('uz'));
    final tray = DesktopTray(
      texts: TrayTexts(
        tooltip: l10n.appTitle,
        open: l10n.trayOpen,
        listening: l10n.trayListening,
        quit: l10n.trayQuit,
        states: {
          TrayState.off: l10n.trayStateOff,
          TrayState.armed: l10n.trayStateArmed,
          TrayState.heard: l10n.trayStateHeard,
          TrayState.busy: l10n.trayStateBusy,
        },
      ),
      isListening: () =>
          container.read(settingsProvider).value?.backgroundEnabled ?? false,
      setListening: (on) async {
        await container.read(backgroundCoordinatorProvider).setEnabled(on);
      },
    );
    await tray.init(iconPath: 'assets/desktop/tray.png');
    if (overlay!.window case final WindowManagerOverlayWindow w) {
      w.returnToTray = tray.available;
    }
    // The menu's tick follows the switch in the window.
    container.listen(settingsProvider, (_, _) => tray.refresh());
    // The icon colour always tells what the assistant is doing; a short chime says "heard you".
    final chime = switch (platform) {
      HostPlatform.windows => WindowsPcmPlayer(),
      _ => ProcessPcmPlayer(),
    };
    final chimeData = chimePcm();
    var lastPhase = AssistantPhase.ready;
    void syncTray() {
      final on = container.read(settingsProvider).value?.backgroundEnabled;
      final phase = container.read(assistantControllerProvider).phase;
      final s = on != true
          ? TrayState.off
          : switch (phase) {
              AssistantPhase.listening => TrayState.heard,
              AssistantPhase.processing => TrayState.busy,
              _ => TrayState.armed,
            };
      unawaited(tray.setState(s));
      if (phase == AssistantPhase.listening &&
          lastPhase != AssistantPhase.listening &&
          on == true) {
        unawaited(chime.play(chimeData, 22050));
      }
      lastPhase = phase;
    }

    container.listen(assistantControllerProvider, (_, _) => syncTray());
    container.listen(settingsProvider, (_, _) => syncTray());
    syncTray();
  }
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const YordamchiApp(home: LaunchGate(home: AssistantPage())),
    ),
  );
}

/// Desktop: everything the app prints also goes to `koma_asist.log` in the app's data folder
/// (Linux: ~/.local/share/uz.yordamchi.yordamchi/), so a problem can be looked at afterwards.
Future<void> _logToFile() async {
  try {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}koma_asist.log');
    if (file.existsSync() && file.lengthSync() > 512 * 1024) {
      file.writeAsStringSync('');
    }
    final sink = file.openWrite(mode: FileMode.append);
    sink.writeln('--- ${DateTime.now().toIso8601String()} start');
    final DebugPrintCallback original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      original(message, wrapWidth: wrapWidth);
      sink.writeln(
        '${DateTime.now().toIso8601String().substring(11, 23)} $message',
      );
    };
  } on Object {
    // no log file: the app still works
  }
}
