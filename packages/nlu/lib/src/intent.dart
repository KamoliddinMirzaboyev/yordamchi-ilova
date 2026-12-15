/// Kinds of commands the assistant understands.
enum IntentType {
  call,
  sendMessage,
  readMessages,
  cancel,
  confirmYes,
  confirmNo,
  unknown,
}

/// Result of parsing one utterance.
class Intent {
  const Intent(
    this.type, {
    this.contactQuery,
    this.messageText,
    this.confidence = 1,
    this.normalizedText = '',
  });

  final IntentType type;

  /// Contact words as spoken (normalized, suffixes still attached: "akamga").
  /// Pass it to ContactResolver; null means the user named nobody.
  final String? contactQuery;

  /// Text to send for [IntentType.sendMessage].
  final String? messageText;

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
      other.confidence == confidence &&
      other.normalizedText == normalizedText;

  @override
  int get hashCode =>
      Object.hash(type, contactQuery, messageText, confidence, normalizedText);

  @override
  String toString() =>
      'Intent($type, contact: $contactQuery, text: $messageText, '
      'confidence: ${confidence.toStringAsFixed(2)})';
}
