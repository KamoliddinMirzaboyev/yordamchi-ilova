import 'package:nlu/nlu.dart';

import '../../core/permissions.dart';

enum AssistantPhase {
  loadingModel,
  modelError,
  ready,

  /// Background wake-word mode: quietly waiting for "Hey Jimi".
  armed,
  listening,
  processing,
}

/// What the call flow shows after a "call ..." command.
enum CallPromptKind {
  /// One contact found: waiting for yes/no.
  confirm,

  /// Several close contacts: the user picks one.
  choose,
  notFound,
  noQuery,
  noNumber,
  needsContacts,
  needsPhone,
  dialed,
  failed,

  /// SMS flow: who to write to / what to write / send it? / which contact / result.
  smsAskContact,
  smsAskBody,
  smsConfirm,
  smsChoose,
  smsSent,
  smsFailed,
  needsSms,

  /// Google Play build: the SMS app was opened with the text ready.
  smsComposeOpened,

  /// Apps and camera: which app / opened / unknown app / could not start / camera opened.
  appAsk,
  appOpened,
  appNotFound,
  appFailed,
  cameraPhoto,
  cameraVideo,

  /// Phone controls. [CallPrompt.messageText] holds the thing's name.
  flashOn,
  flashOff,
  flashFailed,
  panelOpened,
  panelFailed,
  locked,
  lockNeedsAdmin,
  lockFailed,
  lockUnavailable,

  /// Alarm: asks for the time / set (messageText = "18:00") / failed.
  alarmAsk,
  alarmSet,
  alarmFailed,

  /// "Close all apps" done (messageText = how many).
  appsClosed,

  /// One or more named apps were quit (messageText = their names) / none of them was open.
  appClosedNamed,
  appNotRunning,
  silentOn,
  silentVibrate,
  silentOff,
  silentFailed,
  reminderSet,
  reminderFailed,
  screenshotDone,
  screenshotNeedsHelper,

  /// YouTube: what to play / opened (messageText = the search words).
  videoAsk,
  videoOpened,

  /// Telegram chat opened with the text typed in / Telegram could not be opened.
  telegramOpened,
  telegramFailed,

  /// The accessibility helper is on: the message is being sent / the first video is being opened.
  telegramSent,
  videoPlaying,

  /// Reading messages: [CallPrompt.messageText] holds the text to show.
  messagesRead,

  /// Time and date: [CallPrompt.messageText] is shown, [CallPrompt.spoken] is read aloud.
  timeIs,
  dateIs,

  /// Weather / prayer times / exchange rate: [CallPrompt.messageText] is shown, [CallPrompt.spoken] read.
  weatherIs,
  prayerIs,
  currencyIs,
  noInternet,

  /// Not understood: asks again (the user can just speak again); [giveUp] after a few misses.
  notUnderstood,
  giveUp,
  noMessages,
  needsListener,

  /// A phone-only command (call, SMS, flashlight...) on a laptop.
  phoneOnly,

  /// A laptop could not switch Wi-Fi, Bluetooth or the hotspot itself.
  switchFailed,

  /// The browser opened a site / a search (messageText = the address / the words).
  websiteOpened,

  /// A laptop folder opened (messageText = its name) / none by that name.
  folderOpened,
  folderNotFound,
  webSearchOpened,
}

/// Prompts that wait for a spoken answer.
bool expectsAnswer(CallPromptKind k) =>
    k == CallPromptKind.confirm ||
    k == CallPromptKind.choose ||
    k == CallPromptKind.noQuery ||
    k == CallPromptKind.appAsk ||
    k == CallPromptKind.notUnderstood ||
    k == CallPromptKind.alarmAsk ||
    k == CallPromptKind.videoAsk ||
    k == CallPromptKind.smsAskContact ||
    k == CallPromptKind.smsAskBody ||
    k == CallPromptKind.smsConfirm ||
    k == CallPromptKind.smsChoose;

class CallPrompt {
  const CallPrompt(
    this.kind, {
    this.candidates = const [],
    this.messageText,
    this.spoken,
  });

  /// Text to read aloud when it differs from what is shown.
  final String? spoken;

  /// The SMS text, for the SMS kinds that show it.
  final String? messageText;

  final CallPromptKind kind;

  /// For [CallPromptKind.confirm] exactly one; for [CallPromptKind.choose] up to three.
  final List<ContactCandidate> candidates;

  ContactCandidate? get first => candidates.isEmpty ? null : candidates.first;
}

class AssistantState {
  const AssistantState({
    this.phase = AssistantPhase.loadingModel,
    this.transcript = '',
    this.intent,
    this.permission,
    this.error,
    this.latencyMs,
    this.callPrompt,
  });

  final AssistantPhase phase;

  /// Live text of the current (or last) command.
  final String transcript;

  /// What the parser makes of [transcript]; shown as debug text.
  final Intent? intent;

  /// Last known microphone permission; null until the first request.
  final PermissionState? permission;

  /// Last error (model loading or recording), shown to the user.
  final String? error;

  /// Button release -> final text, in ms (for the debug screen).
  final int? latencyMs;

  /// Open question of the call flow, if any.
  final CallPrompt? callPrompt;

  AssistantState copyWith({
    AssistantPhase? phase,
    String? transcript,
    Intent? intent,
    PermissionState? permission,
    String? error,
    int? latencyMs,
    CallPrompt? callPrompt,
    bool clearCallPrompt = false,
    bool clearResult = false,
    bool clearError = false,
  }) {
    return AssistantState(
      phase: phase ?? this.phase,
      transcript: clearResult ? '' : (transcript ?? this.transcript),
      intent: clearResult ? null : (intent ?? this.intent),
      permission: permission ?? this.permission,
      error: clearError ? null : (error ?? this.error),
      latencyMs: clearResult ? null : (latencyMs ?? this.latencyMs),
      callPrompt: clearCallPrompt ? null : (callPrompt ?? this.callPrompt),
    );
  }
}
