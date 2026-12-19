// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get appTitle => 'Koma Asist';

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
      'Buyruqlaringizni eshitish uchun Koma Asist mikrofondan foydalanadi. Ovoz telefondan chiqib ketmaydi.';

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
      'Masalan: \"akam\", \"onam\", \"ishxona\". \"Akamga telefon qil\" desangiz, Koma Asist kerakli kontaktni topadi.';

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
      'Doimiy bildirishnoma ko\'rinadi. Buyruqni bildirishnomadagi \"Gapirish\" tugmasi, tezkor sozlamalardagi \"Koma Asist\" tugmasi yoki quloqchin tugmasi bilan boshlaysiz.';

  @override
  String get settingsBackgroundNeedsMic =>
      'Fonda ishlash uchun mikrofon ruxsati kerak.';

  @override
  String get settingsBattery => 'Batareya tejash rejimi';

  @override
  String get settingsBatteryHelp =>
      'Telefon fondagi ilovalarni to\'xtatib qo\'ymasligi uchun Koma Asistni istisnolar ro\'yxatiga qo\'shing.';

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
      'Fonda ishlash yoqilgan bo\'lsa, Koma Asist doim eshitib turadi va chaqiriq so\'zini kutadi. Bu batareyani ko\'proq sarflaydi.';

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
  String get panelDataOn => 'Mobil internetni yoqing — sozlamalar ochildi.';

  @override
  String get panelDataOff =>
      'Mobil internetni o\'chiring — sozlamalar ochildi.';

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
      'Xabarlarni o\'qish uchun «Koma Asist» ga bildirishnomalarga ruxsat bering: ochilgan ro\'yxatda uni yoqing.';

  @override
  String get settingsVoice => 'Ovozli javob';

  @override
  String get settingsVoiceHelp =>
      'Koma Asist javoblarini o\'zbekcha ovozda aytib beradi (internetsiz).';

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
      'Koma Asist to\'liq ishlashi uchun quyidagi ruxsatlar kerak. Hammasini birdan bering — keyin sozlamalardan o\'zgartirish mumkin.';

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
      'Android ilovani uxlatib qo\'ymasligi uchun. Ochilgan sahifada: Batareya → «Cheklanmagan» ni tanlang.';

  @override
  String get onbListener => 'Xabarlarni o\'qish (bildirishnomalar orqali)';

  @override
  String get onbListenerWhy => '«Telegramdan kelgan xabarni o\'qi» uchun.';

  @override
  String get onbAdmin => 'Telefonni qulflash';

  @override
  String get onbAdminWhy =>
      '«Telefonni qulfla» uchun. Faqat ekranni qulflaydi.';

  @override
  String get onbAuto => 'Buyruqni oxiriga yetkazish (maxsus imkoniyatlar)';

  @override
  String get onbAutoWhy =>
      'Wi-Fi/Bluetoothni o\'zi yoqib-o\'chiradi, Telegramda «Yuborish»ni o\'zi bosadi, YouTube\'da qo\'shiqni o\'zi qo\'yadi. Ro\'yxatdan «Koma Asist»ni tanlab, yoqing.';

  @override
  String get smsComposeOpened =>
      'SMS ilovasi ochildi — «Yuborish» tugmasini bosing.';

  @override
  String get lockUnavailable =>
      'Bu versiyada telefonni qulflash yo\'q. Yoqish tugmasini bosing.';

  @override
  String get settingsVoiceSpeed => 'Ovoz tezligi';

  @override
  String get settingsVoiceTry => 'Tinglash';

  @override
  String get settingsVoiceSample =>
      'Salom, men Koma Asistman. Sizni eshityapman.';

  @override
  String get helpTitle => 'Yordam';

  @override
  String get helpIntro =>
      'Koma Asist — internetsiz ishlaydigan o\'zbekcha ovozli yordamchi. «Hey Jimi» deng va buyruq bering.';

  @override
  String get helpHowTitle => 'Qanday ishlatiladi';

  @override
  String get helpHowBody =>
      '1. «Hey Jimi» deng (yoki katta mikrofon tugmasini bosing).\n2. Buyruqni ayting, masalan: «Akamga qo\'ng\'iroq qil».\n3. Gapingizni tugatib, 1 soniya jim turing — buyruq bajariladi.\n4. Kartochkaning tashqarisiga bossangiz, bekor bo\'ladi.\n5. Faqat «Hey Jimi» deb 4–5 soniya jim tursangiz, «Sizni eshityapman» deydi.';

  @override
  String get helpCallTitle => 'Qo\'ng\'iroq';

  @override
  String get helpCallBody =>
      '«Akamga qo\'ng\'iroq qil»\n«Anvarga telefon qil»\n«Dilshodni chaqir»\nIsm bir nechta bo\'lsa, ro\'yxat chiqadi: «birinchisi», «2», «oxirgisi» deb tanlang. Qo\'ng\'iroqdan oldin «Ha» yoki «Yo\'q» deb tasdiqlaysiz.';

  @override
  String get helpSmsTitle => 'SMS yuborish';

  @override
  String get helpSmsBody =>
      '«Muhammadjonga ketyapman deb sms yoz»\nYoki bosqichma-bosqich: «Sms yoz» → kimga → nima deb → «Ha».\nYuborishdan oldin har doim tasdiq so\'raydi.';

  @override
  String get helpReadTitle => 'Xabarlarni o\'qish';

  @override
  String get helpReadBody =>
      '«Oxirgi sms ni o\'qi»\n«Telegramdan kelgan xabarni o\'qi»\nBuning uchun bildirishnomalarga ruxsat kerak. Faqat ruxsatdan keyin kelgan xabarlar o\'qiladi.';

  @override
  String get helpAppsTitle => 'Ilovalar va kamera';

  @override
  String get helpAppsBody =>
      '«Telegramni och»\n«Sozlamalarni och»\n«Kamerani och»\n«Rasmga ol» yoki «Videoga ol» — kamera tayyor holda ochiladi, tugmani o\'zingiz bosasiz.';

  @override
  String get helpPhoneTitle => 'Telefon boshqaruvi';

  @override
  String get helpPhoneBody =>
      '«Fonarni yoq» / «Fonarni o\'chir»\n«Wi-Fi ni yoq», «Bluetoothni o\'chir», «Mobil faol nuqtani yoq», «Internetni o\'chir» — «Buyruqni oxiriga yetkazish» yoqilgan bo\'lsa, kalitni o\'zi yoqib-o\'chiradi va «yoqildi» deb aytadi; aks holda kerakli oyna ochiladi.\n«Telefonni qulfla» — ekranni qulflaydi (faqat to\'liq versiyada).';

  @override
  String get helpInfoTitle => 'Vaqt va sana';

  @override
  String get helpInfoBody =>
      '«Soat nechi?»\n«Bugun sana qaysi?»\n«Bugun qaysi kun?»';

  @override
  String get helpNicknamesTitle => 'Taxalluslar';

  @override
  String get helpNicknamesBody =>
      '«Akam», «onam», «dadam» kabi so\'zlarni kontaktga bog\'lash uchun «Taxalluslar» sahifasidan foydalaning.';

  @override
  String get helpTipsTitle => 'Maslahatlar';

  @override
  String get helpTipsBody =>
      '• Aniq va ravon gapiring, telefonni og\'zingizga yaqinroq tuting.\n• Shovqinli joyda 1–2 soniya kuting.\n• Fonda ishlashni yoqing va batareya cheklovini o\'chiring — shunda ilova yopiq bo\'lsa ham eshitadi.\n• Telefon qayta yoqilgandan keyin bildirishnomadagi «Yoqish» tugmasini bosing.';

  @override
  String get helpPrivacyTitle => 'Maxfiylik';

  @override
  String get helpPrivacyBody =>
      'Hamma narsa telefoningizda bajariladi: nutqni tanish ham, ovozli javob ham internetsiz. Ilovada internetga ulanish ruxsati umuman yo\'q. Ovoz yozib olinmaydi va hech qayerga yuborilmaydi.';

  @override
  String get introNext => 'Keyingi';

  @override
  String get introStart => 'Boshlash';

  @override
  String get introSkip => 'O\'tkazib yuborish';

  @override
  String get intro1Title => 'Koma Asistga salom';

  @override
  String get intro1Body =>
      'O\'zbekcha ovozli yordamchi. Internetsiz, faqat telefoningizda ishlaydi.';

  @override
  String get intro2Title => '«Hey Jimi» deng';

  @override
  String get intro2Body =>
      'Ilova yopiq bo\'lsa ham eshitadi. «Hey Jimi» deng, keyin buyruq bering — qo\'ng\'iroq, SMS, ilova ochish, chiroq va boshqalar.';

  @override
  String get intro3Title => 'Nima deyish mumkin';

  @override
  String get intro3Body =>
      '«Akamga qo\'ng\'iroq qil»\n«Telegramni och»\n«Soat nechi?»\n«Oxirgi smsni o\'qi»';

  @override
  String get intro4Title => 'Ruxsatlar';

  @override
  String get intro4Body =>
      'Keyingi oynada kerakli ruxsatlarni so\'raymiz. Hammasi faqat sizning buyruqlaringizni bajarish uchun.';

  @override
  String get helpOpen => 'Yordam';

  @override
  String get intentSetAlarm => 'Budilnik qo\'yish';

  @override
  String get intentCloseApps => 'Ilovalarni yopish';

  @override
  String get intentPlayVideo => 'YouTube\'dan qo\'yish';

  @override
  String get alarmAsk => 'Soat nechiga budilnik qo\'yay?';

  @override
  String alarmSet(String time) {
    return 'Budilnik $time ga qo\'yildi.';
  }

  @override
  String get alarmFailed => 'Budilnik qo\'yib bo\'lmadi.';

  @override
  String get appsClosed => 'Ilovalar yopildi.';

  @override
  String appClosedNamed(String name) {
    return '$name yopildi.';
  }

  @override
  String appNotRunning(String name) {
    return '$name ochiq emas.';
  }

  @override
  String get intentCloseApp => 'Ilovani yopish';

  @override
  String get videoAsk => 'YouTube\'dan nimani qo\'yay?';

  @override
  String videoOpened(String name) {
    return 'YouTube\'da «$name» qidirilmoqda…';
  }

  @override
  String telegramOpened(String name) {
    return 'Telegram ochildi: $name. Yuborish tugmasini bosing.';
  }

  @override
  String get telegramFailed => 'Telegram topilmadi yoki ochilmadi.';

  @override
  String telegramSent(String name) {
    return 'Telegramda yuborilmoqda: $name.';
  }

  @override
  String videoPlaying(String name) {
    return 'YouTube\'da «$name» qo\'yilmoqda…';
  }

  @override
  String get autoWifiOn => 'Wi-Fi yoqildi.';

  @override
  String get autoWifiOff => 'Wi-Fi o\'chirildi.';

  @override
  String get autoBluetoothOn => 'Bluetooth yoqildi.';

  @override
  String get autoBluetoothOff => 'Bluetooth o\'chirildi.';

  @override
  String get autoHotspotOn => 'Faol nuqta yoqildi.';

  @override
  String get autoHotspotOff => 'Faol nuqta o\'chirildi.';

  @override
  String get autoDataOn => 'Mobil internet yoqildi.';

  @override
  String get autoDataOff => 'Mobil internet o\'chirildi.';

  @override
  String get helpAlarmTitle => 'Budilnik';

  @override
  String get helpAlarmBody =>
      '«6 ga budilnik qo\'y» — eng yaqin 6:00 ga qo\'yadi (hozir 16:43 bo\'lsa — 18:00 ga, 20:00 bo\'lsa — ertalabki 6:00 ga).\n«Ertalab 7 ga budilnik qo\'y»\n«Yetti yarimga budilnik qo\'y»\n«10 minutdan keyin budilnik qo\'y»';

  @override
  String get helpMediaTitle => 'YouTube va Telegram';

  @override
  String get helpMediaBody =>
      '«YouTube\'dan Sherali Jo\'rayevni qo\'yib ber» — YouTube\'da qidiradi, videoni o\'zingiz tanlaysiz.\n«Telegramda Inomjonga salom deb yozib yubor» — Telegram suhbati ochiladi va matn yozilgan bo\'ladi, «Yuborish» tugmasini o\'zingiz bosasiz.\n«Barcha ilovalarni yop» — fondagi ilovalarni to\'xtatadi.';

  @override
  String get phoneOnly => 'Bu buyruq faqat telefonda ishlaydi.';

  @override
  String get settingsBackgroundDesktop => '«Hey Jimi» ni tinglasin';

  @override
  String get settingsBackgroundDesktopHelp =>
      'Oyna ochiq (yoki yig\'ilgan) turganda mikrofon uyg\'otuvchi so\'zni kutadi. Hammasi kompyuterning o\'zida, internetsiz.';

  @override
  String get desktopPhoneOnlyNote =>
      'Qo\'ng\'iroq, SMS, kontaktlar, xabarlarni o\'qish, chiroq va budilnik faqat telefonda ishlaydi.';

  @override
  String get switchFailed =>
      'Kompyuter buni o\'zgartirmadi: qurilma yo\'q yoki tizim ruxsat bermadi.';

  @override
  String get intentOpenWebsite => 'Saytni ochish';

  @override
  String get intentWebSearch => 'Internetda qidirish';

  @override
  String websiteOpened(String site) {
    return '$site ochildi.';
  }

  @override
  String webSearchOpened(String query) {
    return '«$query» qidirilyapti.';
  }

  @override
  String get intentOpenFolder => 'Papkani ochish';

  @override
  String folderOpened(String name) {
    return '«$name» papkasi ochildi.';
  }

  @override
  String folderNotFound(String name) {
    return '«$name» papkasi topilmadi.';
  }

  @override
  String get listenSwitch => 'Tinglash';

  @override
  String get listenOnHint =>
      '«Hey Jimi» doim tinglanmoqda. O\'chirish uchun bosing.';

  @override
  String get listenOffHint => 'Tinglash o\'chirilgan. Yoqish uchun bosing.';

  @override
  String get trayOpen => 'Oynani ochish';

  @override
  String get trayListening => '«Hey Jimi» ni tinglash';

  @override
  String get trayQuit => 'Chiqish';

  @override
  String get dayToday => 'bugun';

  @override
  String get dayTomorrow => 'ertaga';

  @override
  String get skyClear => 'havo ochiq';

  @override
  String get skyPartly => 'qisman bulutli';

  @override
  String get skyCloudy => 'bulutli';

  @override
  String get skyFog => 'tumanli';

  @override
  String get skyDrizzle => 'mayda yomg\'ir';

  @override
  String get skyRain => 'yomg\'irli';

  @override
  String get skySnow => 'qor yog\'adi';

  @override
  String get skyShowers => 'jala yog\'adi';

  @override
  String get skyThunder => 'momaqaldiroq';

  @override
  String weatherText(
    String city,
    String day,
    String sky,
    String temp,
    String max,
    String min,
    String rain,
    String wind,
  ) {
    return '$city, $day: $sky, $temp°\nKunduz $max°, kechasi $min°\nYog\'in ehtimoli $rain%, shamol $wind km/soat';
  }

  @override
  String weatherSpoken(
    String city,
    String day,
    String sky,
    String temp,
    String max,
    String min,
    String rain,
  ) {
    return '${city}da $day $sky. Harorat $temp daraja, kunduz $max, kechasi $min. Yog\'in ehtimoli $rain foiz.';
  }

  @override
  String get prayerFajr => 'Bomdod';

  @override
  String get prayerSunrise => 'Quyosh chiqishi';

  @override
  String get prayerDhuhr => 'Peshin';

  @override
  String get prayerAsr => 'Asr';

  @override
  String get prayerMaghrib => 'Shom';

  @override
  String get prayerIsha => 'Xufton';

  @override
  String get prayerPassed => '(o\'tib ketgan)';

  @override
  String prayerOne(String city, String name, String time, String note) {
    return '$city: $name — $time';
  }

  @override
  String prayerOneSpoken(String city, String name, String time, String note) {
    return '${city}da $name vaqti soat $time.';
  }

  @override
  String prayerAllSpoken(String city, String list) {
    return '${city}da namoz vaqtlari. $list.';
  }

  @override
  String get curUSD => 'dollar';

  @override
  String get curEUR => 'yevro';

  @override
  String get curRUB => 'rubl';

  @override
  String get curKZT => 'tenge';

  @override
  String get curCNY => 'yuan';

  @override
  String get curGBP => 'funt';

  @override
  String get curUZS => 'so\'m';

  @override
  String currencyText(
    String amount,
    String from,
    String result,
    String to,
    String rate,
  ) {
    return '$amount $from = $result $to\n$rate (Markaziy bank kursi)';
  }

  @override
  String currencySpoken(String amount, String from, String result, String to) {
    return '$amount $from — $result $to.';
  }

  @override
  String get noInternet =>
      'Internetga ulanib bo\'lmadi. Wi-Fi yoki mobil internetni yoqing.';

  @override
  String get notUnderstood => 'Qaytadan ayting.';

  @override
  String get giveUp => 'Tushunmadim.';

  @override
  String get intentConvertCurrency => 'Valyuta kursi';

  @override
  String get intentTellWeather => 'Ob-havo';

  @override
  String get intentTellPrayer => 'Namoz vaqti';

  @override
  String get powerOn => 'Tinglash yoqilgan';

  @override
  String get powerOff => 'Tinglash o\'chirilgan';

  @override
  String get powerHint => 'Hey Jimi deganda javob beradi';

  @override
  String get powerOffHint => 'Yoqmaguningizcha eshitmaydi';

  @override
  String get settingsCity => 'Mintaqa';

  @override
  String get settingsCityHelp =>
      'Ob-havo va namoz vaqtlari shu shahar bo\'yicha aytiladi.';

  @override
  String get helpInfoOnlineTitle => 'Ob-havo, namoz vaqti, valyuta';

  @override
  String get helpInfoOnlineBody =>
      '«Ob-havo qanday?», «Ertaga ob-havo qanday bo\'ladi?»\n«Shom namozi qachon?», «Bomdod necha da?», «Keyingi namoz qachon?», «Namoz vaqtlari»\n«24 butun 9 dollar so\'mda qancha?», «Dollar kursi qancha?», «100 yevro necha so\'m?»\nMintaqani Sozlamalardan tanlang. Namoz vaqtlari internetsiz hisoblanadi; ob-havo va valyuta kursi uchun internet kerak.\nTushunmasa «Tushunmadim» deydi va yana tinglaydi. «Hayr» desangiz oyna yopiladi.';

  @override
  String reminderSet(String text) {
    return 'Eslatma qo\'yildi: $text';
  }

  @override
  String get reminderFailed => 'Eslatmani qo\'yib bo\'lmadi.';

  @override
  String get reminderDefault => 'Eslatma';

  @override
  String get screenshotDone => 'Skrinshot olindi.';

  @override
  String get screenshotNeedsHelper =>
      'Skrinshot olish uchun Maxsus imkoniyatlarda Koma Asist yordamchisini yoqing.';

  @override
  String get intentSetReminder => 'Eslatma';

  @override
  String get intentScreenshot => 'Skrinshot';

  @override
  String get settingsLocation => 'Joylashuvim bo\'yicha';

  @override
  String get settingsLocationHelp =>
      'Ob-havo va namoz vaqtlari turgan joyingiz bo\'yicha aytiladi. Joylashuv ruxsati so\'raladi; faqat ob-havo uchun koordinatalar yuboriladi. O\'chirilsa, pastdagi mintaqa ishlatiladi.';

  @override
  String alarmSetSpoken(String day, String time) {
    return 'Budilnik ${day}soat ${time}ga qo\'yildi.';
  }

  @override
  String reminderSetSpoken(String day, String time, String text) {
    return 'Eslatma qo\'yildi. $day soat ${time}da. $text.';
  }

  @override
  String get trayStateOff => 'Koma Asist: tinglash o\'chirilgan';

  @override
  String get trayStateArmed => 'Koma Asist: «Hey Jimi» ni tinglayapti';

  @override
  String get trayStateHeard => 'Koma Asist: eshityapti…';

  @override
  String get trayStateBusy => 'Koma Asist: ishlayapti…';

  @override
  String get settingsAutostart => 'Kompyuter yoqilganda o\'zi ishga tushsin';

  @override
  String get settingsAutostartHelp =>
      'Oyna ko\'rinmaydi: ilova tray\'da (tepadagi panel) yashirin turib «Hey Jimi» ni tinglaydi. Oynani «Hey Jimi» desangiz yoki tray belgisini bossangiz ko\'rasiz.';

  @override
  String get silentOn => 'Telefon ovozsiz rejimga o\'tkazildi.';

  @override
  String get silentVibrate =>
      'Tebranish rejimiga o\'tkazdim. To\'liq ovozsiz qilish uchun ochilgan sahifada Koma Asist uchun ruxsatni yoqing.';

  @override
  String get silentOff => 'Ovozli rejim yoqildi.';

  @override
  String get silentFailed =>
      'Ovoz rejimini o\'zgartirib bo\'lmadi. Ochilgan sahifada Koma Asist uchun ruxsatni yoqing.';

  @override
  String get intentSilentMode => 'Ovoz rejimi';
}
