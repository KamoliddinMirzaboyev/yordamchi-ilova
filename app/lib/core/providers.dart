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
import 'app_launcher.dart';

import 'package:voice/voice.dart';

import 'piper_voice.dart';
import 'message_reader.dart';
import 'sms_sender.dart';
import 'system_controls.dart';
import 'contacts_repository.dart';
import 'permissions.dart';
import 'settings_store.dart';

/// One recognizer for the whole app: the model is loaded once and kept warm.
/// Swap the engine here (sherpa-onnx, Whisper) without touching anything else.
final recognizerProvider = Provider<SpeechRecognizer>((ref) {
  final recognizer = TinyAsrRecognizer(
    libraryPath: 'libtinyasr.so',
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
  final source = RecordAudioSource();
  ref.onDispose(source.dispose);
  return source;
});

final permissionsProvider = Provider<PermissionsGateway>(
  (ref) => SystemPermissionsGateway(),
);

final intentParserProvider = Provider<IntentParser>(
  (ref) => const IntentParser(),
);

final contactsRepositoryProvider = Provider<ContactsRepository>(
  (ref) => DeviceContactsRepository(),
);

final aliasStoreProvider = Provider<AliasStore>(
  (ref) => SharedPrefsAliasStore(),
);

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SharedPrefsSettingsStore(),
);

final backgroundBridgeProvider = Provider<BackgroundBridge>(
  (ref) => MethodChannelBackgroundBridge(),
);

final dialerProvider = Provider<Dialer>((ref) => MethodChannelDialer());

/// The current time; tests replace it.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
final featuresProvider = FutureProvider<AppFeatures>(
  (ref) => AppFeatures.load(),
);
final voiceProvider = Provider<VoiceResponder>((ref) => PiperVoiceResponder());
final appLauncherProvider = Provider<AppLauncher>(
  (ref) => MethodChannelAppLauncher(),
);
final systemControlsProvider = Provider<SystemControls>(
  (ref) => MethodChannelSystemControls(),
);
final messageReaderProvider = Provider<MessageReader>(
  (ref) => MethodChannelMessageReader(),
);
final smsSenderProvider = Provider<SmsSender>(
  (ref) => MethodChannelSmsSender(),
);

/// Whether the app screen is in front of the user. The card over other apps is only needed when it is not.
/// Overridden in tests (there is no widgets binding in plain unit tests).
final appVisibleProvider = Provider<bool Function()>((ref) {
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
