import 'prayer_times.dart' show Prayer;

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

  /// "Ovozsiz rejimga o'tkaz" / "bezzvukdan chiqar": [Intent.turnOn] = silent on.
  silentMode,

  /// "Chrome'ni yop": quit the named app(s) (a laptop; [Intent.appQuery] may hold several).
  closeApp,

  /// "Skrinshot olib qo'y": the screen is saved as a picture.
  screenshot,

  /// "Soat 8 da dars qilishim kerak": a notification at that time. [Intent.hour], [Intent.minute],
  /// [Intent.dayPeriod], [Intent.dayOffset] (1 = tomorrow) and the text in [Intent.messageText].
  setReminder,

  /// "24 butun 9 dollar so'mda qancha": [Intent.amount], [Intent.currency], [Intent.toCurrency].
  convertCurrency,

  /// "Ob-havo qanday", "ertaga ob-havo": [Intent.dayOffset].
  tellWeather,

  /// "Namoz vaqti", "shom qachon": [Intent.prayer] (null = all of them / the next one).
  tellPrayer,

  /// "YouTubedan Sherali Jo'rayevni qo'yib ber": [Intent.searchQuery].
  playVideo,

  /// "kun.uz ni och", "Chrome'da Gmailni och": [Intent.searchQuery] holds the address ("kun.uz").
  openWebsite,

  /// "Desktop papkasini och", "Loyihalar papkasini och": [Intent.searchQuery] holds the folder name.
  openFolder,

  /// "Google'da ob-havoni qidir", "Toshkent ob-havosini qidirib ber": [Intent.searchQuery].
  webSearch,
  unknown,
}

/// Half of the day said with an alarm time ("ertalab", "kechqurun").
enum DayPeriod { morning, evening }

/// Things the phone can switch on or off.
enum SystemTarget { wifi, bluetooth, hotspot, mobileData, flashlight }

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
    this.amount,
    this.phoneNumber,
    this.currency,
    this.toCurrency,
    this.dayOffset,
    this.prayer,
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

  /// For [IntentType.convertCurrency]: how much of [currency] (1 when only the rate is asked),
  /// converted to [toCurrency]. Codes: USD, EUR, RUB, KZT, CNY, GBP, UZS.
  final double? amount;

  /// For [IntentType.call]: a number the user dictated (digits, 9 or 12 long) instead of a name.
  final String? phoneNumber;
  final String? currency;
  final String? toCurrency;

  /// For [IntentType.tellWeather]: 0 = today, 1 = tomorrow.
  final int? dayOffset;

  /// For [IntentType.tellPrayer]: one prayer, or null for the whole day / the next one.
  final Prayer? prayer;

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
      other.amount == amount &&
      other.phoneNumber == phoneNumber &&
      other.currency == currency &&
      other.toCurrency == toCurrency &&
      other.dayOffset == dayOffset &&
      other.prayer == prayer &&
      other.confidence == confidence &&
      other.normalizedText == normalizedText;

  @override
  int get hashCode => Object.hashAll([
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
    amount,
    phoneNumber,
    currency,
    toCurrency,
    dayOffset,
    prayer,
    confidence,
    normalizedText,
  ]);

  @override
  String toString() =>
      'Intent($type, contact: $contactQuery, text: $messageText, choice: $choiceIndex, '
      'confidence: ${confidence.toStringAsFixed(2)})';
}
