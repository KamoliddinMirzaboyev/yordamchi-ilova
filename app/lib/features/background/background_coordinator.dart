import 'dart:async';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
/// - the notification text and short beeps follow what the assistant is doing, so it is
///   usable without looking at the screen;
/// - the service follows the "background mode" setting.
final backgroundCoordinatorProvider = Provider<BackgroundCoordinator>((ref) {
  final coordinator = BackgroundCoordinator(ref);
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

class BackgroundCoordinator {
  BackgroundCoordinator(this._ref) {
    _triggers = _bridge.triggers.listen(
      (_) => _ref.read(assistantControllerProvider.notifier).toggle(),
    );
    _ref.listen(assistantControllerProvider, _onAssistantChanged);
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
  bool? _serviceWanted;

  BackgroundBridge get _bridge => _ref.read(backgroundBridgeProvider);

  // Text without a BuildContext: the app is Uzbek-only.
  AppLocalizations get _l10n => lookupAppLocalizations(const Locale('uz'));

  void dispose() => unawaited(_triggers.cancel());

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
    if (_serviceWanted == wanted) {
      return;
    }
    _serviceWanted = wanted;
    if (!wanted) {
      await _bridge.stopService();
      return;
    }
    final mic = await _ref
        .read(permissionsProvider)
        .status(AppPermission.microphone);
    if (mic != PermissionState.granted) {
      return; // The settings page shows the missing permission.
    }
    if (await _bridge.startService()) {
      await _publishStatus(_ref.read(assistantControllerProvider));
    }
  }

  void _onAssistantChanged(AssistantState? previous, AssistantState next) {
    if (previous?.phase != next.phase) {
      unawaited(_beepFor(previous?.phase, next));
    }
    // Updating the notification on every partial word would flicker; phase changes are enough.
    if (previous?.phase != next.phase || previous?.intent != next.intent) {
      if (next.phase != AssistantPhase.listening ||
          previous?.phase != next.phase) {
        unawaited(_publishStatus(next));
      }
    }
  }

  Future<void> _beepFor(AssistantPhase? from, AssistantState to) async {
    if (to.phase == AssistantPhase.listening) {
      await _bridge.beep(BeepKind.start);
    } else if (to.phase == AssistantPhase.ready &&
        (from == AssistantPhase.listening ||
            from == AssistantPhase.processing)) {
      final understood = to.transcript.isNotEmpty && to.intent != null;
      await _bridge.beep(understood ? BeepKind.done : BeepKind.error);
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
            : '«${s.transcript}» → ${intentTitle(l10n, s.intent!.type)}',
    };
    await _bridge.updateStatus(title: l10n.appTitle, text: text);
  }
}
