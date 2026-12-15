/// One recognition update.
class AsrResult {
  const AsrResult({required this.text, required this.isFinal});

  final String text;
  final bool isFinal;
}

/// Streaming speech recognizer. Loads its model once and keeps it warm.
abstract interface class SpeechRecognizer {
  /// Loads the model. Call once at startup, not per command.
  Future<void> init();

  /// Starts a session; feed 16 kHz mono float PCM through [pushAudio].
  Stream<AsrResult> start();

  void pushAudio(List<double> pcm);

  /// Ends the session and flushes the final result.
  Future<void> finish();

  Future<void> dispose();
}
