abstract interface class VoiceResponder {
  /// Speaks [text] and completes when playback ends.
  Future<void> speak(String text);

  Future<void> stop();

  /// Prepares the voice and the given short phrases so that they start without delay.
  Future<void> warmUp(Iterable<String> phrases);
}
