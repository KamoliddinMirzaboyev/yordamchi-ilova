import 'dart:async';
import 'dart:typed_data';

import 'package:asr/asr.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nlu/nlu.dart'
    show ContactCandidate, ContactResolver, IntentType, ResolveStatus;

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

  /// The next utterance is the answer to a yes/no question, not a new command.
  bool _answering = false;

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
        await _begin(answering: false);
      case AssistantPhase.listening:
        await _end();
      case AssistantPhase.loadingModel ||
          AssistantPhase.modelError ||
          AssistantPhase.processing:
        break;
    }
  }

  Future<void> openSettings() => _permissions.openSettings();

  Future<void> _begin({required bool answering}) async {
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
      _answering = answering;
      state = state.copyWith(
        phase: AssistantPhase.listening,
        permission: permission,
        clearResult: true,
        clearError: true,
        clearCallPrompt: !answering,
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
    await _afterCommand();
  }

  // ---- call flow -------------------------------------------------------

  Future<void> _afterCommand() async {
    final type = state.intent?.type;
    if (_answering) {
      _answering = false;
      final prompt = state.callPrompt;
      if (prompt?.kind != CallPromptKind.confirm) {
        return;
      }
      switch (type) {
        case IntentType.confirmYes:
          await _dial(prompt!.first!);
        case IntentType.confirmNo || IntentType.cancel:
          await dismissCall();
        default:
          // Not understood: leave the Yes/No buttons on the screen.
          break;
      }
      return;
    }
    if (type == IntentType.call) {
      await _startCall(state.intent!.contactQuery);
    }
  }

  Future<void> _startCall(String? query) async {
    if (query == null || query.trim().isEmpty) {
      _prompt(CallPromptKind.noQuery);
      return;
    }
    var contacts = await _permissions.status(AppPermission.contacts);
    if (contacts != PermissionState.granted) {
      contacts = await _permissions.request(AppPermission.contacts);
    }
    if (contacts != PermissionState.granted) {
      _prompt(CallPromptKind.needsContacts);
      return;
    }
    final resolver = ContactResolver(
      contacts: await ref.read(contactsRepositoryProvider).loadAll(),
      aliases: await ref.read(aliasStoreProvider).load(),
    );
    final result = resolver.resolve(query);
    switch (result.status) {
      case ResolveStatus.resolved:
        final best = result.best!;
        if (best.contact.phoneNumber == null) {
          _prompt(CallPromptKind.noNumber, [best]);
          return;
        }
        _prompt(CallPromptKind.confirm, [best]);
        // Listen for "ha" / "yo'q" without another tap; the buttons stay as a fallback.
        await _begin(answering: true);
      case ResolveStatus.ambiguous:
        _prompt(CallPromptKind.choose, [
          for (final c in result.candidates)
            if (c.contact.phoneNumber != null) c,
        ]);
      case ResolveStatus.notFound:
        _prompt(CallPromptKind.notFound);
    }
  }

  void _prompt(
    CallPromptKind kind, [
    List<ContactCandidate> candidates = const [],
  ]) {
    state = state.copyWith(
      callPrompt: CallPrompt(kind, candidates: candidates),
    );
  }

  /// "Yes" button (the voice "ha" ends up here too).
  Future<void> confirmCall() async {
    final prompt = state.callPrompt;
    if (prompt?.kind != CallPromptKind.confirm) {
      return;
    }
    await _stopAnswerListening();
    await _dial(prompt!.first!);
  }

  /// Stops the yes/no listening early (a button was pressed instead of speaking).
  Future<void> _stopAnswerListening() async {
    if (!_answering || state.phase != AssistantPhase.listening) {
      return;
    }
    _answering = false;
    await _audioSub?.cancel();
    _audioSub = null;
    await _audio.stop();
    await _recognizer.finish();
    state = state.copyWith(phase: AssistantPhase.ready);
  }

  /// The user picked one of several contacts.
  Future<void> chooseCandidate(ContactCandidate candidate) => _dial(candidate);

  Future<void> dismissCall() async {
    await _stopAnswerListening();
    state = state.copyWith(clearCallPrompt: true);
  }

  Future<void> _dial(ContactCandidate candidate) async {
    final number = candidate.contact.phoneNumber;
    if (number == null) {
      _prompt(CallPromptKind.noNumber, [candidate]);
      return;
    }
    var phone = await _permissions.status(AppPermission.phone);
    if (phone != PermissionState.granted) {
      phone = await _permissions.request(AppPermission.phone);
    }
    if (phone != PermissionState.granted) {
      _prompt(CallPromptKind.needsPhone, [candidate]);
      return;
    }
    final ok = await ref.read(dialerProvider).call(number);
    _prompt(ok ? CallPromptKind.dialed : CallPromptKind.failed, [candidate]);
  }
}
