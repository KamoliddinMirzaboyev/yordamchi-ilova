import 'dart:typed_data';

/// One recognition update.
class AsrResult {
  const AsrResult({
    required this.text,
    required this.isFinal,
    required this.at,
    this.endOfTurn = false,
  });

  /// Everything recognized so far in this session.
  final String text;

  /// False while the speaker is still talking (text may change).
  final bool isFinal;

  /// True when the engine decided the speaker finished the sentence.
  final bool endOfTurn;

  /// Time since [SpeechRecognizer.start]. Used for the latency debug screen.
  final Duration at;

  @override
  String toString() =>
      'AsrResult("$text", final: $isFinal, eou: $endOfTurn, at: ${at.inMilliseconds} ms)';
}

/// Streaming speech recognizer. Loads its model once and keeps it warm.
///
/// The engine behind this interface (TinyASR, GPL-3.0) can be swapped for
/// sherpa-onnx or Whisper without touching the rest of the app.
abstract interface class SpeechRecognizer {
  /// Loads the model. Call once at startup, not per command.
  Future<void> init();

  /// Starts a session and returns its results. Feed 16 kHz mono float PCM
  /// (range -1..1) through [pushAudio]. The stream ends after [finish].
  ///
  /// [language] is an engine-specific language/script code (TinyASR: `uz-Cyrl`,
  /// `uz-Latn`, ...); null keeps the engine default.
  Stream<AsrResult> start({String? language});

  void pushAudio(Float32List pcm);

  /// Ends the session, flushes the last words and emits a final result.
  Future<void> finish();

  Future<void> dispose();
}
