import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:asr/asr.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nlu/nlu.dart'
    show ContactCandidate, ContactResolver, IntentType, ResolveStatus, WakeWord;

import '../../core/audio_source.dart';
import '../../core/energy_gate.dart';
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

  /// The user cancelled (tapped outside the card): drop whatever was heard.
  bool _cancelled = false;

  final StreamController<double> _levels = StreamController<double>.broadcast();

  /// Microphone loudness 0..1 while a command is being heard (drives animations).
  Stream<double> get levels => _levels.stream;

  void _emitLevel(Float32List chunk) {
    if (!_levels.hasListener || chunk.isEmpty) {
      return;
    }
    var sum = 0.0;
    for (final v in chunk) {
      sum += v * v;
    }
    final rms = math.sqrt(sum / chunk.length);
    // Speech sits around 0.02-0.2: bend the curve so quiet talk still moves the animation.
    _levels.add(math.pow((rms * 6).clamp(0.0, 1.0), 0.6).toDouble());
  }

  void _onAudio(Float32List chunk) {
    _emitLevel(chunk);
    _recognizer.pushAudio(chunk);
    if (state.phase != AssistantPhase.listening) {
      return;
    }
    // A second of quiet after speech ends the command, without waiting for the engine's own
    // end-of-turn decision (which can take longer) or a tap on the button.
    final out = _endGate.process(chunk);
    final autoStop =
        _wakeMode ||
        _answering ||
        (ref.read(settingsProvider).value?.autoStopOnEndOfTurn ?? true);
    if (out.closed && autoStop && state.transcript.isNotEmpty) {
      unawaited(_end());
    }
  }

  // ---- wake-word mode: the recognizer runs on the open microphone and the text is
  // checked for "Hey <name>". A session is restarted on every pause (or every
  // [_wakeSessionLimit]) so memory and CPU stay flat.
  static const _wakeSessionLimit = Duration(seconds: 15);
  static const _wakeCommandWait = Duration(seconds: 7);
  bool _wakeMode = false;
  bool _wakeHit = false;
  bool _restarting = false;
  WakeWord? _wake;
  String? _wakeName;
  String _wakeLanguage = 'uz-Cyrl';
  final Stopwatch _wakeSession = Stopwatch();
  final EnergyGate _gate = EnergyGate();

  /// Ends the command after this much silence once something was said ("say it, pause, done").
  static const _endSilence = Duration(seconds: 1);
  final EnergyGate _endGate = EnergyGate(hangover: _endSilence);
  Timer? _commandTimer;

  SpeechRecognizer get _recognizer => ref.read(recognizerProvider);
  AudioSource get _audio => ref.read(audioSourceProvider);
  PermissionsGateway get _permissions => ref.read(permissionsProvider);

  @override
  AssistantState build() {
    ref.listen(settingsProvider, (_, _) => unawaited(syncWake()));
    ref.onDispose(() {
      _commandTimer?.cancel();
      unawaited(_levels.close());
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
      await syncWake();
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
      case AssistantPhase.armed:
        // A tap beats waiting for the wake word.
        await _stopWake();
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
      _endGate.reset();
      _answering = answering;
      state = state.copyWith(
        phase: AssistantPhase.listening,
        permission: permission,
        clearResult: !answering,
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
      _audioSub = audio.listen(_onAudio, onError: _onError);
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
    if (_wakeMode && !_wakeHit) {
      _onWakeResult(r);
      return;
    }
    // After a wake word the command is whatever follows it.
    // (A session restarted after the phrase has no prefix: then the whole text is the command.)
    final text = _wakeMode
        ? (_wake?.match(r.text)?.remainder ?? r.text)
        : r.text;
    state = state.copyWith(
      transcript: text,
      intent: ref.read(intentParserProvider).parse(text),
    );
    final autoStop =
        _wakeMode ||
        (ref.read(settingsProvider).value?.autoStopOnEndOfTurn ?? true);
    if (_wakeMode && text.isNotEmpty) {
      _commandTimer?.cancel();
    }
    // "Hey Jimi ... (pause) ... akamga qo'ng'iroq qil": do not end on a pause before the command.
    final waitingForCommand = _wakeMode && text.isEmpty;
    // In wake mode the final result at the end of a session also ends the command.
    final ended = r.endOfTurn || (_wakeMode && r.isFinal);
    if (ended &&
        autoStop &&
        !waitingForCommand &&
        state.phase == AssistantPhase.listening) {
      unawaited(_end());
    }
  }

  // ---- wake word -------------------------------------------------------

  /// Starts or stops the quiet wake-word listening to match the settings.
  /// Called after loading, after settings change and after every command.
  Future<void> syncWake() async {
    final settings = ref.read(settingsProvider).value;
    final want =
        settings != null &&
        settings.backgroundEnabled &&
        settings.wakeEnabled &&
        await _permissions.status(AppPermission.microphone) ==
            PermissionState.granted;
    if (!want) {
      if (_wakeMode && !_wakeHit) {
        await _stopWake();
      }
      return;
    }
    if (_wakeMode && !_wakeHit && _wakeName != settings.wakeName) {
      await _stopWake(); // the name changed: listen for the new one
    }
    if (!_wakeMode && state.phase == AssistantPhase.ready) {
      await _beginWake(settings.wakeName, settings.asrLanguage);
    }
  }

  Future<void> _beginWake(String name, String language) async {
    try {
      _wake = WakeWord(name);
      _wakeName = name;
      _wakeLanguage = language;
      final audio = await _audio.start();
      _wakeMode = true;
      _wakeHit = false;
      _ending = false;
      state = state.copyWith(phase: AssistantPhase.armed, clearError: true);
      _gate.reset();
      _bindWakeSession();
      _audioSub = audio.listen(_onWakeAudio, onError: _onError);
    } on Object catch (e) {
      _wakeMode = false;
      state = state.copyWith(phase: AssistantPhase.ready, error: e.toString());
    }
  }

  /// While waiting for the wake word the recognizer only hears audio that sounds like speech.
  void _onWakeAudio(Float32List chunk) {
    if (!_wakeMode || _wakeHit || _restarting) {
      if (_wakeHit) {
        _onAudio(chunk);
      }
      return;
    }
    final out = _gate.process(chunk);
    out.forward.forEach(_recognizer.pushAudio);
    if (kDebugMode && (out.forward.isNotEmpty && !_gate.isOpen || out.closed)) {
      debugPrint('YWAKE gate closed (utterance ended)');
    }
    if (out.closed) {
      // The utterance is over and held no wake word: start over with a clean session.
      unawaited(_restartWakeSession());
    }
  }

  void _bindWakeSession() {
    final results = _recognizer.start(language: _wakeLanguage);
    _wakeSession
      ..reset()
      ..start();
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
  }

  void _onWakeResult(AsrResult r) {
    if (kDebugMode) {
      debugPrint(
        'YWAKE heard "${r.text}" eou=${r.endOfTurn} final=${r.isFinal} '
        'match=${_wake?.match(r.text) != null}',
      );
    }
    if (_wake?.match(r.text) != null) {
      _wakeHit = true;
      _endGate
        ..reset()
        ..open(); // the phrase was just spoken: count the silence from now
      _wakeSession.stop();
      state = state.copyWith(
        phase: AssistantPhase.listening,
        clearResult: true,
        clearError: true,
        clearCallPrompt: true,
      );
      // Said only "Hey Jimi" and fell silent: do not wait forever for the command.
      _commandTimer = Timer(_wakeCommandWait, () {
        if (state.phase == AssistantPhase.listening) {
          unawaited(_end());
        }
      });
      _onResult(r);
      return;
    }
    if (r.endOfTurn || _wakeSession.elapsed > _wakeSessionLimit) {
      unawaited(_restartWakeSession());
    }
  }

  /// New recognizer session on the same open microphone.
  Future<void> _restartWakeSession() async {
    if (_restarting || !_wakeMode || _wakeHit) {
      return;
    }
    _restarting = true;
    try {
      // finish() flushes the last words: they may be the wake phrase itself.
      final done = _resultsDone;
      await _recognizer.finish();
      await done?.future.timeout(const Duration(seconds: 1), onTimeout: () {});
      await _resultsSub?.cancel();
      _resultsSub = null;
      if (_wakeMode) {
        _bindWakeSession();
      }
    } finally {
      _restarting = false;
    }
  }

  Future<void> _stopWake() async {
    if (!_wakeMode) {
      return;
    }
    _wakeMode = false;
    _wakeHit = false;
    _commandTimer?.cancel();
    await _resultsSub?.cancel();
    _resultsSub = null;
    await _audioSub?.cancel();
    _audioSub = null;
    await _audio.stop();
    await _recognizer.finish();
    if (state.phase == AssistantPhase.armed) {
      state = state.copyWith(phase: AssistantPhase.ready);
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
    _commandTimer?.cancel();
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
    _wakeMode = false;
    _wakeHit = false;
    if (_cancelled) {
      _cancelled = false;
      _answering = false;
      state = state.copyWith(clearResult: true, clearCallPrompt: true);
    } else {
      await _afterCommand();
    }
    await syncWake();
  }

  /// Stops the current command without acting on it and goes back to waiting for the wake word.
  /// Used when the user taps the card or anywhere outside it.
  Future<void> cancelCommand() async {
    switch (state.phase) {
      case AssistantPhase.listening:
        _cancelled = true;
        await _end();
      case AssistantPhase.processing:
        _cancelled = true; // the running _end() picks this up
      case AssistantPhase.ready || AssistantPhase.armed:
        // A result or question is on the card: just close it.
        _answering = false;
        state = state.copyWith(clearResult: true, clearCallPrompt: true);
        await syncWake();
      case AssistantPhase.loadingModel || AssistantPhase.modelError:
        break;
    }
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
    await syncWake();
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
  Future<void> chooseCandidate(ContactCandidate candidate) async {
    await _dial(candidate);
    await syncWake();
  }

  Future<void> dismissCall() async {
    await _stopAnswerListening();
    state = state.copyWith(clearCallPrompt: true);
    await syncWake();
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
