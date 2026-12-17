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
      nlu.IntentType.playVideo => l10n.intentPlayVideo,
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
    CallPromptKind.videoAsk => l10n.videoAsk,
    CallPromptKind.videoOpened => l10n.videoOpened(prompt.messageText ?? ''),
    CallPromptKind.telegramOpened => l10n.telegramOpened(name),
    CallPromptKind.telegramFailed => l10n.telegramFailed,
    CallPromptKind.cameraPhoto => l10n.cameraPhoto,
    CallPromptKind.cameraVideo => l10n.cameraVideo,
    CallPromptKind.flashOn => l10n.flashOn,
    CallPromptKind.flashOff => l10n.flashOff,
    CallPromptKind.flashFailed => l10n.flashFailed,
    CallPromptKind.panelOpened => switch (prompt.messageText) {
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
    CallPromptKind.timeIs || CallPromptKind.dateIs => prompt.messageText ?? '',
    CallPromptKind.noMessages => l10n.noMessages,
    CallPromptKind.needsListener => l10n.needsListener,
  };
}
