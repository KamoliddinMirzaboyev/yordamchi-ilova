import 'desktop/desktop_autostart.dart';

import 'dart:io' show File, Platform;

import 'package:asr/asr.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nlu/nlu.dart';

import 'alias_store.dart';
import 'audio_source.dart';
import 'background_bridge.dart';
import 'dialer.dart';
import 'app_features.dart';
import 'online_info.dart';
import 'app_launcher.dart';

import 'package:voice/voice.dart';

import 'pcm_player.dart';
import 'piper_voice.dart';
import 'message_reader.dart';
import 'sms_sender.dart';
import 'system_controls.dart';
import 'contacts_repository.dart';
import 'desktop/desktop_app_launcher.dart';
import 'desktop/desktop_audio.dart';
import 'desktop/desktop_overlay.dart';
import 'desktop/desktop_stubs.dart';
import 'desktop/desktop_system_controls.dart';
import 'host_platform.dart';
import 'permissions.dart';
import 'settings_store.dart';

export 'host_platform.dart' show HostPlatform, hostPlatformProvider;

/// Where TinyASR's library is: Android loads it by name from the APK; the Linux bundle has it
/// in lib/ next to the executable, the Windows one next to yordamchi.exe.
String tinyAsrLibraryPath(HostPlatform platform) {
  switch (platform) {
    case HostPlatform.android:
      return 'libtinyasr.so';
    case HostPlatform.linux:
      final dir = File(Platform.resolvedExecutable).parent.path;
      final bundled = '$dir/lib/libtinyasr.so';
      return File(bundled).existsSync() ? bundled : 'libtinyasr.so';
    case HostPlatform.windows:
      final dir = File(Platform.resolvedExecutable).parent.path;
      final bundled = '$dir\\tinyasr.dll';
      return File(bundled).existsSync() ? bundled : 'tinyasr.dll';
  }
}

/// One recognizer for the whole app: the model is loaded once and kept warm.
/// Swap the engine here (sherpa-onnx, Whisper) without touching anything else.
final recognizerProvider = Provider<SpeechRecognizer>((ref) {
  final recognizer = TinyAsrRecognizer(
    libraryPath: tinyAsrLibraryPath(ref.watch(hostPlatformProvider)),
    loadAsrModel: () async =>
        (await rootBundle.load('assets/models/uz.tzf.gz')).buffer.asUint8List(),
    loadVadModel: () async =>
        (await rootBundle.load('assets/models/silero_vad.onnx.gz')).buffer
            .asUint8List(),
  );
  ref.onDispose(recognizer.dispose);
  return recognizer;
});

final audioSourceProvider = Provider<AudioSource>((ref) {
  final file = Platform.environment['KOMA_ASIST_AUDIO_FILE'];
  final platform = ref.watch(hostPlatformProvider);
  final AudioSource source = switch (platform) {
    _ when platform.isDesktop && file != null && file.isNotEmpty =>
      FileAudioSource(file),
    HostPlatform.linux => ProcessAudioSource(),
    HostPlatform.android || HostPlatform.windows => RecordAudioSource(),
  };
  ref.onDispose(source.dispose);
  return source;
});

final permissionsProvider = Provider<PermissionsGateway>(
  (ref) => ref.watch(hostPlatformProvider).isDesktop
      ? const DesktopPermissionsGateway()
      : SystemPermissionsGateway(),
);

final intentParserProvider = Provider<IntentParser>(
  (ref) => const IntentParser(),
);

final contactsRepositoryProvider = Provider<ContactsRepository>(
  (ref) => ref.watch(hostPlatformProvider).isDesktop
      ? const NoContactsRepository()
      : DeviceContactsRepository(),
);

final aliasStoreProvider = Provider<AliasStore>(
  (ref) => SharedPrefsAliasStore(),
);

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SharedPrefsSettingsStore(),
);

/// The assistant card over other windows (laptop). `main()` gives it the real window.
final desktopOverlayProvider = Provider<DesktopOverlay>((ref) {
  final overlay = DesktopOverlay();
  ref.onDispose(overlay.dispose);
  return overlay;
});

/// Start at login (hidden in the tray). Desktop only.
final desktopAutostartProvider = Provider<DesktopAutostart>(
  (ref) => switch (ref.watch(hostPlatformProvider)) {
    HostPlatform.linux => LinuxAutostart(),
    HostPlatform.windows => WindowsAutostart(),
    HostPlatform.android => const NoAutostart(),
  },
);

final backgroundBridgeProvider = Provider<BackgroundBridge>((ref) {
  if (ref.watch(hostPlatformProvider).isDesktop) {
    final bridge = DesktopCardBridge(ref.watch(desktopOverlayProvider));
    ref.onDispose(bridge.dispose);
    return bridge;
  }
  return MethodChannelBackgroundBridge();
});

final dialerProvider = Provider<Dialer>(
  (ref) => ref.watch(hostPlatformProvider).isDesktop
      ? const NoDialer()
      : MethodChannelDialer(),
);

/// The current time; tests replace it.
/// Weather and exchange rates: the only online part of the app.
final onlineInfoProvider = Provider<OnlineInfo>((ref) => HttpOnlineInfo());

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
final featuresProvider = FutureProvider<AppFeatures>(
  (ref) => AppFeatures.load(desktop: ref.watch(hostPlatformProvider).isDesktop),
);

/// The short "ting" played when the wake word is caught (the laptop plays its own, see main.dart).
final chimeProvider = Provider<PcmPlayer?>(
  (ref) => ref.watch(hostPlatformProvider) == HostPlatform.android
      ? MethodChannelPcmPlayer()
      : null,
);

final voiceProvider = Provider<VoiceResponder>(
  (ref) => PiperVoiceResponder(
    player: switch (ref.watch(hostPlatformProvider)) {
      HostPlatform.android => MethodChannelPcmPlayer(),
      HostPlatform.linux => ProcessPcmPlayer(),
      HostPlatform.windows => WindowsPcmPlayer(),
    },
  ),
);
final appLauncherProvider = Provider<AppLauncher>(
  (ref) => switch (ref.watch(hostPlatformProvider)) {
    HostPlatform.android => MethodChannelAppLauncher(),
    HostPlatform.linux => LinuxAppLauncher(),
    HostPlatform.windows => WindowsAppLauncher(),
  },
);
final systemControlsProvider = Provider<SystemControls>(
  (ref) => switch (ref.watch(hostPlatformProvider)) {
    HostPlatform.android => MethodChannelSystemControls(),
    HostPlatform.linux => LinuxSystemControls(),
    HostPlatform.windows => WindowsSystemControls(),
  },
);
final messageReaderProvider = Provider<MessageReader>(
  (ref) => ref.watch(hostPlatformProvider).isDesktop
      ? const NoMessageReader()
      : MethodChannelMessageReader(),
);
final smsSenderProvider = Provider<SmsSender>(
  (ref) => ref.watch(hostPlatformProvider).isDesktop
      ? const NoSmsSender()
      : MethodChannelSmsSender(),
);

/// Whether the app screen is in front of the user. The card over other apps is only needed when it is not.
/// Overridden in tests (there is no widgets binding in plain unit tests).
final appVisibleProvider = Provider<bool Function()>((ref) {
  if (ref.watch(hostPlatformProvider).isDesktop) {
    // A laptop: the window counts as "in front" only while it has the focus and is not
    // the small card.
    final overlay = ref.watch(desktopOverlayProvider);
    return () => overlay.mainWindowVisible;
  }
  return () {
    try {
      return WidgetsBinding.instance.lifecycleState ==
          AppLifecycleState.resumed;
    } on Object {
      return false;
    }
  };
});

/// How long the result stays on the card over other apps before it fades.
final overlayLingerProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 3500),
);
