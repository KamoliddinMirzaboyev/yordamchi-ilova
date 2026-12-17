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

  /// "Soat nechi?"
  tellTime,

  /// "Bugun sana qaysi?", "Bugun qaysi kun?"
  tellDate,

  /// Wi-Fi, Bluetooth, hotspot, flashlight: on or off (see [Intent.systemTarget], [Intent.turnOn]).
  systemToggle,

  /// "Telefonni qulfla".
  lockScreen,

  /// "Rasmga ol": opens the camera ready for a photo.
  takePhoto,

  /// "Videoga ol": opens the camera ready for a video.
  recordVideo,

  /// "6 ga budilnik qo'y": see [Intent.hour], [Intent.minute], [Intent.afterMinutes].
  setAlarm,

  /// "Barcha ilovalarni yop".
  closeApps,

  /// "YouTubedan Sherali Jo'rayevni qo'yib ber": [Intent.searchQuery].
  playVideo,
  unknown,
}

/// Half of the day said with an alarm time ("ertalab", "kechqurun").
enum DayPeriod { morning, evening }

/// Things the phone can switch on or off.
enum SystemTarget { wifi, bluetooth, hotspot, flashlight }

/// Result of parsing one utterance.
class Intent {
  const Intent(
    this.type, {
    this.contactQuery,
    this.messageText,
    this.choiceIndex,
    this.appQuery,
    this.systemTarget,
    this.turnOn,
    this.count,
    this.hour,
    this.minute,
    this.dayPeriod,
    this.afterMinutes,
    this.searchQuery,
    this.messageApp,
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

  final SystemTarget? systemTarget;

  /// For [IntentType.readMessages]: how many messages (1 = only the latest).
  final int? count;

  /// For [IntentType.systemToggle]: true = on, false = off, null = not said.
  final bool? turnOn;

  /// For [IntentType.choose]: 0-based position in the list, or -1 for "the last one".
  final int? choiceIndex;

  /// For [IntentType.setAlarm]: the spoken time ("6" = 6:00 or 18:00, see nextAlarm).
  final int? hour;
  final int? minute;
  final DayPeriod? dayPeriod;

  /// For [IntentType.setAlarm]: "10 minutdan keyin" (then hour/minute are null).
  final int? afterMinutes;

  /// For [IntentType.playVideo]: what to search for.
  final String? searchQuery;

  /// For [IntentType.sendMessage]: "telegram" when the text goes through Telegram, else SMS.
  final String? messageApp;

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
      other.systemTarget == systemTarget &&
      other.turnOn == turnOn &&
      other.count == count &&
      other.hour == hour &&
      other.minute == minute &&
      other.dayPeriod == dayPeriod &&
      other.afterMinutes == afterMinutes &&
      other.searchQuery == searchQuery &&
      other.messageApp == messageApp &&
      other.confidence == confidence &&
      other.normalizedText == normalizedText;

  @override
  int get hashCode => Object.hash(
    type,
    contactQuery,
    messageText,
    choiceIndex,
    appQuery,
    systemTarget,
    turnOn,
    count,
    hour,
    minute,
    dayPeriod,
    afterMinutes,
    searchQuery,
    messageApp,
    confidence,
    normalizedText,
  );

  @override
  String toString() =>
      'Intent($type, contact: $contactQuery, text: $messageText, choice: $choiceIndex, '
      'confidence: ${confidence.toStringAsFixed(2)})';
}
