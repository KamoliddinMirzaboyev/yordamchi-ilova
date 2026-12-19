import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:nlu/nlu.dart' show IntentType;

import '../../core/background_bridge.dart';
import '../../core/permissions.dart';
import '../../core/providers.dart';
import '../../core/settings_store.dart' show defaultWakeName;
import '../../l10n/app_localizations.dart';
import '../assistant/assistant_controller.dart';
import '../assistant/assistant_state.dart';
import '../assistant/intent_labels.dart';
import '../settings/settings_controller.dart';

/// Glue between the Android foreground service and the assistant:
/// - a trigger (notification button, tile, headset) starts/stops a voice command;
/// - the notification text follows what the assistant is doing, so it is
///   usable without looking at the screen;
/// - the service follows the "background mode" setting.
final backgroundCoordinatorProvider = Provider<BackgroundCoordinator>((ref) {
  final coordinator = BackgroundCoordinator(ref);
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

class BackgroundCoordinator {
  BackgroundCoordinator(this._ref) {
    _triggers = _bridge.triggers.listen((source) {
      if (kDebugMode && source.startsWith('say:')) {
        // Debug builds: `adb ... DebugCallReceiver --es say "text"` speaks a sentence.
        unawaited(_ref.read(voiceProvider).speak(source.substring(4)));
        return;
      }
      unawaited(_ref.read(assistantControllerProvider.notifier).toggle());
    });
    _dismissals = _bridge.dismissals.listen(
      (_) => unawaited(
        _ref.read(assistantControllerProvider.notifier).cancelCommand(),
      ),
    );
    _ticks = _bridge.ticks.listen(
      (_) => unawaited(
        _ref.read(assistantControllerProvider.notifier).checkHealth(),
      ),
    );
    _stops = _bridge.stopPressed.listen(
      (_) => unawaited(
        _ref
            .read(settingsProvider.notifier)
            .change((s) => s.copyWith(backgroundEnabled: false)),
      ),
    );
    _ref.listen(assistantControllerProvider, _onAssistantChanged);
    _levels = _ref
        .read(assistantControllerProvider.notifier)
        .levels
        .listen(_onLevel);
    _ref.listen(
      settingsProvider,
      (_, next) => _syncService(next.value?.backgroundEnabled ?? false),
    );
    // Settings load asynchronously; apply the stored value once they are in.
    unawaited(
      _ref
          .read(settingsProvider.future)
          .then((s) => _syncService(s.backgroundEnabled)),
    );
  }

  final Ref _ref;
  late final StreamSubscription<String> _triggers;
  late final StreamSubscription<double> _levels;
  late final StreamSubscription<void> _dismissals;
  late final StreamSubscription<void> _ticks;
  late final StreamSubscription<void> _stops;
  DateTime _lastLevel = DateTime.fromMillisecondsSinceEpoch(0);
  bool? _serviceWanted;
  bool _starting = false;
  Timer? _overlayTimer;

  BackgroundBridge get _bridge => _ref.read(backgroundBridgeProvider);

  // Text without a BuildContext: the app is Uzbek-only.
  AppLocalizations get _l10n => lookupAppLocalizations(const Locale('uz'));

  void dispose() {
    _overlayTimer?.cancel();
    unawaited(_triggers.cancel());
    unawaited(_levels.cancel());
    unawaited(_dismissals.cancel());
    unawaited(_ticks.cancel());
    unawaited(_stops.cancel());
  }

  /// The settings switch. Returns false (and changes nothing) if the microphone permission is refused,
  /// because the service cannot listen without it.
  Future<bool> setEnabled(bool enabled) async {
    if (enabled) {
      final permissions = _ref.read(permissionsProvider);
      var mic = await permissions.status(AppPermission.microphone);
      if (mic != PermissionState.granted) {
        mic = await permissions.request(AppPermission.microphone);
      }
      if (mic != PermissionState.granted) {
        return false;
      }
      // Only needed to SEE the notification; the service works without it.
      if (await permissions.status(AppPermission.notifications) !=
          PermissionState.granted) {
        await permissions.request(AppPermission.notifications);
      }
    }
    await _ref
        .read(settingsProvider.notifier)
        .change((s) => s.copyWith(backgroundEnabled: enabled));
    return true;
  }

  Future<void> _syncService(bool wanted) async {
    if (!wanted) {
      if (_serviceWanted != false) {
        _serviceWanted = false;
        await _bridge.stopService();
      }
      return;
    }
    _serviceWanted = true;
    if (_starting) {
      return;
    }
    _starting = true;
    try {
      if (await _bridge.isRunning()) {
        return;
      }
      // On a fresh install the settings arrive before the microphone is allowed: then this
      // returns here, and [_onAssistantChanged] starts the service once listening begins.
      final mic = await _ref
          .read(permissionsProvider)
          .status(AppPermission.microphone);
      if (mic != PermissionState.granted) {
        return; // The settings page shows the missing permission.
      }
      if (await _bridge.startService()) {
        await _publishStatus(_ref.read(assistantControllerProvider));
      }
    } finally {
      _starting = false;
    }
  }

  void _onAssistantChanged(AssistantState? previous, AssistantState next) {
    _updateOverlay(previous, next);
    // Listening for the wake word means the microphone works: make sure the service that keeps
    // it open with the app closed is running (it may have been refused or stopped before).
    if (next.phase == AssistantPhase.armed &&
        previous?.phase != AssistantPhase.armed &&
        _serviceWanted == true) {
      unawaited(_syncService(true));
    }
    if (previous?.phase != next.phase) {
      // Heard with the phone locked or the screen off: light it so the user sees it listening.
      if (next.phase == AssistantPhase.listening &&
          !_ref.read(appVisibleProvider)()) {
        unawaited(_bridge.wakeScreen());
      }
    }
    // Updating the notification on every partial word would flicker; phase changes are enough.
    if (previous?.phase != next.phase || previous?.intent != next.intent) {
      if (next.phase != AssistantPhase.listening ||
          previous?.phase != next.phase) {
        unawaited(_publishStatus(next));
      }
    }
  }

  Future<void> _publishStatus(AssistantState s) async {
    final l10n = _l10n;
    final text = switch (s.phase) {
      AssistantPhase.loadingModel => l10n.statusLoadingModel,
      AssistantPhase.modelError => l10n.modelLoadError(s.error ?? ''),
      AssistantPhase.armed => l10n.statusArmed(
        _ref.read(settingsProvider).value?.wakeName ?? defaultWakeName,
      ),
      AssistantPhase.listening => l10n.statusListening,
      AssistantPhase.processing => l10n.statusProcessing,
      AssistantPhase.ready =>
        s.transcript.isEmpty || s.intent == null
            ? l10n.statusReady
            : '«${displayText(s.transcript)}» → ${intentTitle(l10n, s.intent!.type)}',
    };
    await _bridge.updateStatus(title: l10n.appTitle, text: text);
  }

  /// Microphone loudness for the card's animation, at most ~12 times per second.
  void _onLevel(double level) {
    if (_ref.read(appVisibleProvider)()) {
      return;
    }
    final now = DateTime.now();
    if (now.difference(_lastLevel) < const Duration(milliseconds: 80)) {
      return;
    }
    _lastLevel = now;
    unawaited(_bridge.overlayLevel(level));
  }

  /// The small card over other apps (only when our own screen is not in front).
  void _updateOverlay(AssistantState? previous, AssistantState next) {
    if (_ref.read(appVisibleProvider)()) {
      _hideOverlay();
      return;
    }
    final l10n = _l10n;
    final prompt = next.callPrompt;
    switch (next.phase) {
      case AssistantPhase.listening:
        _overlayTimer?.cancel();
        final asking = prompt != null && _isQuestion(prompt.kind);
        unawaited(
          _bridge.overlayShow(
            status: asking
                ? callPromptText(l10n, prompt)
                : l10n.statusListening,
            text: next.transcript.isEmpty
                ? l10n.overlayHint
                : tailText(displayText(next.transcript)),
            mode: OverlayMode.listening,
          ),
        );
      case AssistantPhase.processing:
        _overlayTimer?.cancel();
        unawaited(
          _bridge.overlayShow(
            status: l10n.statusProcessing,
            text: tailText(displayText(next.transcript)),
            mode: OverlayMode.thinking,
          ),
        );
      case AssistantPhase.ready || AssistantPhase.armed:
        final justFinished =
            previous?.phase == AssistantPhase.listening ||
            previous?.phase == AssistantPhase.processing;
        // The call question arrives a moment after the phase changes: keep updating the card.
        final showing = justFinished || (_overlayTimer?.isActive ?? false);
        final hasResult = next.transcript.isNotEmpty || prompt != null;
        // The job is done (call placed, app opened...): the card goes away at once.
        if (prompt != null && _isDone(prompt.kind) && showing) {
          _hideOverlay();
          return;
        }
        if (showing && hasResult) {
          unawaited(
            _bridge.overlayShow(
              status: prompt != null
                  ? callPromptText(l10n, prompt)
                  : (next.intent == null
                        ? l10n.intentUnknown
                        : intentTitle(l10n, next.intent!.type)),
              text: prompt != null && _isChoice(prompt.kind)
                  ? [
                      for (final (i, c) in prompt.candidates.indexed)
                        '${i + 1}) ${c.contact.displayName}',
                    ].join('\n')
                  : prompt?.kind == CallPromptKind.messagesRead
                  ? (prompt?.messageText ?? '')
                  : tailText(displayText(next.transcript)),
              mode: _resultMode(next),
            ),
          );
          if (justFinished || prompt != previous?.callPrompt) {
            _overlayTimer?.cancel();
            _overlayTimer = Timer(
              _ref.read(overlayLingerProvider),
              _hideOverlay,
            );
          }
        } else {
          _hideOverlay();
        }
      case AssistantPhase.loadingModel || AssistantPhase.modelError:
        break;
    }
  }

  /// Results after which nothing more is expected from the user.
  static bool _isDone(CallPromptKind k) =>
      k == CallPromptKind.dialed ||
      k == CallPromptKind.appOpened ||
      k == CallPromptKind.smsComposeOpened ||
      k == CallPromptKind.alarmSet ||
      k == CallPromptKind.appsClosed ||
      k == CallPromptKind.videoOpened ||
      k == CallPromptKind.telegramOpened ||
      k == CallPromptKind.telegramSent ||
      k == CallPromptKind.videoPlaying ||
      k == CallPromptKind.cameraPhoto ||
      k == CallPromptKind.cameraVideo ||
      k == CallPromptKind.flashOn ||
      k == CallPromptKind.flashOff ||
      k == CallPromptKind.panelOpened ||
      k == CallPromptKind.locked;

  static bool _isChoice(CallPromptKind k) =>
      k == CallPromptKind.choose || k == CallPromptKind.smsChoose;

  /// Prompts that wait for a spoken answer.
  static bool _isQuestion(CallPromptKind k) =>
      expectsAnswer(k) ||
      k == CallPromptKind.confirm ||
      k == CallPromptKind.noQuery ||
      k == CallPromptKind.appAsk ||
      k == CallPromptKind.smsAskContact ||
      k == CallPromptKind.smsAskBody ||
      k == CallPromptKind.smsConfirm ||
      _isChoice(k);

  /// Green-ish result for a command that was understood, red for one that was not or failed.
  OverlayMode _resultMode(AssistantState s) {
    final prompt = s.callPrompt;
    if (prompt != null) {
      return switch (prompt.kind) {
        CallPromptKind.confirm ||
        CallPromptKind.choose ||
        CallPromptKind.dialed ||
        CallPromptKind.smsAskContact ||
        CallPromptKind.smsAskBody ||
        CallPromptKind.smsConfirm ||
        CallPromptKind.smsChoose ||
        CallPromptKind.smsSent ||
        CallPromptKind.smsComposeOpened ||
        CallPromptKind.alarmAsk ||
        CallPromptKind.alarmSet ||
        CallPromptKind.appsClosed ||
        CallPromptKind.videoAsk ||
        CallPromptKind.videoOpened ||
        CallPromptKind.telegramOpened ||
        CallPromptKind.telegramSent ||
        CallPromptKind.videoPlaying ||
        CallPromptKind.appAsk ||
        CallPromptKind.appOpened ||
        CallPromptKind.cameraPhoto ||
        CallPromptKind.cameraVideo ||
        CallPromptKind.flashOn ||
        CallPromptKind.flashOff ||
        CallPromptKind.panelOpened ||
        CallPromptKind.locked ||
        CallPromptKind.lockNeedsAdmin ||
        CallPromptKind.messagesRead ||
        CallPromptKind.timeIs ||
        CallPromptKind.silentOn ||
        CallPromptKind.silentVibrate ||
        CallPromptKind.silentOff ||
        CallPromptKind.reminderSet ||
        CallPromptKind.screenshotDone ||
        CallPromptKind.weatherIs ||
        CallPromptKind.prayerIs ||
        CallPromptKind.currencyIs ||
        CallPromptKind.dateIs => OverlayMode.result,
        _ => OverlayMode.error,
      };
    }
    final type = s.intent?.type;
    return type == null || type == IntentType.unknown
        ? OverlayMode.error
        : OverlayMode.result;
  }

  void _hideOverlay() {
    _overlayTimer?.cancel();
    _overlayTimer = null;
    unawaited(_bridge.overlayHide());
  }
}
