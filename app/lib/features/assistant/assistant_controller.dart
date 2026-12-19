import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:asr/asr.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nlu/nlu.dart'
    show
        AppResolver,
        City,
        Contact,
        MatchSource,
        Prayer,
        cityById,
        nearestCity,
        hhmm,
        uzNumber,
        nextAlarm,
        ContactCandidate,
        ContactResolver,
        Intent,
        fold,
        normalize,
        SystemTarget,
        IntentType,
        ResolveStatus,
        WakeWord,
        dateSpoken,
        dateText,
        timeSpokenNice,
        timeTextNice,
        extractMessageBody;

import '../../core/app_launcher.dart' show webSearchUri;
import '../../core/audio_source.dart';
import '../../core/desktop/desktop_audio.dart' show chimePcm;
import '../../core/energy_gate.dart';
import '../../core/permissions.dart';

import 'package:flutter/widgets.dart' show Locale;
import 'package:voice/voice.dart';

import '../../core/providers.dart';
import '../info/info_answers.dart';
import '../../l10n/app_localizations.dart';
import '../../core/system_controls.dart';
import '../settings/settings_controller.dart';
import 'assistant_state.dart';
import 'intent_labels.dart' show callPromptText, displayText;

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

  /// What was heard while [_answering]; empty when the user said nothing.
  String _answerText = '';

  /// The open question belongs to the SMS flow (a picked contact gets a message, not a call).
  bool _smsFlow = false;
  ContactCandidate? _smsContact;
  String? _smsBody;
  bool _viaTelegram = false;

  /// The microphone is ignored while the assistant talks (it would hear itself).
  bool _muted = false;
  Timer? _greetTimer;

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
    _lastAudio = _now();
    if (_muted) {
      return; // our own voice is playing
    }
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
    final heard = _answering ? _answerText : state.transcript;
    // Also end when the text has not changed for a second: in a noisy place the loudness never
    // drops below the gate, but the recognizer simply stops producing new words.
    final textStill =
        heard.isNotEmpty && _textStill.elapsed >= _endSilence + _stillMargin;
    if ((out.closed || textStill) && autoStop && heard.isNotEmpty) {
      unawaited(_end());
    }
  }

  // ---- watchdog ------------------------------------------------------------
  // The assistant must never go deaf. The foreground service calls [checkHealth] every few
  // seconds; anything stuck (no audio arriving, a command that never ends, waiting for
  // the wake word without listening) is put right here.
  DateTime _lastAudio = DateTime.fromMillisecondsSinceEpoch(0);

  /// Last chunk with any sound in it. A real microphone is never exactly 0; all-zero audio means
  /// Android silenced us (another app took the microphone, or the system cut us off).
  DateTime _lastSound = DateTime.fromMillisecondsSinceEpoch(0);
  static const _silencedMax = Duration(seconds: 6);

  void _noteSound(Float32List chunk) {
    for (final v in chunk) {
      if (v != 0) {
        _lastSound = _now();
        return;
      }
    }
  }

  DateTime? _listenStarted;
  DateTime? _notArmedSince;
  bool _healing = false;
  static const _audioStall = Duration(seconds: 4);
  static const _listenMax = Duration(seconds: 25);
  static const _listenSilentMax = Duration(seconds: 10);
  static const _notArmedMax = Duration(seconds: 8);

  DateTime _now() => ref.read(clockProvider)();

  static void _log(String m) => debugPrint('YWAKE $m');

  Future<void> checkHealth() async {
    if (_healing) {
      return;
    }
    _healing = true;
    try {
      await _checkHealth();
    } on Object catch (e) {
      _log('watchdog error: $e');
    } finally {
      _healing = false;
    }
  }

  Future<void> _checkHealth() async {
    final s = ref.read(settingsProvider).value;
    if (s == null || !s.backgroundEnabled || !s.wakeEnabled) {
      return;
    }
    final now = _now();
    switch (state.phase) {
      case AssistantPhase.armed:
        _notArmedSince = null;
        if (now.difference(_lastAudio) > _audioStall) {
          // The microphone stopped delivering (taken away by another app or the system).
          _log('microphone silent while armed: restarting it');
          await _stopWake();
          await syncWake();
        } else if (now.difference(_lastSound) > _silencedMax) {
          // Audio arrives but it is digital silence: Android silenced our recording.
          if (await ref.read(backgroundBridgeProvider).otherAppRecording()) {
            return; // a call or a voice message has the microphone: never fight it
          }
          _log('microphone silenced with nobody else recording: restarting it');
          await _stopWake();
          await syncWake();
        }
      case AssistantPhase.listening:
        _notArmedSince = null;
        final started = _listenStarted ?? now;
        final heard = _answering ? _answerText : state.transcript;
        if (now.difference(started) > _listenMax ||
            (heard.isEmpty && now.difference(started) > _listenSilentMax) ||
            now.difference(_lastAudio) > _audioStall) {
          _log('command stuck in listening: ending it');
          await _end();
        }
      case AssistantPhase.ready:
        if (_beginning || _ending) {
          _notArmedSince = null;
          return;
        }
        final since = _notArmedSince ??= now;
        if (now.difference(since) > _notArmedMax) {
          _log('not listening for the wake word: re-arming');
          _notArmedSince = null;
          _speaking = null;
          if (_wakeMode) {
            _wakeHit = false;
            await _stopWake(); // release the old microphone session first
          }
          await syncWake();
        }
      case AssistantPhase.processing:
        final since = _notArmedSince ??= now;
        if (now.difference(since) > const Duration(seconds: 30)) {
          _log('stuck processing: back to ready');
          _notArmedSince = null;
          _ending = false;
          state = state.copyWith(phase: AssistantPhase.ready);
        }
      case AssistantPhase.loadingModel || AssistantPhase.modelError:
        break;
    }
  }

  // ---- wake-word mode: the recognizer runs on the open microphone and the text is
  // checked for "Hey <name>". A session is restarted on every pause (or every
  // [_wakeSessionLimit]) so memory and CPU stay flat.
  static const _wakeSessionLimit = Duration(seconds: 15);
  static const _wakeCommandWait = Duration(seconds: 12);
  static const _answerWait = Duration(seconds: 8);
  static const _greetAfter = Duration(milliseconds: 4500);
  bool _wakeMode = false;
  bool _wakeHit = false;
  bool _restarting = false;

  /// Audio heard while the wake session restarts: given to the new session, so a
  /// "Hey Jimi" said right after other speech is not lost.
  final List<Float32List> _heldWhileRestarting = [];
  WakeWord? _wake;
  String? _wakeName;
  String _wakeLanguage = 'uz-Cyrl';
  final Stopwatch _wakeSession = Stopwatch();
  final EnergyGate _gate = EnergyGate();

  /// Ends the command after this much silence once something was said ("say it, pause, done").
  static const _endSilence = Duration(seconds: 1);
  final EnergyGate _endGate = EnergyGate(hangover: _endSilence);
  Timer? _commandTimer;
  static const _stillMargin = Duration(milliseconds: 150);
  final Stopwatch _textStill = Stopwatch();
  String _lastHeard = '';

  // ---- spoken answers ----------------------------------------------------
  Future<void>? _speaking;

  VoiceResponder get _voice {
    final v = ref.read(voiceProvider);
    v.speed = ref.read(settingsProvider).value?.voiceSpeed ?? 1.0;
    return v;
  }

  Uint8List? _chimeData;

  /// A soft two-note "ting": "I heard you, speak now". Not loud, not shrill.
  Future<void> _chime() async {
    final player = ref.read(chimeProvider);
    if (player == null || !_voiceOn) {
      return;
    }
    _chimeData ??= chimePcm(gain: 0.85);
    try {
      await player.play(_chimeData!, 22050);
    } on Object {
      // A missing sound is not worth a failure.
    }
  }

  bool get _voiceOn => ref.read(settingsProvider).value?.voiceEnabled ?? true;

  /// Speaks [text]; the microphone stays closed until it is over (it would hear the voice).
  Future<void> _say(String text) {
    if (!_voiceOn || text.trim().isEmpty) {
      return Future.value();
    }
    final f = _voice.speak(text).catchError((Object _) {});
    _speaking = f;
    return f;
  }

  /// What is read aloud for a prompt: the question, plus the numbered names of a list.
  String _spoken(CallPrompt p) {
    final l10n = lookupAppLocalizations(const Locale('uz'));
    final base = p.spoken ?? callPromptText(l10n, p);
    if (p.kind == CallPromptKind.choose || p.kind == CallPromptKind.smsChoose) {
      return '$base ${[for (final (i, c) in p.candidates.indexed) '${i + 1}. ${c.contact.displayName}'].join('. ')}';
    }
    return base;
  }

  /// Stops talking (a new command, or the card was dismissed).
  void _hush() {
    unawaited(_voice.stop());
  }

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
      if (_voiceOn) {
        unawaited(
          _voice.warmUp([
            lookupAppLocalizations(const Locale('uz')).wakeGreeting,
          ]),
        );
      }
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
    _beginning = true;
    try {
      await _beginInner(answering: answering);
    } finally {
      _beginning = false;
    }
  }

  /// A command is being started (its question may still be spoken): the watchdog waits.
  bool _beginning = false;

  Future<void> _beginInner({required bool answering}) async {
    if (answering) {
      final prompt = state.callPrompt;
      if (prompt != null) {
        await _say(_spoken(prompt)); // ask first, listen afterwards
      }
    } else {
      _hush();
    }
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
      _answerText = '';
      _lastHeard = '';
      _textStill
        ..reset()
        ..stop();
      _commandTimer?.cancel();
      if (answering) {
        // Nobody answered: stop listening, the question and its buttons stay.
        _commandTimer = Timer(_answerWait, () {
          if (state.phase == AssistantPhase.listening) {
            unawaited(_end());
          }
        });
      }
      _listenStarted = _now();
      _lastAudio = _now();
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
    final text = _wakeMode ? _afterWake(r.text) : r.text;
    if (kDebugMode && _wakeMode) {
      debugPrint('YWAKE command text "$text" (from "${r.text}")');
    }
    if (text != _lastHeard) {
      _lastHeard = text;
      _textStill
        ..reset()
        ..start();
    }
    if (_answering) {
      _answerText = text;
      if (text.isNotEmpty) {
        _commandTimer?.cancel();
      }
    }
    state = state.copyWith(
      transcript: text,
      intent: ref.read(intentParserProvider).parse(text),
    );
    final autoStop =
        _wakeMode ||
        (ref.read(settingsProvider).value?.autoStopOnEndOfTurn ?? true);
    if (_wakeMode && text.isNotEmpty) {
      _commandTimer?.cancel();
      _greetTimer?.cancel(); // the command is already coming: no greeting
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

  /// Words of the wake phrase at the start of the session that heard it ("Ҳей жима" = 2).
  /// Later results of that session may spell the name differently ("Ҳей жимаю...") and no
  /// longer match: the phrase must still not count as the command.
  int _wakeWords = 0;

  static List<String> _words(String text) =>
      normalize(text).split(' ').where((w) => w.isNotEmpty).toList();

  String _afterWake(String text) {
    final m = _wake?.match(text);
    if (m != null) {
      return m.remainder;
    }
    final words = _words(text);
    return words.length <= _wakeWords
        ? ''
        : words.sublist(_wakeWords).join(' ');
  }

  /// Starts or stops the quiet wake-word listening to match the settings.
  /// Called after loading, after settings change and after every command.
  Future<void> syncWake() {
    // One at a time: a settings change (a new wake name) and the watchdog may both call this;
    // run side by side they would open the microphone or the recognizer twice.
    final next = _syncing.then((_) => _syncWake());
    _syncing = next.catchError((Object _) {});
    return next;
  }

  Future<void> _syncing = Future.value();

  Future<void> _syncWake() async {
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
    if (_speaking != null) {
      // Do not listen to our own voice; but never wait forever for it.
      await _speaking!.timeout(const Duration(seconds: 20), onTimeout: () {});
      _speaking = null;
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
      _lastAudio = _now();
      _lastSound = _now();
      _log('armed ("Hey $name")');
      state = state.copyWith(phase: AssistantPhase.armed, clearError: true);
      _gate.reset();
      _bindWakeSession();
      _audioSub = audio.listen(_onWakeAudio, onError: _onError);
    } on Object catch (e) {
      _wakeMode = false;
      _log(
        'wake start failed: $e',
      ); // e.g. a call holds the microphone; the watchdog retries
      try {
        await _audio.stop();
      } on Object {
        // nothing was started
      }
      state = state.copyWith(phase: AssistantPhase.ready, error: e.toString());
    }
  }

  /// While waiting for the wake word the recognizer only hears audio that sounds like speech.
  void _onWakeAudio(Float32List chunk) {
    _lastAudio = _now();
    _noteSound(chunk);
    if (!_wakeMode || _wakeHit) {
      if (_wakeHit) {
        _onAudio(chunk);
      }
      return;
    }
    if (_restarting) {
      if (_heldWhileRestarting.length < 200) {
        _heldWhileRestarting.add(chunk);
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
    if (_wakeHit) {
      _wakeWords =
          0; // a session started after the phrase holds only the command
    }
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
      _log('wake word: "${r.text}"');
      final m = _wake!.match(r.text)!;
      _wakeWords = _words(r.text).length - _words(m.remainder).length;
      _listenStarted = _now();
      _wakeHit = true;
      unawaited(_chime());
      _lastHeard = '';
      _textStill
        ..reset()
        ..stop();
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
      // Said only "Hey Jimi" and then nothing for a few seconds: say that we are listening.
      // (Never right away: the user is usually already talking, and our voice would cut in.)
      if (state.transcript.isEmpty) {
        _greetTimer?.cancel();
        _greetTimer = Timer(_greetAfter, _greet);
      }
      return;
    }
    if (r.text.trim().isNotEmpty && (r.isFinal || r.endOfTurn)) {
      _log('heard (no wake word): "${r.text}"');
    }
    if (r.endOfTurn || _wakeSession.elapsed > _wakeSessionLimit) {
      unawaited(_restartWakeSession());
    }
  }

  Future<void> _greet() async {
    if (state.phase != AssistantPhase.listening ||
        state.transcript.isNotEmpty ||
        !_voiceOn) {
      return;
    }
    _commandTimer?.cancel();
    _muted = true;
    try {
      await _say(lookupAppLocalizations(const Locale('uz')).wakeGreeting);
      await Future<void>.delayed(const Duration(milliseconds: 250));
    } finally {
      _muted = false;
    }
    if (state.phase != AssistantPhase.listening) {
      return;
    }
    _endGate
      ..reset()
      ..open();
    _commandTimer = Timer(_wakeCommandWait, () {
      if (state.phase == AssistantPhase.listening) {
        unawaited(_end());
      }
    });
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
    final held = List<Float32List>.of(_heldWhileRestarting);
    _heldWhileRestarting.clear();
    held.forEach(_onWakeAudio);
  }

  Future<void> _stopWake() async {
    if (!_wakeMode) {
      return;
    }
    _wakeMode = false;
    _wakeHit = false;
    _commandTimer?.cancel();
    // A session restart in progress would bind a new recognizer session after this stop.
    for (var i = 0; _restarting && i < 30; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    _heldWhileRestarting.clear();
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
    try {
      await _endInner();
    } finally {
      // Must not stay set: the watchdog waits while it is, and would never re-arm.
      _ending = false;
    }
  }

  Future<void> _endInner() async {
    _commandTimer?.cancel();
    _greetTimer?.cancel();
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
    _hush();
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
    if (_answering) {
      _answering = false;
      await _handleAnswer(_answerText);
      return;
    }
    final intent = state.intent;
    _log('command "${state.transcript}" -> ${intent?.type.name}');
    if (intent != null &&
        _needsPhone(intent) &&
        !(await ref.read(featuresProvider.future)).phone) {
      _prompt(CallPromptKind.phoneOnly);
      return;
    }
    await _dispatch(intent);
  }

  int _misses = 0;

  /// Runs one understood command (also used when the user repeats after "tushunmadim").
  Future<void> _dispatch(Intent? intent) async {
    if (intent != null && intent.type != IntentType.unknown) {
      _misses = 0;
    }
    switch (intent?.type) {
      case IntentType.call when intent!.phoneNumber != null:
        await _dialDictated(intent.phoneNumber!);
      case IntentType.call:
        await _findContact(intent!.contactQuery, sms: false);
      case IntentType.silentMode:
        await _silentMode(intent!.turnOn ?? true);
      case IntentType.setReminder:
        await _setReminder(intent!);
      case IntentType.screenshot:
        await _screenshot();
      case IntentType.sendMessage:
        _smsContact = null;
        _viaTelegram = intent!.messageApp == 'telegram';
        final body = intent.messageText;
        _smsBody = body == null || body.trim().isEmpty
            ? null
            : displayText(body);
        await _findContact(intent.contactQuery, sms: true);
      case IntentType.openApp:
        await _openApp(intent!.appQuery);
      case IntentType.tellTime:
        final now = ref.read(clockProvider)();
        _prompt(
          CallPromptKind.timeIs,
          const [],
          timeTextNice(now),
          timeSpokenNice(now),
        );
      case IntentType.tellDate:
        final now = ref.read(clockProvider)();
        _prompt(
          CallPromptKind.dateIs,
          const [],
          dateText(now),
          dateSpoken(now),
        );
      case IntentType.systemToggle:
        await _systemToggle(intent!.systemTarget!, intent.turnOn ?? true);
      case IntentType.readMessages:
        await _readMessages(intent!.appQuery, intent.count ?? 1);
      case IntentType.lockScreen:
        await _lockScreen();
      case IntentType.takePhoto:
        await _openCamera(video: false);
      case IntentType.recordVideo:
        await _openCamera(video: true);
      case IntentType.setAlarm:
        await _setAlarm(intent!);
      case IntentType.closeApps:
        final n = await ref.read(appLauncherProvider).closeAllApps();
        _prompt(CallPromptKind.appsClosed, const [], '$n');
      case IntentType.closeApp:
        await _closeApp(intent!.appQuery);
      case IntentType.playVideo:
        await _playVideo(intent!.searchQuery);
      case IntentType.openFolder:
        await _openFolder(intent!.searchQuery);
      case IntentType.openWebsite || IntentType.webSearch:
        await _openWeb(intent!);
      case IntentType.tellWeather:
        await _tellWeather(intent!.dayOffset ?? 0);
      case IntentType.tellPrayer:
        await _tellPrayer(intent!.prayer);
      case IntentType.convertCurrency:
        await _convertCurrency(intent!);
      case IntentType.cancel:
        // "Hayr": the card goes away and the assistant waits for the wake word again.
        _answering = false;
        _hush();
        state = state.copyWith(clearResult: true, clearCallPrompt: true);
      case IntentType.unknown:
        await _notUnderstood();
      default:
        break;
    }
  }

  /// Commands a laptop cannot do: calls, SMS and Telegram chats (no phone book), reading
  /// notifications, the alarm clock, closing apps, the flashlight and mobile data.
  static bool _needsPhone(Intent intent) => switch (intent.type) {
    IntentType.call ||
    IntentType.sendMessage ||
    IntentType.readMessages ||
    IntentType.setAlarm ||
    IntentType.closeApps => true,
    IntentType.systemToggle =>
      intent.systemTarget == SystemTarget.flashlight ||
          intent.systemTarget == SystemTarget.mobileData,
    _ => false,
  };

  /// The user answered the open question by voice.
  Future<void> _handleAnswer(String answerText) async {
    final prompt = state.callPrompt;
    if (prompt == null || answerText.trim().isEmpty) {
      return; // silence: the question and its buttons stay on the screen
    }
    final Intent answer = ref.read(intentParserProvider).parse(answerText);
    if (answer.type == IntentType.cancel) {
      await dismissCall();
      return;
    }
    final no = answer.type == IntentType.confirmNo;
    switch (prompt.kind) {
      case CallPromptKind.confirm:
        if (answer.type == IntentType.confirmYes) {
          await _dial(prompt.first!);
        } else if (no) {
          await dismissCall();
        }
      case CallPromptKind.smsConfirm:
        if (answer.type == IntentType.confirmYes) {
          await _sendSms(prompt);
        } else if (no) {
          await dismissCall();
        }
      case CallPromptKind.choose || CallPromptKind.smsChoose:
        if (no) {
          await dismissCall();
          return;
        }
        if (answer.type == IntentType.choose) {
          final list = prompt.candidates;
          var index = answer.choiceIndex ?? 0;
          if (index < 0) {
            index = list.length - 1;
          }
          if (index < list.length) {
            await chooseCandidate(list[index]);
            return;
          }
        }
        await _begin(answering: true); // not a valid pick: ask again
      case CallPromptKind.noQuery:
        await _findContact(answerText, sms: false);
      case CallPromptKind.notUnderstood:
        if (no) {
          await dismissCall();
          return;
        }
        // The user simply said it again: it is a new command.
        state = state.copyWith(
          transcript: displayText(answerText),
          intent: answer,
        );
        await _dispatch(answer);
      case CallPromptKind.appAsk:
        await _openApp(answerText);
      case CallPromptKind.alarmAsk:
        // "6 ga", "yetti yarim": the same sentence parser, with the missing word added.
        final again = ref
            .read(intentParserProvider)
            .parse("budilnik $answerText");
        if (again.hour == null && again.afterMinutes == null) {
          await _begin(answering: true);
        } else {
          await _setAlarm(again);
        }
      case CallPromptKind.videoAsk:
        await _playVideo(displayText(answerText));
      case CallPromptKind.smsAskContact:
        if (no) {
          await dismissCall();
        } else {
          await _findContact(answerText, sms: true);
        }
      case CallPromptKind.smsAskBody:
        _smsBody = displayText(extractMessageBody(answerText));
        await _continueSms();
      default:
        break;
    }
  }

  /// Resolves who the user means; asks when nobody was named or several fit.
  Future<void> _findContact(String? query, {required bool sms}) async {
    _smsFlow = sms;
    if (query == null || query.trim().isEmpty) {
      _prompt(sms ? CallPromptKind.smsAskContact : CallPromptKind.noQuery);
      await _begin(answering: true);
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
        if (sms) {
          _smsContact = best;
          await _continueSms();
        } else {
          _prompt(CallPromptKind.confirm, [best]);
          // Listen for "ha" / "yo'q" without another tap; the buttons stay as a fallback.
          await _begin(answering: true);
        }
      case ResolveStatus.ambiguous:
        final list = [
          for (final c in result.candidates)
            if (c.contact.phoneNumber != null) c,
        ];
        if (list.isEmpty) {
          _prompt(CallPromptKind.notFound);
          return;
        }
        _prompt(sms ? CallPromptKind.smsChoose : CallPromptKind.choose, list);
        await _begin(answering: true); // "birinchisi", "2"...
      case ResolveStatus.notFound:
        _prompt(CallPromptKind.notFound);
    }
  }

  /// "6 ga budilnik qo'y": the next 6:00 / 18:00 after now (see nextAlarm).
  Future<void> _setAlarm(Intent intent) async {
    final now = ref.read(clockProvider)();
    DateTime when;
    if (intent.afterMinutes != null) {
      when = now.add(Duration(minutes: intent.afterMinutes!));
    } else if (intent.hour != null) {
      // "Ertaga 7 ga": counted from the start of tomorrow, not from now.
      final from = intent.dayOffset == 1
          ? DateTime(
              now.year,
              now.month,
              now.day + 1,
            ).subtract(const Duration(seconds: 1))
          : now;
      when = nextAlarm(
        from,
        intent.hour!,
        intent.minute ?? 0,
        period: intent.dayPeriod,
      );
    } else {
      _prompt(CallPromptKind.alarmAsk);
      await _begin(answering: true);
      return;
    }
    final ok = await ref
        .read(appLauncherProvider)
        .setAlarm(when.hour, when.minute);
    final hh = when.hour.toString().padLeft(2, '0');
    final mm = when.minute.toString().padLeft(2, '0');
    final sameDay = when.day == now.day;
    _prompt(
      ok ? CallPromptKind.alarmSet : CallPromptKind.alarmFailed,
      const [],
      sameDay ? '$hh:$mm' : '$hh:$mm (ertaga)',
      ok
          ? _l10n.alarmSetSpoken(sameDay ? '' : 'ertaga ', _clockWords(when))
          : null,
    );
  }

  Future<void> _playVideo(String? query) async {
    if (query == null || query.trim().isEmpty) {
      _prompt(CallPromptKind.videoAsk);
      await _begin(answering: true);
      return;
    }
    final text = displayText(query);
    // The phone's helper taps the first video; a laptop's browser just shows the results.
    final auto =
        !ref.read(hostPlatformProvider).isDesktop &&
        await ref.read(systemControlsProvider).canAutomate();
    final ok = await ref.read(appLauncherProvider).searchVideo(text);
    _prompt(
      ok
          ? (auto ? CallPromptKind.videoPlaying : CallPromptKind.videoOpened)
          : CallPromptKind.appFailed,
      const [],
      text,
    );
  }

  /// "Desktop papkasini och": the file manager opens the folder named.
  Future<void> _openFolder(String? query) async {
    final said = displayText(query ?? '');
    final opened = said.isEmpty
        ? null
        : await ref.read(appLauncherProvider).openFolder(query!);
    _prompt(
      opened == null
          ? CallPromptKind.folderNotFound
          : CallPromptKind.folderOpened,
      const [],
      opened ?? said,
    );
  }

  /// "kun.uz ni och", "Google'da ob havo qidir": the browser does the rest.
  Future<void> _openWeb(Intent intent) async {
    final words = intent.searchQuery?.trim() ?? '';
    if (words.isEmpty) {
      _prompt(CallPromptKind.appFailed);
      return;
    }
    final site = intent.type == IntentType.openWebsite;
    final ok = await ref
        .read(appLauncherProvider)
        .openUrl(site ? Uri.parse('https://$words') : webSearchUri(words));
    _prompt(
      ok
          ? (site
                ? CallPromptKind.websiteOpened
                : CallPromptKind.webSearchOpened)
          : CallPromptKind.appFailed,
      const [],
      site ? words : displayText(words),
    );
  }

  /// "88 957 66 71 ga telefon qil": the dictated number is shown and confirmed like a contact.
  Future<void> _dialDictated(String digits) async {
    // 9 digits: a local number (+998); 12 with 998: as is; anything else ("0611", "103") is dialled as said.
    final full = digits.length == 9 ? '998$digits' : digits;
    final international = full.length == 12 && full.startsWith('998');
    final nice = international
        ? '+${full.substring(0, 3)} ${full.substring(3, 5)} ${full.substring(5, 8)} '
              '${full.substring(8, 10)} ${full.substring(10)}'
        : digits;
    final candidate = ContactCandidate(
      contact: Contact(
        id: 'dictated',
        displayName: nice,
        phoneNumber: international ? '+$full' : digits,
      ),
      score: 1,
      source: MatchSource.alias,
      exactName: true,
    );
    _prompt(CallPromptKind.confirm, [candidate]);
    await _begin(answering: true);
  }

  bool _askedPolicy = false;

  /// "Telefonni bezzvuk qil" / "bezzvukdan chiqar".
  Future<void> _silentMode(bool on) async {
    final launcher = ref.read(appLauncherProvider);
    final r = await launcher.setSilentMode(on: on);
    switch (r) {
      case 'silent':
        _prompt(CallPromptKind.silentOn);
      case 'normal':
        _prompt(CallPromptKind.silentOff);
      case 'vibrate':
        // Full silence needs "Do Not Disturb access": asked once, vibration until it is given.
        _prompt(CallPromptKind.silentVibrate);
        if (!_askedPolicy) {
          _askedPolicy = true;
          await launcher.openPolicyAccess();
        }
      default:
        _prompt(CallPromptKind.silentFailed);
        if (!_askedPolicy) {
          _askedPolicy = true;
          await launcher.openPolicyAccess();
        }
    }
  }

  /// "Soat 8 da dars qilishim kerak": a notification at that time.
  Future<void> _setReminder(Intent intent) async {
    final now = ref.read(clockProvider)();
    final from = intent.dayOffset == 1
        ? DateTime(
            now.year,
            now.month,
            now.day + 1,
          ).subtract(const Duration(seconds: 1))
        : now;
    final when = nextAlarm(
      from,
      intent.hour ?? 0,
      intent.minute ?? 0,
      period: intent.dayPeriod,
    );
    final note = displayText(intent.messageText ?? '');
    final text = note.isEmpty ? _l10n.reminderDefault : note;
    final ok = await ref.read(appLauncherProvider).scheduleReminder(when, text);
    final day = when.day == now.day && when.month == now.month
        ? _l10n.dayToday
        : _l10n.dayTomorrow;
    _prompt(
      ok ? CallPromptKind.reminderSet : CallPromptKind.reminderFailed,
      const [],
      '$day ${hhmm(when)} — $text',
      ok ? _l10n.reminderSetSpoken(day, _clockWords(when), text) : null,
    );
  }

  /// 20:09 -> "yigirma nol to'qqiz", 8:00 -> "sakkiz": how the voice reads a clock time.
  String _clockWords(DateTime t) {
    final h = t.hour == 0 ? 'nol' : uzNumber(t.hour);
    if (t.minute == 0) {
      return h;
    }
    final m = t.minute < 10 ? 'nol ${uzNumber(t.minute)}' : uzNumber(t.minute);
    return '$h $m';
  }

  Future<void> _screenshot() async {
    // The card must not be in the picture.
    state = state.copyWith(clearCallPrompt: true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final ok = await ref.read(appLauncherProvider).takeScreenshot();
    _prompt(
      ok ? CallPromptKind.screenshotDone : CallPromptKind.screenshotNeedsHelper,
    );
  }

  Future<void> _notUnderstood() async {
    // Only while the assistant is on its own ("Hey Jimi"): a tap on the button just shows the result.
    final voiceMode =
        ref.read(settingsProvider).value?.backgroundEnabled ?? false;
    if (!voiceMode || state.transcript.trim().isEmpty) {
      return; // silence: nothing to say
    }
    _misses++;
    if (_misses > 1) {
      _misses = 0;
      _prompt(CallPromptKind.giveUp);
      return;
    }
    _prompt(CallPromptKind.notUnderstood);
    await _begin(
      answering: true,
    ); // and listen again: no need to say "Hey Jimi" once more
  }

  AppLocalizations get _l10n => lookupAppLocalizations(const Locale('uz'));

  /// Where the user is: the saved position (nearest city's name) or the city picked in Settings.
  City get _city {
    final s = ref.read(settingsProvider).value;
    if (s != null && s.useLocation && s.lat != null && s.lon != null) {
      return nearestCity(s.lat!, s.lon!);
    }
    return cityById(s?.cityId);
  }

  /// Keeps the saved position fresh. [ask]: show the permission dialog (only possible on screen).
  Future<void> refreshLocation({bool ask = false}) async {
    final s = ref.read(settingsProvider).value;
    if (s == null || !s.useLocation) {
      return;
    }
    try {
      var p = await _permissions.status(AppPermission.location);
      if (p != PermissionState.granted && ask) {
        p = await _permissions.request(AppPermission.location);
      }
      if (p != PermissionState.granted) {
        return;
      }
      final pos = await ref.read(backgroundBridgeProvider).lastLocation();
      if (pos != null) {
        await ref
            .read(settingsProvider.notifier)
            .change((c) => c.copyWith(lat: pos[0], lon: pos[1]));
      }
    } on Object {
      // No position is not an error: the picked city is used.
    }
  }

  /// Runs an online request; when it fails (no connection) and the accessibility helper is on,
  /// the assistant switches Wi-Fi, then mobile data, on by itself and tries again.
  Future<T?> _withInternet<T>(Future<T?> Function() fetch) async {
    final first = await fetch();
    if (first != null) {
      return first;
    }
    final controls = ref.read(systemControlsProvider);
    if (ref.read(hostPlatformProvider).isDesktop ||
        !await controls.canAutomate()) {
      return null;
    }
    for (final target in [SystemTarget.wifi, SystemTarget.mobileData]) {
      _log('no internet: switching ${target.name} on');
      if (!await controls.openPanel(target, on: true)) {
        continue;
      }
      await controls.awaitAutomation();
      // The network needs a few seconds to come up.
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(const Duration(seconds: 2));
        final r = await fetch();
        if (r != null) {
          return r;
        }
      }
    }
    return null;
  }

  Future<void> _tellWeather(int dayOffset) async {
    await refreshLocation();
    final city = _city;
    final w = await _withInternet(
      () => ref.read(onlineInfoProvider).weather(city, dayOffset),
    );
    if (w == null) {
      _prompt(CallPromptKind.noInternet);
      return;
    }
    final a = weatherAnswer(_l10n, _city, dayOffset, w);
    _prompt(CallPromptKind.weatherIs, const [], a.text, a.spoken);
  }

  Future<void> _tellPrayer(Prayer? prayer) async {
    await refreshLocation();
    final intent = state.intent;
    final whole =
        intent != null &&
        prayer == null &&
        !intent.normalizedText.contains('keyingi') &&
        !intent.normalizedText.contains('navbatdagi');
    final a = prayerAnswer(
      _l10n,
      _city,
      ref.read(clockProvider)(),
      prayer: prayer,
      all: whole,
    );
    _prompt(CallPromptKind.prayerIs, const [], a.text, a.spoken);
  }

  Future<void> _convertCurrency(Intent intent) async {
    final from = intent.currency ?? 'USD';
    final to = intent.toCurrency ?? 'UZS';
    final info = ref.read(onlineInfoProvider);
    final rateFrom = await _withInternet(() => info.rateToUzs(from));
    final rateTo = await _withInternet(() => info.rateToUzs(to));
    if (rateFrom == null || rateTo == null) {
      _prompt(CallPromptKind.noInternet);
      return;
    }
    final a = currencyAnswer(
      _l10n,
      intent.amount ?? 1,
      from,
      to,
      rateFrom,
      rateTo,
    );
    _prompt(CallPromptKind.currencyIs, const [], a.text, a.spoken);
  }

  /// "Telegramni och": no confirmation, opening an app is harmless.
  /// "Chrome'ni yop", "telegramni va fayllarni yop": quits each named app.
  Future<void> _closeApp(String? query) async {
    final launcher = ref.read(appLauncherProvider);
    final apps = AppResolver(await launcher.installedApps());
    final closed = <String>[];
    final missed = <String>[];
    for (final part in (query ?? '').split(
      RegExp(r'\s+(?:va|hamda|bilan)\s+|\s*,\s*', caseSensitive: false),
    )) {
      if (part.trim().isEmpty) continue;
      final match = apps.resolve(part);
      if (match == null) {
        missed.add(displayText(part));
      } else if (await launcher.closeApp(match.app.packageName)) {
        closed.add(match.app.label);
      } else {
        missed.add(match.app.label);
      }
    }
    if (closed.isNotEmpty) {
      _prompt(CallPromptKind.appClosedNamed, const [], closed.join(', '));
    } else {
      _prompt(CallPromptKind.appNotRunning, const [], missed.join(', '));
    }
  }

  Future<void> _openApp(String? query) async {
    if (query == null || query.trim().isEmpty) {
      _prompt(CallPromptKind.appAsk);
      await _begin(answering: true);
      return;
    }
    final launcher = ref.read(appLauncherProvider);
    final match = AppResolver(await launcher.installedApps()).resolve(query);
    if (match == null) {
      _prompt(CallPromptKind.appNotFound, const [], displayText(query));
      return;
    }
    final ok = await launcher.open(match.app.packageName);
    _prompt(
      ok ? CallPromptKind.appOpened : CallPromptKind.appFailed,
      const [],
      match.app.label,
    );
  }

  Future<void> _systemToggle(SystemTarget target, bool on) async {
    final controls = ref.read(systemControlsProvider);
    if (target == SystemTarget.flashlight) {
      final ok = await controls.flashlight(on: on);
      _prompt(
        ok
            ? (on ? CallPromptKind.flashOn : CallPromptKind.flashOff)
            : CallPromptKind.flashFailed,
      );
      return;
    }
    // Wi-Fi, Bluetooth, hotspot, mobile data: Android only lets the user flip these. The
    // accessibility helper (when on) flips the switch itself; "yoqildi" is said only once it has.
    final auto = await controls.canAutomate();
    final ok = await controls.openPanel(target, on: on);
    final done = ok && auto && await controls.awaitAutomation();
    if (!ok && ref.read(hostPlatformProvider).isDesktop) {
      // A laptop switches the radio itself: there is no settings page that failed to open.
      _prompt(CallPromptKind.switchFailed, const [], target.name);
      return;
    }
    _prompt(
      ok ? CallPromptKind.panelOpened : CallPromptKind.panelFailed,
      const [],
      '${target.name}:${on ? 1 : 0}${done ? ':auto' : ''}',
    );
  }

  /// "Oxirgi sms ni o'qi", "Telegramdan kelgan xabarni o'qi".
  Future<void> _readMessages(String? source, int count) async {
    final reader = ref.read(messageReaderProvider);
    if (!await reader.isEnabled()) {
      _prompt(CallPromptKind.needsListener);
      await reader.openSettings();
      return;
    }
    var messages = await reader.recent();
    if (source != null && source.trim().isNotEmpty) {
      final key = fold(normalize(source));
      if (key.startsWith('sms') || key.startsWith('esemes')) {
        messages = [
          for (final m in messages)
            if (m.isSms) m,
        ];
      } else {
        final apps = await ref.read(appLauncherProvider).installedApps();
        final match = AppResolver(apps).resolve(source);
        if (match != null) {
          messages = [
            for (final m in messages)
              if (m.packageName == match.app.packageName) m,
          ];
        }
      }
    }
    if (messages.isEmpty) {
      _prompt(CallPromptKind.noMessages);
      return;
    }
    final shown = messages.take(count);
    _prompt(
      CallPromptKind.messagesRead,
      const [],
      [
        for (final m in shown)
          '${m.sender.isEmpty ? m.appLabel : m.sender}: ${m.text}',
      ].join('\n'),
    );
  }

  Future<void> _lockScreen() async {
    if (!(await ref.read(featuresProvider.future)).lockScreen) {
      _prompt(CallPromptKind.lockUnavailable);
      return;
    }
    final controls = ref.read(systemControlsProvider);
    switch (await controls.lock()) {
      case LockResult.done:
        _prompt(CallPromptKind.locked);
      case LockResult.needsAdmin:
        _prompt(CallPromptKind.lockNeedsAdmin);
        await controls.requestAdmin();
      case LockResult.failed:
        _prompt(CallPromptKind.lockFailed);
    }
  }

  /// "Rasmga ol": the camera opens ready to shoot; the shutter is the user's.
  Future<void> _openCamera({required bool video}) async {
    final ok = await ref.read(appLauncherProvider).openCamera(video: video);
    _prompt(
      ok
          ? (video ? CallPromptKind.cameraVideo : CallPromptKind.cameraPhoto)
          : CallPromptKind.appFailed,
      const [],
      '',
    );
  }

  /// The contact is known: ask for the text if it is missing, then ask to confirm.
  Future<void> _continueSms() async {
    final contact = _smsContact!;
    final body = _smsBody;
    if (body == null || body.trim().isEmpty) {
      _prompt(CallPromptKind.smsAskBody, [contact]);
    } else {
      _prompt(CallPromptKind.smsConfirm, [contact], body);
    }
    await _begin(answering: true);
  }

  Future<void> _sendSms(CallPrompt prompt) async {
    final contact = prompt.first!;
    final body = prompt.messageText ?? '';
    final number = contact.contact.phoneNumber;
    if (number == null || body.isEmpty) {
      _prompt(CallPromptKind.smsFailed, [contact], body);
      return;
    }
    if (_viaTelegram) {
      // Telegram has no "send" call for other apps: the chat opens with the text typed in,
      // and the accessibility helper (when on) presses "send".
      final auto = await ref.read(systemControlsProvider).canAutomate();
      final ok = await ref
          .read(appLauncherProvider)
          .openTelegramChat(number, body);
      _prompt(
        ok
            ? (auto
                  ? CallPromptKind.telegramSent
                  : CallPromptKind.telegramOpened)
            : CallPromptKind.telegramFailed,
        [contact],
        body,
      );
      return;
    }
    final features = await ref.read(featuresProvider.future);
    if (!features.autoSms) {
      // No SEND_SMS in this build: the SMS app opens with everything filled in.
      final ok = await ref.read(smsSenderProvider).compose(number, body);
      _prompt(ok ? CallPromptKind.smsComposeOpened : CallPromptKind.smsFailed, [
        contact,
      ], body);
      return;
    }
    var sms = await _permissions.status(AppPermission.sms);
    if (sms != PermissionState.granted) {
      sms = await _permissions.request(AppPermission.sms);
    }
    if (sms != PermissionState.granted) {
      _prompt(CallPromptKind.needsSms, [contact], body);
      return;
    }
    final ok = await ref.read(smsSenderProvider).send(number, body);
    _prompt(ok ? CallPromptKind.smsSent : CallPromptKind.smsFailed, [
      contact,
    ], body);
  }

  void _prompt(
    CallPromptKind kind, [
    List<ContactCandidate> candidates = const [],
    String? messageText,
    String? spoken,
  ]) {
    final prompt = CallPrompt(
      kind,
      candidates: candidates,
      messageText: messageText,
      spoken: spoken,
    );
    state = state.copyWith(callPrompt: prompt);
    if (!expectsAnswer(kind)) {
      unawaited(_say(_spoken(prompt))); // results are spoken at once
    }
  }

  /// "Yes" button (the voice "ha" ends up here too).
  Future<void> confirmCall() async {
    final prompt = state.callPrompt;
    if (prompt?.kind != CallPromptKind.confirm &&
        prompt?.kind != CallPromptKind.smsConfirm) {
      return;
    }
    await _stopAnswerListening();
    if (prompt!.kind == CallPromptKind.smsConfirm) {
      await _sendSms(prompt);
    } else {
      await _dial(prompt.first!);
    }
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
    await _stopAnswerListening();
    if (_smsFlow) {
      _smsContact = candidate;
      await _continueSms();
      return;
    }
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
