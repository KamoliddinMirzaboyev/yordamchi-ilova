import 'package:nlu/nlu.dart' as nlu;

import '../../l10n/app_localizations.dart';
import 'assistant_state.dart';

/// Human-readable (Uzbek) name of a parsed command.
String intentTitle(AppLocalizations l10n, nlu.IntentType type) =>
    switch (type) {
      nlu.IntentType.call => l10n.intentCall,
      nlu.IntentType.sendMessage => l10n.intentSendMessage,
      nlu.IntentType.readMessages => l10n.intentReadMessages,
      nlu.IntentType.cancel => l10n.intentCancel,
      nlu.IntentType.confirmYes => l10n.intentConfirmYes,
      nlu.IntentType.confirmNo => l10n.intentConfirmNo,
      nlu.IntentType.choose => l10n.intentChoose,
      nlu.IntentType.openApp => l10n.intentOpenApp,
      nlu.IntentType.takePhoto => l10n.intentTakePhoto,
      nlu.IntentType.recordVideo => l10n.intentRecordVideo,
      nlu.IntentType.systemToggle => l10n.intentSystemToggle,
      nlu.IntentType.lockScreen => l10n.intentLockScreen,
      nlu.IntentType.tellTime => l10n.intentTellTime,
      nlu.IntentType.tellDate => l10n.intentTellDate,
      nlu.IntentType.setAlarm => l10n.intentSetAlarm,
      nlu.IntentType.closeApps => l10n.intentCloseApps,
      nlu.IntentType.closeApp => l10n.intentCloseApp,
      nlu.IntentType.playVideo => l10n.intentPlayVideo,
      nlu.IntentType.openWebsite => l10n.intentOpenWebsite,
      nlu.IntentType.openFolder => l10n.intentOpenFolder,
      nlu.IntentType.webSearch => l10n.intentWebSearch,
      nlu.IntentType.silentMode => l10n.intentSilentMode,
      nlu.IntentType.setReminder => l10n.intentSetReminder,
      nlu.IntentType.screenshot => l10n.intentScreenshot,
      nlu.IntentType.convertCurrency => l10n.intentConvertCurrency,
      nlu.IntentType.tellWeather => l10n.intentTellWeather,
      nlu.IntentType.tellPrayer => l10n.intentTellPrayer,
      nlu.IntentType.unknown => l10n.intentUnknown,
    };

/// A recognized sentence as the user should read it: Uzbek Latin (the model may answer in
/// Cyrillic), first letter capital.
String displayText(String text) {
  final t = nlu.transliterate(text).trim();
  return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
}

/// The last [max] characters, so a long live transcript keeps showing the newest words.
String tailText(String text, {int max = 110}) {
  if (text.length <= max) {
    return text;
  }
  final cut = text.substring(text.length - max);
  final space = cut.indexOf(' ');
  return '…${space < 0 ? cut : cut.substring(space + 1)}';
}

/// The question or result line of the call flow.
String callPromptText(AppLocalizations l10n, CallPrompt prompt) {
  final name = prompt.first?.contact.displayName ?? '';
  return switch (prompt.kind) {
    CallPromptKind.confirm => l10n.callConfirm(name),
    CallPromptKind.choose => l10n.callChoose,
    CallPromptKind.notFound => l10n.callNotFound,
    CallPromptKind.noQuery => l10n.callNoQuery,
    CallPromptKind.noNumber => l10n.callNoNumber(name),
    CallPromptKind.needsContacts => l10n.callNeedsContacts,
    CallPromptKind.needsPhone => l10n.callNeedsPhone,
    CallPromptKind.dialed => l10n.callDialed(name),
    CallPromptKind.failed => l10n.callFailed,
    CallPromptKind.smsAskContact => l10n.smsAskContact,
    CallPromptKind.smsAskBody => l10n.smsAskBody(name),
    CallPromptKind.smsConfirm => l10n.smsConfirm(
      name,
      prompt.messageText ?? '',
    ),
    CallPromptKind.smsChoose => l10n.smsChoose,
    CallPromptKind.smsSent => l10n.smsSent(name, prompt.messageText ?? ''),
    CallPromptKind.smsFailed => l10n.smsFailed,
    CallPromptKind.smsComposeOpened => l10n.smsComposeOpened,
    CallPromptKind.lockUnavailable => l10n.lockUnavailable,
    CallPromptKind.needsSms => l10n.smsNeedsPermission,
    CallPromptKind.appAsk => l10n.appAsk,
    CallPromptKind.appOpened => l10n.appOpened(prompt.messageText ?? ''),
    CallPromptKind.appNotFound => l10n.appNotFound(prompt.messageText ?? ''),
    CallPromptKind.appFailed => l10n.appFailed,
    CallPromptKind.alarmAsk => l10n.alarmAsk,
    CallPromptKind.alarmSet => l10n.alarmSet(prompt.messageText ?? ''),
    CallPromptKind.alarmFailed => l10n.alarmFailed,
    CallPromptKind.appsClosed => l10n.appsClosed,
    CallPromptKind.appClosedNamed => l10n.appClosedNamed(
      prompt.messageText ?? '',
    ),
    CallPromptKind.appNotRunning => l10n.appNotRunning(
      prompt.messageText ?? '',
    ),
    CallPromptKind.silentOn => l10n.silentOn,
    CallPromptKind.silentVibrate => l10n.silentVibrate,
    CallPromptKind.silentOff => l10n.silentOff,
    CallPromptKind.silentFailed => l10n.silentFailed,
    CallPromptKind.reminderSet => l10n.reminderSet(prompt.messageText ?? ''),
    CallPromptKind.reminderFailed => l10n.reminderFailed,
    CallPromptKind.screenshotDone => l10n.screenshotDone,
    CallPromptKind.screenshotNeedsHelper => l10n.screenshotNeedsHelper,
    CallPromptKind.videoAsk => l10n.videoAsk,
    CallPromptKind.videoOpened => l10n.videoOpened(prompt.messageText ?? ''),
    CallPromptKind.telegramOpened => l10n.telegramOpened(name),
    CallPromptKind.telegramFailed => l10n.telegramFailed,
    CallPromptKind.telegramSent => l10n.telegramSent(name),
    CallPromptKind.videoPlaying => l10n.videoPlaying(prompt.messageText ?? ''),
    CallPromptKind.cameraPhoto => l10n.cameraPhoto,
    CallPromptKind.cameraVideo => l10n.cameraVideo,
    CallPromptKind.flashOn => l10n.flashOn,
    CallPromptKind.flashOff => l10n.flashOff,
    CallPromptKind.flashFailed => l10n.flashFailed,
    CallPromptKind.panelOpened => switch (prompt.messageText) {
      'wifi:1:auto' => l10n.autoWifiOn,
      'wifi:0:auto' => l10n.autoWifiOff,
      'bluetooth:1:auto' => l10n.autoBluetoothOn,
      'bluetooth:0:auto' => l10n.autoBluetoothOff,
      'hotspot:1:auto' => l10n.autoHotspotOn,
      'hotspot:0:auto' => l10n.autoHotspotOff,
      'mobileData:1:auto' => l10n.autoDataOn,
      'mobileData:0:auto' => l10n.autoDataOff,
      'mobileData:1' => l10n.panelDataOn,
      'mobileData:0' => l10n.panelDataOff,
      'wifi:1' => l10n.panelWifiOn,
      'wifi:0' => l10n.panelWifiOff,
      'bluetooth:1' => l10n.panelBluetoothOn,
      'bluetooth:0' => l10n.panelBluetoothOff,
      'hotspot:1' => l10n.panelHotspotOn,
      _ => l10n.panelHotspotOff,
    },
    CallPromptKind.panelFailed => l10n.panelFailed,
    CallPromptKind.locked => l10n.locked,
    CallPromptKind.lockNeedsAdmin => l10n.lockNeedsAdmin,
    CallPromptKind.lockFailed => l10n.lockFailed,
    CallPromptKind.messagesRead => prompt.messageText ?? '',
    CallPromptKind.timeIs ||
    CallPromptKind.dateIs ||
    CallPromptKind.weatherIs ||
    CallPromptKind.prayerIs ||
    CallPromptKind.currencyIs => prompt.messageText ?? '',
    CallPromptKind.noInternet => l10n.noInternet,
    CallPromptKind.notUnderstood => l10n.notUnderstood,
    CallPromptKind.giveUp => l10n.giveUp,
    CallPromptKind.noMessages => l10n.noMessages,
    CallPromptKind.needsListener => l10n.needsListener,
    CallPromptKind.phoneOnly => l10n.phoneOnly,
    CallPromptKind.switchFailed => l10n.switchFailed,
    CallPromptKind.folderOpened => l10n.folderOpened(prompt.messageText ?? ''),
    CallPromptKind.folderNotFound => l10n.folderNotFound(
      prompt.messageText ?? '',
    ),
    CallPromptKind.websiteOpened => l10n.websiteOpened(
      prompt.messageText ?? '',
    ),
    CallPromptKind.webSearchOpened => l10n.webSearchOpened(
      prompt.messageText ?? '',
    ),
  };
}
