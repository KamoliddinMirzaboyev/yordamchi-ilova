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

  @override
  String get aliasesTitle => 'Taxalluslar';

  @override
  String get aliasesTooltip => 'Taxalluslar';

  @override
  String get aliasesEmptyTitle => 'Taxalluslar hali yo\'q';

  @override
  String get aliasesEmptyBody =>
      'Masalan: \"akam\", \"onam\", \"ishxona\". \"Akamga telefon qil\" desangiz, Yordamchi kerakli kontaktni topadi.';

  @override
  String get aliasAdd => 'Taxallus qo\'shish';

  @override
  String get aliasFieldLabel => 'Taxallus';

  @override
  String get aliasFieldHint => 'masalan: akam';

  @override
  String get aliasSearchLabel => 'Kontaktni qidirish';

  @override
  String get aliasSave => 'Saqlash';

  @override
  String get aliasDelete => 'O\'chirish';

  @override
  String get aliasDeleted => 'Taxallus o\'chirildi';

  @override
  String get aliasContactMissing => 'Kontakt topilmadi';

  @override
  String get aliasContactsHidden => 'Kontaktlarga ruxsat berilmagan';

  @override
  String get aliasPickContact => 'Kontaktni tanlang';

  @override
  String get aliasNoContacts => 'Kontaktlar topilmadi';

  @override
  String get contactsPermissionTitle => 'Kontaktlarga ruxsat kerak';

  @override
  String get contactsPermissionBody =>
      'Taxallusni kontaktga bog\'lash uchun kontaktlar ro\'yxati kerak. U telefondan chiqib ketmaydi.';

  @override
  String contactsLoadError(String error) {
    return 'Kontaktlarni o\'qib bo\'lmadi: $error';
  }

  @override
  String get settingsTitle => 'Sozlamalar';

  @override
  String get settingsTooltip => 'Sozlamalar';

  @override
  String get settingsSectionRecognition => 'Nutqni tanish';

  @override
  String get settingsLanguage => 'Tanish yozuvi';

  @override
  String get settingsLanguageCyrl => 'Kirill (tavsiya etiladi)';

  @override
  String get settingsLanguageLatn => 'Lotin';

  @override
  String get settingsLanguageLatinRussian => 'Lotin, ruscha so\'zlar bilan';

  @override
  String get settingsLanguageHelp =>
      'Yozuv o\'zgartirilsa, keyingi buyruqdan boshlab amal qiladi.';

  @override
  String get settingsAutoStop => 'Gap tugaganda o\'zi to\'xtasin';

  @override
  String get settingsAutoStopHelp =>
      'O\'chirilsa, to\'xtatish uchun tugmani o\'zingiz bosasiz.';

  @override
  String get settingsSectionDisplay => 'Ko\'rinish';

  @override
  String get settingsDebugInfo => 'Texnik ma\'lumotlar';

  @override
  String get settingsDebugInfoHelp =>
      'Buyruq ostida ishonch darajasi va kechikishni ko\'rsatadi.';

  @override
  String get settingsSectionPermissions => 'Ruxsatlar';

  @override
  String get permissionMicrophone => 'Mikrofon';

  @override
  String get permissionContacts => 'Kontaktlar';

  @override
  String get permissionGranted => 'Berilgan';

  @override
  String get permissionDenied => 'Berilmagan';

  @override
  String get permissionDeniedForever => 'Rad etilgan: Sozlamalarda yoqing';

  @override
  String get settingsSectionAbout => 'Ilova haqida';

  @override
  String get settingsAboutOffline =>
      'Hamma narsa telefonning o\'zida ishlaydi: ovoz va kontaktlar internetga chiqmaydi.';

  @override
  String get settingsAboutLicense =>
      'Nutqni tanish: TinyASR (GPL-3.0 litsenziyasi).';

  @override
  String get permissionNotifications => 'Bildirishnomalar';

  @override
  String get settingsSectionBackground => 'Fonda ishlash';

  @override
  String get settingsBackground => 'Ilova yopiq bo\'lganda ham ishlasin';

  @override
  String get settingsBackgroundHelp =>
      'Doimiy bildirishnoma ko\'rinadi. Buyruqni bildirishnomadagi \"Gapirish\" tugmasi, tezkor sozlamalardagi \"Yordamchi\" tugmasi yoki quloqchin tugmasi bilan boshlaysiz.';

  @override
  String get settingsBackgroundNeedsMic =>
      'Fonda ishlash uchun mikrofon ruxsati kerak.';

  @override
  String get settingsBattery => 'Batareya tejash rejimi';

  @override
  String get settingsBatteryHelp =>
      'Telefon fondagi ilovalarni to\'xtatib qo\'ymasligi uchun Yordamchini istisnolar ro\'yxatiga qo\'shing.';

  @override
  String get permissionPhone => 'Qo\'ng\'iroq qilish';

  @override
  String callConfirm(String name) {
    return '$name — qo\'ng\'iroq qilaymi?';
  }

  @override
  String get callChoose => 'Qaysi biriga qo\'ng\'iroq qilay?';

  @override
  String get callNotFound => 'Kontaktlar orasidan topa olmadim.';

  @override
  String get callNoQuery => 'Kimga qo\'ng\'iroq qilish kerak?';

  @override
  String callNoNumber(String name) {
    return '$name uchun raqam yo\'q.';
  }

  @override
  String get callNeedsContacts => 'Kontaktlarni o\'qish uchun ruxsat kerak.';

  @override
  String get callNeedsPhone => 'Qo\'ng\'iroq qilish uchun ruxsat kerak.';

  @override
  String callDialed(String name) {
    return '$name ga qo\'ng\'iroq qilinmoqda…';
  }

  @override
  String get callFailed => 'Qo\'ng\'iroqni boshlab bo\'lmadi.';

  @override
  String get callYes => 'Ha';

  @override
  String get callNo => 'Yo\'q';

  @override
  String statusArmed(String name) {
    return '«Hey $name» deb ayting';
  }

  @override
  String get settingsSectionWake => 'Chaqirish';

  @override
  String settingsWakeEnabled(String name) {
    return '«Hey $name» deb chaqirish';
  }

  @override
  String get settingsWakeHelp =>
      'Fonda ishlash yoqilgan bo\'lsa, Yordamchi doim eshitib turadi va chaqiriq so\'zini kutadi. Bu batareyani ko\'proq sarflaydi.';

  @override
  String get settingsWakeName => 'Chaqiriq nomi';

  @override
  String get wakeNameDialogTitle => 'Chaqiriq nomini kiriting';

  @override
  String get wakeNameHint => 'Masalan: Jimi';

  @override
  String get wakeNameInvalid => '3-20 ta harf, bitta so\'z bo\'lsin.';

  @override
  String get wakeSave => 'Saqlash';

  @override
  String get wakeCancel => 'Bekor qilish';

  @override
  String get overlayHint => 'Gapiring…';

  @override
  String get settingsOverlay => 'Boshqa ilovalar ustida ko\'rsatish';

  @override
  String get settingsOverlayHelp =>
      '«Hey Jimi» deganingizda ekranda kichik oyna chiqadi va aytganlaringiz yoziladi.';

  @override
  String get overlayGranted => 'Yoqilgan';

  @override
  String get overlayDenied => 'O\'chiq. Ochish uchun bosing';

  @override
  String get intentChoose => 'Tanlash';

  @override
  String get smsAskContact => 'Kimga yozay?';

  @override
  String smsAskBody(String name) {
    return '$name ga nima deb yozay?';
  }

  @override
  String smsConfirm(String name, String text) {
    return '$name ga «$text» deb yuboraymi?';
  }

  @override
  String get smsChoose => 'Qaysi biriga yozay?';

  @override
  String smsSent(String name, String text) {
    return '$name ga yuborildi: «$text»';
  }

  @override
  String get smsFailed => 'Xabarni yuborib bo\'lmadi.';

  @override
  String get smsNeedsPermission => 'Xabar yuborish uchun ruxsat kerak.';

  @override
  String get intentOpenApp => 'Ilovani ochish';

  @override
  String get intentTakePhoto => 'Rasmga olish';

  @override
  String get intentRecordVideo => 'Videoga olish';

  @override
  String get appAsk => 'Qaysi ilovani ochay?';

  @override
  String appOpened(String name) {
    return '$name ochilmoqda…';
  }

  @override
  String appNotFound(String name) {
    return '«$name» ilovasini topa olmadim.';
  }

  @override
  String get appFailed => 'Ochib bo\'lmadi.';

  @override
  String get cameraPhoto => 'Kamera ochildi — rasmga oling.';

  @override
  String get cameraVideo => 'Kamera ochildi — videoni boshlang.';

  @override
  String get intentSystemToggle => 'Telefon sozlamasi';

  @override
  String get intentLockScreen => 'Telefonni qulflash';

  @override
  String get flashOn => 'Chiroq yoqildi.';

  @override
  String get flashOff => 'Chiroq o\'chirildi.';

  @override
  String get flashFailed => 'Chiroqni yoqib bo\'lmadi.';

  @override
  String get panelWifiOn => 'Wi-Fi ni yoqing — panel ochildi.';

  @override
  String get panelWifiOff => 'Wi-Fi ni o\'chiring — panel ochildi.';

  @override
  String get panelBluetoothOn => 'Bluetooth ni yoqing — sozlamalar ochildi.';

  @override
  String get panelBluetoothOff =>
      'Bluetooth ni o\'chiring — sozlamalar ochildi.';

  @override
  String get panelHotspotOn => 'Faol nuqtani yoqing — sozlamalar ochildi.';

  @override
  String get panelHotspotOff => 'Faol nuqtani o\'chiring — sozlamalar ochildi.';

  @override
  String get panelFailed => 'Sozlamalarni ochib bo\'lmadi.';

  @override
  String get locked => 'Telefon qulflandi.';

  @override
  String get lockNeedsAdmin =>
      'Qulflash uchun bir marta ruxsat bering: ochilgan oynada «Yoqish» ni bosing.';

  @override
  String get lockFailed => 'Telefonni qulflab bo\'lmadi.';

  @override
  String get noMessages =>
      'Xabar topilmadi. Faqat ilova yoqilgandan keyin kelgan xabarlar ko\'rinadi.';

  @override
  String get needsListener =>
      'Xabarlarni o\'qish uchun «Yordamchi» ga bildirishnomalarga ruxsat bering: ochilgan ro\'yxatda uni yoqing.';

  @override
  String get settingsVoice => 'Ovozli javob';

  @override
  String get settingsVoiceHelp =>
      'Yordamchi javoblarini o\'zbekcha ovozda aytib beradi (internetsiz).';

  @override
  String get intentTellTime => 'Soat nechi';

  @override
  String get intentTellDate => 'Bugungi sana';

  @override
  String get wakeGreeting => 'Sizni eshityapman';

  @override
  String get onbTitle => 'Ruxsatlar';

  @override
  String get onbIntro =>
      'Yordamchi to\'liq ishlashi uchun quyidagi ruxsatlar kerak. Hammasini birdan bering — keyin sozlamalardan o\'zgartirish mumkin.';

  @override
  String get onbGrantAll => 'Hammasiga ruxsat berish';

  @override
  String get onbDone => 'Tayyor';

  @override
  String get onbSkip => 'Keyinroq';

  @override
  String get onbGranted => 'Berilgan';

  @override
  String get onbGive => 'Berish';

  @override
  String get onbMic => 'Mikrofon';

  @override
  String get onbMicWhy => 'Buyruqlarni eshitish uchun.';

  @override
  String get onbContacts => 'Kontaktlar';

  @override
  String get onbContactsWhy => 'Ism bo\'yicha qo\'ng\'iroq va xabar uchun.';

  @override
  String get onbPhone => 'Qo\'ng\'iroq qilish';

  @override
  String get onbPhoneWhy => '«Akamga qo\'ng\'iroq qil» uchun.';

  @override
  String get onbSms => 'SMS yuborish';

  @override
  String get onbSmsWhy =>
      '«Ketyapman deb sms yoz» uchun. Xabarlarni o\'qimaydi.';

  @override
  String get onbNotifications => 'Bildirishnomalar';

  @override
  String get onbNotificationsWhy => 'Fonda ishlayotganini ko\'rsatish uchun.';

  @override
  String get onbOverlay => 'Boshqa ilovalar ustida ko\'rsatish';

  @override
  String get onbOverlayWhy =>
      '«Hey Jimi» desangiz kichik oyna chiqishi va ilovalarni fondan ochish uchun.';

  @override
  String get onbBattery => 'Batareya cheklovisiz ishlash';

  @override
  String get onbBatteryWhy =>
      'Android ilovani uxlatib qo\'ymasligi uchun. Samsungda: Sozlamalar → Batareya → Fon cheklovlari → «Uxlamaydigan ilovalar» ga ham qo\'shing.';

  @override
  String get onbListener => 'Xabarlarni o\'qish (bildirishnomalar orqali)';

  @override
  String get onbListenerWhy => '«Telegramdan kelgan xabarni o\'qi» uchun.';

  @override
  String get onbAdmin => 'Telefonni qulflash';

  @override
  String get onbAdminWhy =>
      '«Telefonni qulfla» uchun. Faqat ekranni qulflaydi.';
}
