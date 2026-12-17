import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_uz.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('uz')];

  /// No description provided for @appTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yordamchi'**
  String get appTitle;

  /// No description provided for @statusLoadingModel.
  ///
  /// In uz, this message translates to:
  /// **'Model yuklanmoqda…'**
  String get statusLoadingModel;

  /// No description provided for @statusReady.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor. Mikrofon tugmasini bosing'**
  String get statusReady;

  /// No description provided for @statusListening.
  ///
  /// In uz, this message translates to:
  /// **'Eshityapman…'**
  String get statusListening;

  /// No description provided for @statusProcessing.
  ///
  /// In uz, this message translates to:
  /// **'Tahlil qilinmoqda…'**
  String get statusProcessing;

  /// No description provided for @micStart.
  ///
  /// In uz, this message translates to:
  /// **'Gapirish'**
  String get micStart;

  /// No description provided for @micStop.
  ///
  /// In uz, this message translates to:
  /// **'To\'xtatish'**
  String get micStop;

  /// No description provided for @micButtonHint.
  ///
  /// In uz, this message translates to:
  /// **'Buyruq berish uchun bosing'**
  String get micButtonHint;

  /// No description provided for @transcriptTitle.
  ///
  /// In uz, this message translates to:
  /// **'Aytilgan gap'**
  String get transcriptTitle;

  /// No description provided for @transcriptEmpty.
  ///
  /// In uz, this message translates to:
  /// **'Hali hech narsa aytilmadi'**
  String get transcriptEmpty;

  /// No description provided for @intentTitle.
  ///
  /// In uz, this message translates to:
  /// **'Tushunilgan buyruq'**
  String get intentTitle;

  /// No description provided for @intentCall.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq qilish'**
  String get intentCall;

  /// No description provided for @intentSendMessage.
  ///
  /// In uz, this message translates to:
  /// **'Xabar yuborish'**
  String get intentSendMessage;

  /// No description provided for @intentReadMessages.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlarni o\'qish'**
  String get intentReadMessages;

  /// No description provided for @intentCancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get intentCancel;

  /// No description provided for @intentConfirmYes.
  ///
  /// In uz, this message translates to:
  /// **'Ha'**
  String get intentConfirmYes;

  /// No description provided for @intentConfirmNo.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'q'**
  String get intentConfirmNo;

  /// No description provided for @intentUnknown.
  ///
  /// In uz, this message translates to:
  /// **'Tushunmadim'**
  String get intentUnknown;

  /// No description provided for @contactLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kontakt'**
  String get contactLabel;

  /// No description provided for @messageLabel.
  ///
  /// In uz, this message translates to:
  /// **'Xabar matni'**
  String get messageLabel;

  /// No description provided for @confidenceLabel.
  ///
  /// In uz, this message translates to:
  /// **'Ishonch'**
  String get confidenceLabel;

  /// No description provided for @latencyLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kechikish: {ms} ms'**
  String latencyLabel(int ms);

  /// No description provided for @micPermissionTitle.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofonga ruxsat kerak'**
  String get micPermissionTitle;

  /// No description provided for @micPermissionBody.
  ///
  /// In uz, this message translates to:
  /// **'Buyruqlaringizni eshitish uchun Yordamchi mikrofondan foydalanadi. Ovoz telefondan chiqib ketmaydi.'**
  String get micPermissionBody;

  /// No description provided for @micPermissionDeniedForever.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsat rad etilgan. Sozlamalarda mikrofonni yoqing.'**
  String get micPermissionDeniedForever;

  /// No description provided for @micPermissionGrant.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsat berish'**
  String get micPermissionGrant;

  /// No description provided for @openSettings.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalarni ochish'**
  String get openSettings;

  /// No description provided for @modelLoadError.
  ///
  /// In uz, this message translates to:
  /// **'Modelni yuklab bo\'lmadi: {error}'**
  String modelLoadError(String error);

  /// No description provided for @retry.
  ///
  /// In uz, this message translates to:
  /// **'Qayta urinish'**
  String get retry;

  /// No description provided for @recordingError.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofonni ochib bo\'lmadi: {error}'**
  String recordingError(String error);

  /// No description provided for @aliasesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taxalluslar'**
  String get aliasesTitle;

  /// No description provided for @aliasesTooltip.
  ///
  /// In uz, this message translates to:
  /// **'Taxalluslar'**
  String get aliasesTooltip;

  /// No description provided for @aliasesEmptyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taxalluslar hali yo\'q'**
  String get aliasesEmptyTitle;

  /// No description provided for @aliasesEmptyBody.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: \"akam\", \"onam\", \"ishxona\". \"Akamga telefon qil\" desangiz, Yordamchi kerakli kontaktni topadi.'**
  String get aliasesEmptyBody;

  /// No description provided for @aliasAdd.
  ///
  /// In uz, this message translates to:
  /// **'Taxallus qo\'shish'**
  String get aliasAdd;

  /// No description provided for @aliasFieldLabel.
  ///
  /// In uz, this message translates to:
  /// **'Taxallus'**
  String get aliasFieldLabel;

  /// No description provided for @aliasFieldHint.
  ///
  /// In uz, this message translates to:
  /// **'masalan: akam'**
  String get aliasFieldHint;

  /// No description provided for @aliasSearchLabel.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktni qidirish'**
  String get aliasSearchLabel;

  /// No description provided for @aliasSave.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash'**
  String get aliasSave;

  /// No description provided for @aliasDelete.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirish'**
  String get aliasDelete;

  /// No description provided for @aliasDeleted.
  ///
  /// In uz, this message translates to:
  /// **'Taxallus o\'chirildi'**
  String get aliasDeleted;

  /// No description provided for @aliasContactMissing.
  ///
  /// In uz, this message translates to:
  /// **'Kontakt topilmadi'**
  String get aliasContactMissing;

  /// No description provided for @aliasContactsHidden.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktlarga ruxsat berilmagan'**
  String get aliasContactsHidden;

  /// No description provided for @aliasPickContact.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktni tanlang'**
  String get aliasPickContact;

  /// No description provided for @aliasNoContacts.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktlar topilmadi'**
  String get aliasNoContacts;

  /// No description provided for @contactsPermissionTitle.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktlarga ruxsat kerak'**
  String get contactsPermissionTitle;

  /// No description provided for @contactsPermissionBody.
  ///
  /// In uz, this message translates to:
  /// **'Taxallusni kontaktga bog\'lash uchun kontaktlar ro\'yxati kerak. U telefondan chiqib ketmaydi.'**
  String get contactsPermissionBody;

  /// No description provided for @contactsLoadError.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktlarni o\'qib bo\'lmadi: {error}'**
  String contactsLoadError(String error);

  /// No description provided for @settingsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get settingsTitle;

  /// No description provided for @settingsTooltip.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalar'**
  String get settingsTooltip;

  /// No description provided for @settingsSectionRecognition.
  ///
  /// In uz, this message translates to:
  /// **'Nutqni tanish'**
  String get settingsSectionRecognition;

  /// No description provided for @settingsLanguage.
  ///
  /// In uz, this message translates to:
  /// **'Tanish yozuvi'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageCyrl.
  ///
  /// In uz, this message translates to:
  /// **'Kirill (tavsiya etiladi)'**
  String get settingsLanguageCyrl;

  /// No description provided for @settingsLanguageLatn.
  ///
  /// In uz, this message translates to:
  /// **'Lotin'**
  String get settingsLanguageLatn;

  /// No description provided for @settingsLanguageLatinRussian.
  ///
  /// In uz, this message translates to:
  /// **'Lotin, ruscha so\'zlar bilan'**
  String get settingsLanguageLatinRussian;

  /// No description provided for @settingsLanguageHelp.
  ///
  /// In uz, this message translates to:
  /// **'Yozuv o\'zgartirilsa, keyingi buyruqdan boshlab amal qiladi.'**
  String get settingsLanguageHelp;

  /// No description provided for @settingsAutoStop.
  ///
  /// In uz, this message translates to:
  /// **'Gap tugaganda o\'zi to\'xtasin'**
  String get settingsAutoStop;

  /// No description provided for @settingsAutoStopHelp.
  ///
  /// In uz, this message translates to:
  /// **'O\'chirilsa, to\'xtatish uchun tugmani o\'zingiz bosasiz.'**
  String get settingsAutoStopHelp;

  /// No description provided for @settingsSectionDisplay.
  ///
  /// In uz, this message translates to:
  /// **'Ko\'rinish'**
  String get settingsSectionDisplay;

  /// No description provided for @settingsDebugInfo.
  ///
  /// In uz, this message translates to:
  /// **'Texnik ma\'lumotlar'**
  String get settingsDebugInfo;

  /// No description provided for @settingsDebugInfoHelp.
  ///
  /// In uz, this message translates to:
  /// **'Buyruq ostida ishonch darajasi va kechikishni ko\'rsatadi.'**
  String get settingsDebugInfoHelp;

  /// No description provided for @settingsSectionPermissions.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsatlar'**
  String get settingsSectionPermissions;

  /// No description provided for @permissionMicrophone.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofon'**
  String get permissionMicrophone;

  /// No description provided for @permissionContacts.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktlar'**
  String get permissionContacts;

  /// No description provided for @permissionGranted.
  ///
  /// In uz, this message translates to:
  /// **'Berilgan'**
  String get permissionGranted;

  /// No description provided for @permissionDenied.
  ///
  /// In uz, this message translates to:
  /// **'Berilmagan'**
  String get permissionDenied;

  /// No description provided for @permissionDeniedForever.
  ///
  /// In uz, this message translates to:
  /// **'Rad etilgan: Sozlamalarda yoqing'**
  String get permissionDeniedForever;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In uz, this message translates to:
  /// **'Ilova haqida'**
  String get settingsSectionAbout;

  /// No description provided for @settingsAboutOffline.
  ///
  /// In uz, this message translates to:
  /// **'Hamma narsa telefonning o\'zida ishlaydi: ovoz va kontaktlar internetga chiqmaydi.'**
  String get settingsAboutOffline;

  /// No description provided for @settingsAboutLicense.
  ///
  /// In uz, this message translates to:
  /// **'Nutqni tanish: TinyASR (GPL-3.0 litsenziyasi).'**
  String get settingsAboutLicense;

  /// No description provided for @permissionNotifications.
  ///
  /// In uz, this message translates to:
  /// **'Bildirishnomalar'**
  String get permissionNotifications;

  /// No description provided for @settingsSectionBackground.
  ///
  /// In uz, this message translates to:
  /// **'Fonda ishlash'**
  String get settingsSectionBackground;

  /// No description provided for @settingsBackground.
  ///
  /// In uz, this message translates to:
  /// **'Ilova yopiq bo\'lganda ham ishlasin'**
  String get settingsBackground;

  /// No description provided for @settingsBackgroundHelp.
  ///
  /// In uz, this message translates to:
  /// **'Doimiy bildirishnoma ko\'rinadi. Buyruqni bildirishnomadagi \"Gapirish\" tugmasi, tezkor sozlamalardagi \"Yordamchi\" tugmasi yoki quloqchin tugmasi bilan boshlaysiz.'**
  String get settingsBackgroundHelp;

  /// No description provided for @settingsBackgroundNeedsMic.
  ///
  /// In uz, this message translates to:
  /// **'Fonda ishlash uchun mikrofon ruxsati kerak.'**
  String get settingsBackgroundNeedsMic;

  /// No description provided for @settingsBattery.
  ///
  /// In uz, this message translates to:
  /// **'Batareya tejash rejimi'**
  String get settingsBattery;

  /// No description provided for @settingsBatteryHelp.
  ///
  /// In uz, this message translates to:
  /// **'Telefon fondagi ilovalarni to\'xtatib qo\'ymasligi uchun Yordamchini istisnolar ro\'yxatiga qo\'shing.'**
  String get settingsBatteryHelp;

  /// No description provided for @permissionPhone.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq qilish'**
  String get permissionPhone;

  /// No description provided for @callConfirm.
  ///
  /// In uz, this message translates to:
  /// **'{name} — qo\'ng\'iroq qilaymi?'**
  String callConfirm(String name);

  /// No description provided for @callChoose.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi biriga qo\'ng\'iroq qilay?'**
  String get callChoose;

  /// No description provided for @callNotFound.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktlar orasidan topa olmadim.'**
  String get callNotFound;

  /// No description provided for @callNoQuery.
  ///
  /// In uz, this message translates to:
  /// **'Kimga qo\'ng\'iroq qilish kerak?'**
  String get callNoQuery;

  /// No description provided for @callNoNumber.
  ///
  /// In uz, this message translates to:
  /// **'{name} uchun raqam yo\'q.'**
  String callNoNumber(String name);

  /// No description provided for @callNeedsContacts.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktlarni o\'qish uchun ruxsat kerak.'**
  String get callNeedsContacts;

  /// No description provided for @callNeedsPhone.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq qilish uchun ruxsat kerak.'**
  String get callNeedsPhone;

  /// No description provided for @callDialed.
  ///
  /// In uz, this message translates to:
  /// **'{name} ga qo\'ng\'iroq qilinmoqda…'**
  String callDialed(String name);

  /// No description provided for @callFailed.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroqni boshlab bo\'lmadi.'**
  String get callFailed;

  /// No description provided for @callYes.
  ///
  /// In uz, this message translates to:
  /// **'Ha'**
  String get callYes;

  /// No description provided for @callNo.
  ///
  /// In uz, this message translates to:
  /// **'Yo\'q'**
  String get callNo;

  /// No description provided for @statusArmed.
  ///
  /// In uz, this message translates to:
  /// **'«Hey {name}» deb ayting'**
  String statusArmed(String name);

  /// No description provided for @settingsSectionWake.
  ///
  /// In uz, this message translates to:
  /// **'Chaqirish'**
  String get settingsSectionWake;

  /// No description provided for @settingsWakeEnabled.
  ///
  /// In uz, this message translates to:
  /// **'«Hey {name}» deb chaqirish'**
  String settingsWakeEnabled(String name);

  /// No description provided for @settingsWakeHelp.
  ///
  /// In uz, this message translates to:
  /// **'Fonda ishlash yoqilgan bo\'lsa, Yordamchi doim eshitib turadi va chaqiriq so\'zini kutadi. Bu batareyani ko\'proq sarflaydi.'**
  String get settingsWakeHelp;

  /// No description provided for @settingsWakeName.
  ///
  /// In uz, this message translates to:
  /// **'Chaqiriq nomi'**
  String get settingsWakeName;

  /// No description provided for @wakeNameDialogTitle.
  ///
  /// In uz, this message translates to:
  /// **'Chaqiriq nomini kiriting'**
  String get wakeNameDialogTitle;

  /// No description provided for @wakeNameHint.
  ///
  /// In uz, this message translates to:
  /// **'Masalan: Jimi'**
  String get wakeNameHint;

  /// No description provided for @wakeNameInvalid.
  ///
  /// In uz, this message translates to:
  /// **'3-20 ta harf, bitta so\'z bo\'lsin.'**
  String get wakeNameInvalid;

  /// No description provided for @wakeSave.
  ///
  /// In uz, this message translates to:
  /// **'Saqlash'**
  String get wakeSave;

  /// No description provided for @wakeCancel.
  ///
  /// In uz, this message translates to:
  /// **'Bekor qilish'**
  String get wakeCancel;

  /// No description provided for @overlayHint.
  ///
  /// In uz, this message translates to:
  /// **'Gapiring…'**
  String get overlayHint;

  /// No description provided for @settingsOverlay.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa ilovalar ustida ko\'rsatish'**
  String get settingsOverlay;

  /// No description provided for @settingsOverlayHelp.
  ///
  /// In uz, this message translates to:
  /// **'«Hey Jimi» deganingizda ekranda kichik oyna chiqadi va aytganlaringiz yoziladi.'**
  String get settingsOverlayHelp;

  /// No description provided for @overlayGranted.
  ///
  /// In uz, this message translates to:
  /// **'Yoqilgan'**
  String get overlayGranted;

  /// No description provided for @overlayDenied.
  ///
  /// In uz, this message translates to:
  /// **'O\'chiq. Ochish uchun bosing'**
  String get overlayDenied;

  /// No description provided for @intentChoose.
  ///
  /// In uz, this message translates to:
  /// **'Tanlash'**
  String get intentChoose;

  /// No description provided for @smsAskContact.
  ///
  /// In uz, this message translates to:
  /// **'Kimga yozay?'**
  String get smsAskContact;

  /// No description provided for @smsAskBody.
  ///
  /// In uz, this message translates to:
  /// **'{name} ga nima deb yozay?'**
  String smsAskBody(String name);

  /// No description provided for @smsConfirm.
  ///
  /// In uz, this message translates to:
  /// **'{name} ga «{text}» deb yuboraymi?'**
  String smsConfirm(String name, String text);

  /// No description provided for @smsChoose.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi biriga yozay?'**
  String get smsChoose;

  /// No description provided for @smsSent.
  ///
  /// In uz, this message translates to:
  /// **'{name} ga yuborildi: «{text}»'**
  String smsSent(String name, String text);

  /// No description provided for @smsFailed.
  ///
  /// In uz, this message translates to:
  /// **'Xabarni yuborib bo\'lmadi.'**
  String get smsFailed;

  /// No description provided for @smsNeedsPermission.
  ///
  /// In uz, this message translates to:
  /// **'Xabar yuborish uchun ruxsat kerak.'**
  String get smsNeedsPermission;

  /// No description provided for @intentOpenApp.
  ///
  /// In uz, this message translates to:
  /// **'Ilovani ochish'**
  String get intentOpenApp;

  /// No description provided for @intentTakePhoto.
  ///
  /// In uz, this message translates to:
  /// **'Rasmga olish'**
  String get intentTakePhoto;

  /// No description provided for @intentRecordVideo.
  ///
  /// In uz, this message translates to:
  /// **'Videoga olish'**
  String get intentRecordVideo;

  /// No description provided for @appAsk.
  ///
  /// In uz, this message translates to:
  /// **'Qaysi ilovani ochay?'**
  String get appAsk;

  /// No description provided for @appOpened.
  ///
  /// In uz, this message translates to:
  /// **'{name} ochilmoqda…'**
  String appOpened(String name);

  /// No description provided for @appNotFound.
  ///
  /// In uz, this message translates to:
  /// **'«{name}» ilovasini topa olmadim.'**
  String appNotFound(String name);

  /// No description provided for @appFailed.
  ///
  /// In uz, this message translates to:
  /// **'Ochib bo\'lmadi.'**
  String get appFailed;

  /// No description provided for @cameraPhoto.
  ///
  /// In uz, this message translates to:
  /// **'Kamera ochildi — rasmga oling.'**
  String get cameraPhoto;

  /// No description provided for @cameraVideo.
  ///
  /// In uz, this message translates to:
  /// **'Kamera ochildi — videoni boshlang.'**
  String get cameraVideo;

  /// No description provided for @intentSystemToggle.
  ///
  /// In uz, this message translates to:
  /// **'Telefon sozlamasi'**
  String get intentSystemToggle;

  /// No description provided for @intentLockScreen.
  ///
  /// In uz, this message translates to:
  /// **'Telefonni qulflash'**
  String get intentLockScreen;

  /// No description provided for @flashOn.
  ///
  /// In uz, this message translates to:
  /// **'Chiroq yoqildi.'**
  String get flashOn;

  /// No description provided for @flashOff.
  ///
  /// In uz, this message translates to:
  /// **'Chiroq o\'chirildi.'**
  String get flashOff;

  /// No description provided for @flashFailed.
  ///
  /// In uz, this message translates to:
  /// **'Chiroqni yoqib bo\'lmadi.'**
  String get flashFailed;

  /// No description provided for @panelWifiOn.
  ///
  /// In uz, this message translates to:
  /// **'Wi-Fi ni yoqing — panel ochildi.'**
  String get panelWifiOn;

  /// No description provided for @panelWifiOff.
  ///
  /// In uz, this message translates to:
  /// **'Wi-Fi ni o\'chiring — panel ochildi.'**
  String get panelWifiOff;

  /// No description provided for @panelBluetoothOn.
  ///
  /// In uz, this message translates to:
  /// **'Bluetooth ni yoqing — sozlamalar ochildi.'**
  String get panelBluetoothOn;

  /// No description provided for @panelBluetoothOff.
  ///
  /// In uz, this message translates to:
  /// **'Bluetooth ni o\'chiring — sozlamalar ochildi.'**
  String get panelBluetoothOff;

  /// No description provided for @panelHotspotOn.
  ///
  /// In uz, this message translates to:
  /// **'Faol nuqtani yoqing — sozlamalar ochildi.'**
  String get panelHotspotOn;

  /// No description provided for @panelHotspotOff.
  ///
  /// In uz, this message translates to:
  /// **'Faol nuqtani o\'chiring — sozlamalar ochildi.'**
  String get panelHotspotOff;

  /// No description provided for @panelFailed.
  ///
  /// In uz, this message translates to:
  /// **'Sozlamalarni ochib bo\'lmadi.'**
  String get panelFailed;

  /// No description provided for @locked.
  ///
  /// In uz, this message translates to:
  /// **'Telefon qulflandi.'**
  String get locked;

  /// No description provided for @lockNeedsAdmin.
  ///
  /// In uz, this message translates to:
  /// **'Qulflash uchun bir marta ruxsat bering: ochilgan oynada «Yoqish» ni bosing.'**
  String get lockNeedsAdmin;

  /// No description provided for @lockFailed.
  ///
  /// In uz, this message translates to:
  /// **'Telefonni qulflab bo\'lmadi.'**
  String get lockFailed;

  /// No description provided for @noMessages.
  ///
  /// In uz, this message translates to:
  /// **'Xabar topilmadi. Faqat ilova yoqilgandan keyin kelgan xabarlar ko\'rinadi.'**
  String get noMessages;

  /// No description provided for @needsListener.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlarni o\'qish uchun «Yordamchi» ga bildirishnomalarga ruxsat bering: ochilgan ro\'yxatda uni yoqing.'**
  String get needsListener;

  /// No description provided for @settingsVoice.
  ///
  /// In uz, this message translates to:
  /// **'Ovozli javob'**
  String get settingsVoice;

  /// No description provided for @settingsVoiceHelp.
  ///
  /// In uz, this message translates to:
  /// **'Yordamchi javoblarini o\'zbekcha ovozda aytib beradi (internetsiz).'**
  String get settingsVoiceHelp;

  /// No description provided for @intentTellTime.
  ///
  /// In uz, this message translates to:
  /// **'Soat nechi'**
  String get intentTellTime;

  /// No description provided for @intentTellDate.
  ///
  /// In uz, this message translates to:
  /// **'Bugungi sana'**
  String get intentTellDate;

  /// No description provided for @wakeGreeting.
  ///
  /// In uz, this message translates to:
  /// **'Sizni eshityapman'**
  String get wakeGreeting;

  /// No description provided for @onbTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsatlar'**
  String get onbTitle;

  /// No description provided for @onbIntro.
  ///
  /// In uz, this message translates to:
  /// **'Yordamchi to\'liq ishlashi uchun quyidagi ruxsatlar kerak. Hammasini birdan bering — keyin sozlamalardan o\'zgartirish mumkin.'**
  String get onbIntro;

  /// No description provided for @onbGrantAll.
  ///
  /// In uz, this message translates to:
  /// **'Hammasiga ruxsat berish'**
  String get onbGrantAll;

  /// No description provided for @onbDone.
  ///
  /// In uz, this message translates to:
  /// **'Tayyor'**
  String get onbDone;

  /// No description provided for @onbSkip.
  ///
  /// In uz, this message translates to:
  /// **'Keyinroq'**
  String get onbSkip;

  /// No description provided for @onbGranted.
  ///
  /// In uz, this message translates to:
  /// **'Berilgan'**
  String get onbGranted;

  /// No description provided for @onbGive.
  ///
  /// In uz, this message translates to:
  /// **'Berish'**
  String get onbGive;

  /// No description provided for @onbMic.
  ///
  /// In uz, this message translates to:
  /// **'Mikrofon'**
  String get onbMic;

  /// No description provided for @onbMicWhy.
  ///
  /// In uz, this message translates to:
  /// **'Buyruqlarni eshitish uchun.'**
  String get onbMicWhy;

  /// No description provided for @onbContacts.
  ///
  /// In uz, this message translates to:
  /// **'Kontaktlar'**
  String get onbContacts;

  /// No description provided for @onbContactsWhy.
  ///
  /// In uz, this message translates to:
  /// **'Ism bo\'yicha qo\'ng\'iroq va xabar uchun.'**
  String get onbContactsWhy;

  /// No description provided for @onbPhone.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq qilish'**
  String get onbPhone;

  /// No description provided for @onbPhoneWhy.
  ///
  /// In uz, this message translates to:
  /// **'«Akamga qo\'ng\'iroq qil» uchun.'**
  String get onbPhoneWhy;

  /// No description provided for @onbSms.
  ///
  /// In uz, this message translates to:
  /// **'SMS yuborish'**
  String get onbSms;

  /// No description provided for @onbSmsWhy.
  ///
  /// In uz, this message translates to:
  /// **'«Ketyapman deb sms yoz» uchun. Xabarlarni o\'qimaydi.'**
  String get onbSmsWhy;

  /// No description provided for @onbNotifications.
  ///
  /// In uz, this message translates to:
  /// **'Bildirishnomalar'**
  String get onbNotifications;

  /// No description provided for @onbNotificationsWhy.
  ///
  /// In uz, this message translates to:
  /// **'Fonda ishlayotganini ko\'rsatish uchun.'**
  String get onbNotificationsWhy;

  /// No description provided for @onbOverlay.
  ///
  /// In uz, this message translates to:
  /// **'Boshqa ilovalar ustida ko\'rsatish'**
  String get onbOverlay;

  /// No description provided for @onbOverlayWhy.
  ///
  /// In uz, this message translates to:
  /// **'«Hey Jimi» desangiz kichik oyna chiqishi va ilovalarni fondan ochish uchun.'**
  String get onbOverlayWhy;

  /// No description provided for @onbBattery.
  ///
  /// In uz, this message translates to:
  /// **'Batareya cheklovisiz ishlash'**
  String get onbBattery;

  /// No description provided for @onbBatteryWhy.
  ///
  /// In uz, this message translates to:
  /// **'Android ilovani uxlatib qo\'ymasligi uchun. Samsungda: Sozlamalar → Batareya → Fon cheklovlari → «Uxlamaydigan ilovalar» ga ham qo\'shing.'**
  String get onbBatteryWhy;

  /// No description provided for @onbListener.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlarni o\'qish (bildirishnomalar orqali)'**
  String get onbListener;

  /// No description provided for @onbListenerWhy.
  ///
  /// In uz, this message translates to:
  /// **'«Telegramdan kelgan xabarni o\'qi» uchun.'**
  String get onbListenerWhy;

  /// No description provided for @onbAdmin.
  ///
  /// In uz, this message translates to:
  /// **'Telefonni qulflash'**
  String get onbAdmin;

  /// No description provided for @onbAdminWhy.
  ///
  /// In uz, this message translates to:
  /// **'«Telefonni qulfla» uchun. Faqat ekranni qulflaydi.'**
  String get onbAdminWhy;

  /// No description provided for @smsComposeOpened.
  ///
  /// In uz, this message translates to:
  /// **'SMS ilovasi ochildi — «Yuborish» tugmasini bosing.'**
  String get smsComposeOpened;

  /// No description provided for @lockUnavailable.
  ///
  /// In uz, this message translates to:
  /// **'Bu versiyada telefonni qulflash yo\'q. Yoqish tugmasini bosing.'**
  String get lockUnavailable;

  /// No description provided for @settingsVoiceSpeed.
  ///
  /// In uz, this message translates to:
  /// **'Ovoz tezligi'**
  String get settingsVoiceSpeed;

  /// No description provided for @settingsVoiceTry.
  ///
  /// In uz, this message translates to:
  /// **'Tinglash'**
  String get settingsVoiceTry;

  /// No description provided for @settingsVoiceSample.
  ///
  /// In uz, this message translates to:
  /// **'Salom, men Yordamchiman. Sizni eshityapman.'**
  String get settingsVoiceSample;

  /// No description provided for @helpTitle.
  ///
  /// In uz, this message translates to:
  /// **'Yordam'**
  String get helpTitle;

  /// No description provided for @helpIntro.
  ///
  /// In uz, this message translates to:
  /// **'Yordamchi — internetsiz ishlaydigan o\'zbekcha ovozli yordamchi. «Hey Jimi» deng va buyruq bering.'**
  String get helpIntro;

  /// No description provided for @helpHowTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qanday ishlatiladi'**
  String get helpHowTitle;

  /// No description provided for @helpHowBody.
  ///
  /// In uz, this message translates to:
  /// **'1. «Hey Jimi» deng (yoki katta mikrofon tugmasini bosing).\n2. Buyruqni ayting, masalan: «Akamga qo\'ng\'iroq qil».\n3. Gapingizni tugatib, 1 soniya jim turing — buyruq bajariladi.\n4. Kartochkaning tashqarisiga bossangiz, bekor bo\'ladi.\n5. Faqat «Hey Jimi» deb 4–5 soniya jim tursangiz, «Sizni eshityapman» deydi.'**
  String get helpHowBody;

  /// No description provided for @helpCallTitle.
  ///
  /// In uz, this message translates to:
  /// **'Qo\'ng\'iroq'**
  String get helpCallTitle;

  /// No description provided for @helpCallBody.
  ///
  /// In uz, this message translates to:
  /// **'«Akamga qo\'ng\'iroq qil»\n«Anvarga telefon qil»\n«Dilshodni chaqir»\nIsm bir nechta bo\'lsa, ro\'yxat chiqadi: «birinchisi», «2», «oxirgisi» deb tanlang. Qo\'ng\'iroqdan oldin «Ha» yoki «Yo\'q» deb tasdiqlaysiz.'**
  String get helpCallBody;

  /// No description provided for @helpSmsTitle.
  ///
  /// In uz, this message translates to:
  /// **'SMS yuborish'**
  String get helpSmsTitle;

  /// No description provided for @helpSmsBody.
  ///
  /// In uz, this message translates to:
  /// **'«Muhammadjonga ketyapman deb sms yoz»\nYoki bosqichma-bosqich: «Sms yoz» → kimga → nima deb → «Ha».\nYuborishdan oldin har doim tasdiq so\'raydi.'**
  String get helpSmsBody;

  /// No description provided for @helpReadTitle.
  ///
  /// In uz, this message translates to:
  /// **'Xabarlarni o\'qish'**
  String get helpReadTitle;

  /// No description provided for @helpReadBody.
  ///
  /// In uz, this message translates to:
  /// **'«Oxirgi sms ni o\'qi»\n«Telegramdan kelgan xabarni o\'qi»\nBuning uchun bildirishnomalarga ruxsat kerak. Faqat ruxsatdan keyin kelgan xabarlar o\'qiladi.'**
  String get helpReadBody;

  /// No description provided for @helpAppsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Ilovalar va kamera'**
  String get helpAppsTitle;

  /// No description provided for @helpAppsBody.
  ///
  /// In uz, this message translates to:
  /// **'«Telegramni och»\n«Sozlamalarni och»\n«Kamerani och»\n«Rasmga ol» yoki «Videoga ol» — kamera tayyor holda ochiladi, tugmani o\'zingiz bosasiz.'**
  String get helpAppsBody;

  /// No description provided for @helpPhoneTitle.
  ///
  /// In uz, this message translates to:
  /// **'Telefon boshqaruvi'**
  String get helpPhoneTitle;

  /// No description provided for @helpPhoneBody.
  ///
  /// In uz, this message translates to:
  /// **'«Fonarni yoq» / «Fonarni o\'chir»\n«Wi-Fi ni yoq», «Bluetoothni o\'chir», «Faol nuqtani yoq» — Android o\'zi yoqishga ruxsat bermaydi, shuning uchun kerakli oyna ochiladi.\n«Telefonni qulfla» — ekranni qulflaydi (faqat to\'liq versiyada).'**
  String get helpPhoneBody;

  /// No description provided for @helpInfoTitle.
  ///
  /// In uz, this message translates to:
  /// **'Vaqt va sana'**
  String get helpInfoTitle;

  /// No description provided for @helpInfoBody.
  ///
  /// In uz, this message translates to:
  /// **'«Soat nechi?»\n«Bugun sana qaysi?»\n«Bugun qaysi kun?»'**
  String get helpInfoBody;

  /// No description provided for @helpNicknamesTitle.
  ///
  /// In uz, this message translates to:
  /// **'Taxalluslar'**
  String get helpNicknamesTitle;

  /// No description provided for @helpNicknamesBody.
  ///
  /// In uz, this message translates to:
  /// **'«Akam», «onam», «dadam» kabi so\'zlarni kontaktga bog\'lash uchun «Taxalluslar» sahifasidan foydalaning.'**
  String get helpNicknamesBody;

  /// No description provided for @helpTipsTitle.
  ///
  /// In uz, this message translates to:
  /// **'Maslahatlar'**
  String get helpTipsTitle;

  /// No description provided for @helpTipsBody.
  ///
  /// In uz, this message translates to:
  /// **'• Aniq va ravon gapiring, telefonni og\'zingizga yaqinroq tuting.\n• Shovqinli joyda 1–2 soniya kuting.\n• Fonda ishlashni yoqing va batareya cheklovini o\'chiring — shunda ilova yopiq bo\'lsa ham eshitadi.\n• Telefon qayta yoqilgandan keyin bildirishnomadagi «Yoqish» tugmasini bosing.'**
  String get helpTipsBody;

  /// No description provided for @helpPrivacyTitle.
  ///
  /// In uz, this message translates to:
  /// **'Maxfiylik'**
  String get helpPrivacyTitle;

  /// No description provided for @helpPrivacyBody.
  ///
  /// In uz, this message translates to:
  /// **'Hamma narsa telefoningizda bajariladi: nutqni tanish ham, ovozli javob ham internetsiz. Ilovada internetga ulanish ruxsati umuman yo\'q. Ovoz yozib olinmaydi va hech qayerga yuborilmaydi.'**
  String get helpPrivacyBody;

  /// No description provided for @introNext.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi'**
  String get introNext;

  /// No description provided for @introStart.
  ///
  /// In uz, this message translates to:
  /// **'Boshlash'**
  String get introStart;

  /// No description provided for @introSkip.
  ///
  /// In uz, this message translates to:
  /// **'O\'tkazib yuborish'**
  String get introSkip;

  /// No description provided for @intro1Title.
  ///
  /// In uz, this message translates to:
  /// **'Yordamchiga salom'**
  String get intro1Title;

  /// No description provided for @intro1Body.
  ///
  /// In uz, this message translates to:
  /// **'O\'zbekcha ovozli yordamchi. Internetsiz, faqat telefoningizda ishlaydi.'**
  String get intro1Body;

  /// No description provided for @intro2Title.
  ///
  /// In uz, this message translates to:
  /// **'«Hey Jimi» deng'**
  String get intro2Title;

  /// No description provided for @intro2Body.
  ///
  /// In uz, this message translates to:
  /// **'Ilova yopiq bo\'lsa ham eshitadi. «Hey Jimi» deng, keyin buyruq bering — qo\'ng\'iroq, SMS, ilova ochish, chiroq va boshqalar.'**
  String get intro2Body;

  /// No description provided for @intro3Title.
  ///
  /// In uz, this message translates to:
  /// **'Nima deyish mumkin'**
  String get intro3Title;

  /// No description provided for @intro3Body.
  ///
  /// In uz, this message translates to:
  /// **'«Akamga qo\'ng\'iroq qil»\n«Telegramni och»\n«Soat nechi?»\n«Oxirgi smsni o\'qi»'**
  String get intro3Body;

  /// No description provided for @intro4Title.
  ///
  /// In uz, this message translates to:
  /// **'Ruxsatlar'**
  String get intro4Title;

  /// No description provided for @intro4Body.
  ///
  /// In uz, this message translates to:
  /// **'Keyingi oynada kerakli ruxsatlarni so\'raymiz. Hammasi faqat sizning buyruqlaringizni bajarish uchun.'**
  String get intro4Body;

  /// No description provided for @helpOpen.
  ///
  /// In uz, this message translates to:
  /// **'Yordam'**
  String get helpOpen;

  /// No description provided for @intentSetAlarm.
  ///
  /// In uz, this message translates to:
  /// **'Budilnik qo\'yish'**
  String get intentSetAlarm;

  /// No description provided for @intentCloseApps.
  ///
  /// In uz, this message translates to:
  /// **'Ilovalarni yopish'**
  String get intentCloseApps;

  /// No description provided for @intentPlayVideo.
  ///
  /// In uz, this message translates to:
  /// **'YouTube\'dan qo\'yish'**
  String get intentPlayVideo;

  /// No description provided for @alarmAsk.
  ///
  /// In uz, this message translates to:
  /// **'Soat nechiga budilnik qo\'yay?'**
  String get alarmAsk;

  /// No description provided for @alarmSet.
  ///
  /// In uz, this message translates to:
  /// **'Budilnik {time} ga qo\'yildi.'**
  String alarmSet(String time);

  /// No description provided for @alarmFailed.
  ///
  /// In uz, this message translates to:
  /// **'Budilnik qo\'yib bo\'lmadi.'**
  String get alarmFailed;

  /// No description provided for @appsClosed.
  ///
  /// In uz, this message translates to:
  /// **'Ilovalar yopildi.'**
  String get appsClosed;

  /// No description provided for @videoAsk.
  ///
  /// In uz, this message translates to:
  /// **'YouTube\'dan nimani qo\'yay?'**
  String get videoAsk;

  /// No description provided for @videoOpened.
  ///
  /// In uz, this message translates to:
  /// **'YouTube\'da «{name}» qidirilmoqda…'**
  String videoOpened(String name);

  /// No description provided for @telegramOpened.
  ///
  /// In uz, this message translates to:
  /// **'Telegram ochildi: {name}. Yuborish tugmasini bosing.'**
  String telegramOpened(String name);

  /// No description provided for @telegramFailed.
  ///
  /// In uz, this message translates to:
  /// **'Telegram topilmadi yoki ochilmadi.'**
  String get telegramFailed;

  /// No description provided for @helpAlarmTitle.
  ///
  /// In uz, this message translates to:
  /// **'Budilnik'**
  String get helpAlarmTitle;

  /// No description provided for @helpAlarmBody.
  ///
  /// In uz, this message translates to:
  /// **'«6 ga budilnik qo\'y» — eng yaqin 6:00 ga qo\'yadi (hozir 16:43 bo\'lsa — 18:00 ga, 20:00 bo\'lsa — ertalabki 6:00 ga).\n«Ertalab 7 ga budilnik qo\'y»\n«Yetti yarimga budilnik qo\'y»\n«10 minutdan keyin budilnik qo\'y»'**
  String get helpAlarmBody;

  /// No description provided for @helpMediaTitle.
  ///
  /// In uz, this message translates to:
  /// **'YouTube va Telegram'**
  String get helpMediaTitle;

  /// No description provided for @helpMediaBody.
  ///
  /// In uz, this message translates to:
  /// **'«YouTube\'dan Sherali Jo\'rayevni qo\'yib ber» — YouTube\'da qidiradi, videoni o\'zingiz tanlaysiz.\n«Telegramda Inomjonga salom deb yozib yubor» — Telegram suhbati ochiladi va matn yozilgan bo\'ladi, «Yuborish» tugmasini o\'zingiz bosasiz.\n«Barcha ilovalarni yop» — fondagi ilovalarni to\'xtatadi.'**
  String get helpMediaBody;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['uz'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'uz':
      return AppLocalizationsUz();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
