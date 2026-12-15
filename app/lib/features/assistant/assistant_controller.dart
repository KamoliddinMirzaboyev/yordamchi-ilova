import 'dart:async';
import 'dart:typed_data';

import 'package:asr/asr.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio_source.dart';
import '../../core/permissions.dart';
import '../../core/providers.dart';
import '../settings/settings_controller.dart';
import 'assistant_state.dart';

final assistantControllerProvider =
    NotifierProvider<AssistantController, AssistantState>(
      AssistantController.new,
    );

/// Drives one voice command: permission -> mic -> ASR -> intent, and keeps the
/// model warm between commands.
class AssistantController extends Notifier<AssistantState> {
  StreamSubscription<AsrResult>? _resultsSub;
  StreamSubscription<Float32List>? _audioSub;
  Completer<void>? _resultsDone;
  bool _ending = false;

  SpeechRecognizer get _recognizer => ref.read(recognizerProvider);
  AudioSource get _audio => ref.read(audioSourceProvider);
  PermissionsGateway get _permissions => ref.read(permissionsProvider);

  @override
  AssistantState build() {
    ref.onDispose(() {
      unawaited(_resultsSub?.cancel());
      unawaited(_audioSub?.cancel());
    });
    // Load the model once, right after the first read.
    Future<void>.microtask(loadModel);
    return const AssistantState();
  }

  Future<void> loadModel() async {
    state = state.copyWith(
      phase: AssistantPhase.loadingModel,
      clearError: true,
    );
    try {
      await _recognizer.init();
      state = state.copyWith(phase: AssistantPhase.ready);
    } on Object catch (e) {
      state = state.copyWith(
        phase: AssistantPhase.modelError,
        error: e.toString(),
      );
    }
  }

  /// The big mic button: starts a command, or ends it early.
  Future<void> toggle() async {
    switch (state.phase) {
      case AssistantPhase.ready:
        await _begin();
      case AssistantPhase.listening:
        await _end();
      case AssistantPhase.loadingModel ||
          AssistantPhase.modelError ||
          AssistantPhase.processing:
        break;
    }
  }

  Future<void> openSettings() => _permissions.openSettings();

  Future<void> _begin() async {
    var permission = await _permissions.status(AppPermission.microphone);
    if (permission != PermissionState.granted) {
      permission = await _permissions.request(AppPermission.microphone);
    }
    if (permission != PermissionState.granted) {
      state = state.copyWith(permission: permission);
      return;
    }

    final settings = await ref.read(settingsProvider.future);
    try {
      final results = _recognizer.start(language: settings.asrLanguage);
      final audio = await _audio.start();
      _ending = false;
      state = state.copyWith(
        phase: AssistantPhase.listening,
        permission: permission,
        clearResult: true,
        clearError: true,
      );
      final done = _resultsDone = Completer<void>();
      _resultsSub = results.listen(
        _onResult,
        onError: _onError,
        onDone: () {
          if (!done.isCompleted) {
            done.complete();
          }
        },
      );
      _audioSub = audio.listen(_recognizer.pushAudio, onError: _onError);
    } on Object catch (e) {
      await _recognizer.finish();
      state = state.copyWith(
        phase: AssistantPhase.ready,
        permission: permission,
        error: e.toString(),
      );
    }
  }

  void _onResult(AsrResult r) {
    state = state.copyWith(
      transcript: r.text,
      intent: ref.read(intentParserProvider).parse(r.text),
    );
    final autoStop =
        ref.read(settingsProvider).value?.autoStopOnEndOfTurn ?? true;
    if (r.endOfTurn && autoStop && state.phase == AssistantPhase.listening) {
      unawaited(_end());
    }
  }

  void _onError(Object e) {
    state = state.copyWith(error: e.toString());
  }

  Future<void> _end() async {
    if (_ending) {
      return;
    }
    _ending = true;
    final released = Stopwatch()..start();
    state = state.copyWith(phase: AssistantPhase.processing);
    await _audioSub?.cancel();
    _audioSub = null;
    await _audio.stop();
    await _recognizer.finish();
    // The recognizer closes the stream right before finish() returns; give the
    // listener a moment to deliver the last update.
    await _resultsDone?.future.timeout(
      const Duration(seconds: 1),
      onTimeout: () {},
    );
    _resultsSub = null;
    _resultsDone = null;
    state = state.copyWith(
      phase: AssistantPhase.ready,
      latencyMs: released.elapsedMilliseconds,
    );
  }
}
