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
  const Intent(this.type, {this.contactQuery, this.messageText});

  final IntentType type;

  /// Raw contact words (already normalized, suffixes not stripped yet).
  final String? contactQuery;

  /// Text to send for [IntentType.sendMessage].
  final String? messageText;

  @override
  String toString() =>
      'Intent($type, contact: $contactQuery, text: $messageText)';
}
