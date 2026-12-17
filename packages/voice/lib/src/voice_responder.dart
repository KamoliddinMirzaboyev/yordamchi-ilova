abstract interface class VoiceResponder {
  /// Speaks [text] and completes when playback ends.
  Future<void> speak(String text);

  Future<void> stop();

  /// Speaking speed: 1.0 is normal, 1.3 faster, 0.8 slower.
  set speed(double value);

  /// Prepares the voice and the given short phrases so that they start without delay.
  Future<void> warmUp(Iterable<String> phrases);
}
