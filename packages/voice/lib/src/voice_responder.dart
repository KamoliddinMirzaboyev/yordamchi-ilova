abstract interface class VoiceResponder {
  /// Speaks [text] and completes when playback ends.
  Future<void> speak(String text);

  Future<void> stop();
}
