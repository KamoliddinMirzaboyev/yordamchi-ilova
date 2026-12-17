/// Kinds of commands the assistant understands.
enum IntentType {
  call,
  sendMessage,
  readMessages,
  cancel,
  confirmYes,
  confirmNo,

  /// "birinchisi", "ikkinchisi", "2": picking one item of a list shown to the user.
  choose,

  /// "Telegramni och", "sozlamalarni och".
  openApp,

  /// "Rasmga ol": opens the camera ready for a photo.
  takePhoto,

  /// "Videoga ol": opens the camera ready for a video.
  recordVideo,
  unknown,
}

/// Result of parsing one utterance.
class Intent {
  const Intent(
    this.type, {
    this.contactQuery,
    this.messageText,
    this.choiceIndex,
    this.appQuery,
    this.confidence = 1,
    this.normalizedText = '',
  });

  final IntentType type;

  /// Contact words as spoken (normalized, suffixes still attached: "akamga").
  /// Pass it to ContactResolver; null means the user named nobody.
  final String? contactQuery;

  /// Text to send for [IntentType.sendMessage].
  final String? messageText;

  /// For [IntentType.openApp]: the app name as spoken (suffixes may still be attached).
  final String? appQuery;

  /// For [IntentType.choose]: 0-based position in the list, or -1 for "the last one".
  final int? choiceIndex;

  /// How sure the parser is about the command keywords, 0..1.
  /// 1 = exact keywords; lower when ASR typos had to be tolerated.
  final double confidence;

  /// The input after normalization (shown on the debug screen).
  final String normalizedText;

  @override
  bool operator ==(Object other) =>
      other is Intent &&
      other.type == type &&
      other.contactQuery == contactQuery &&
      other.messageText == messageText &&
      other.choiceIndex == choiceIndex &&
      other.appQuery == appQuery &&
      other.confidence == confidence &&
      other.normalizedText == normalizedText;

  @override
  int get hashCode => Object.hash(
    type,
    contactQuery,
    messageText,
    choiceIndex,
    appQuery,
    confidence,
    normalizedText,
  );

  @override
  String toString() =>
      'Intent($type, contact: $contactQuery, text: $messageText, choice: $choiceIndex, '
      'confidence: ${confidence.toStringAsFixed(2)})';
}
