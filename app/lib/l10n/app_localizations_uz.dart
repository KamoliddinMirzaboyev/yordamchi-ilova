// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get appTitle => 'Yordamchi';

  @override
  String get statusLoadingModel => 'Model yuklanmoqda…';

  @override
  String get statusReady => 'Tayyor. Mikrofon tugmasini bosing';

  @override
  String get statusListening => 'Eshityapman…';

  @override
  String get statusProcessing => 'Tahlil qilinmoqda…';

  @override
  String get micStart => 'Gapirish';

  @override
  String get micStop => 'To\'xtatish';

  @override
  String get micButtonHint => 'Buyruq berish uchun bosing';

  @override
  String get transcriptTitle => 'Aytilgan gap';

  @override
  String get transcriptEmpty => 'Hali hech narsa aytilmadi';

  @override
  String get intentTitle => 'Tushunilgan buyruq';

  @override
  String get intentCall => 'Qo\'ng\'iroq qilish';

  @override
  String get intentSendMessage => 'Xabar yuborish';

  @override
  String get intentReadMessages => 'Xabarlarni o\'qish';

  @override
  String get intentCancel => 'Bekor qilish';

  @override
  String get intentConfirmYes => 'Ha';

  @override
  String get intentConfirmNo => 'Yo\'q';

  @override
  String get intentUnknown => 'Tushunmadim';

  @override
  String get contactLabel => 'Kontakt';

  @override
  String get messageLabel => 'Xabar matni';

  @override
  String get confidenceLabel => 'Ishonch';

  @override
  String latencyLabel(int ms) {
    return 'Kechikish: $ms ms';
  }

  @override
  String get micPermissionTitle => 'Mikrofonga ruxsat kerak';

  @override
  String get micPermissionBody =>
      'Buyruqlaringizni eshitish uchun Yordamchi mikrofondan foydalanadi. Ovoz telefondan chiqib ketmaydi.';

  @override
  String get micPermissionDeniedForever =>
      'Ruxsat rad etilgan. Sozlamalarda mikrofonni yoqing.';

  @override
  String get micPermissionGrant => 'Ruxsat berish';

  @override
  String get openSettings => 'Sozlamalarni ochish';

  @override
  String modelLoadError(String error) {
    return 'Modelni yuklab bo\'lmadi: $error';
  }

  @override
  String get retry => 'Qayta urinish';

  @override
  String recordingError(String error) {
    return 'Mikrofonni ochib bo\'lmadi: $error';
  }
}
