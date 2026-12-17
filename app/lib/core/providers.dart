import 'package:asr/asr.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nlu/nlu.dart';

import 'alias_store.dart';
import 'audio_source.dart';
import 'background_bridge.dart';
import 'dialer.dart';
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
