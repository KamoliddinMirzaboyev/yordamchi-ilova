import 'package:nlu/nlu.dart';

import '../../core/permissions.dart';

enum AssistantPhase { loadingModel, modelError, ready, listening, processing }

class AssistantState {
  const AssistantState({
    this.phase = AssistantPhase.loadingModel,
    this.transcript = '',
    this.intent,
    this.permission,
    this.error,
    this.latencyMs,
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

  AssistantState copyWith({
    AssistantPhase? phase,
    String? transcript,
    Intent? intent,
    PermissionState? permission,
    String? error,
    int? latencyMs,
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
    );
  }
}
