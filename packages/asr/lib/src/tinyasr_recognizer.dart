import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'speech_recognizer.dart';
import 'tinyasr_worker.dart';
import 'transcript_assembler.dart';

/// [SpeechRecognizer] backed by TinyASR through `dart:ffi`.
///
/// All native work runs in one worker isolate that keeps the model loaded.
/// [init] is slow (~seconds: unzip + load); [start]/[finish] are cheap.
class TinyAsrRecognizer implements SpeechRecognizer {
  TinyAsrRecognizer({
    required this.libraryPath,
    required this.loadAsrModel,
    required this.loadVadModel,
    this.language = 'uz-Cyrl',
    this.threads = 1,
    this.beam = 0,
  });

  /// "libtinyasr.so" on Android; an absolute path in host tests.
  final String libraryPath;

  /// Return the model file, raw or gzipped (detected by magic bytes).
  final Future<Uint8List> Function() loadAsrModel;
  final Future<Uint8List> Function() loadVadModel;

  /// Language code inside the model file (see [languages] after [init]); null = all
  /// (several languages cost several times the CPU).
  ///
  /// The model has `uz-Latn` (Turkish-style letters: ö ğ ç ş), `uz-Latin-Russian` and
  /// `uz-Cyrl`. Default is Cyrillic: its spelling is exact, `nlu` transliterates it, and
  /// Russian loan words ("звонить") arrive in a form the parser knows.
  final String? language;

  /// Threads for the math (1 = calling thread only). Tune on the real phone.
  final int threads;

  /// Beam width of the full-context passes: 0 = library default (4), 1 = greedy (fastest).
  final int beam;

  Isolate? _isolate;
  ReceivePort? _fromWorker;
  SendPort? _toWorker;
  Completer<void>? _ready;
  Completer<void>? _started;
  Completer<void>? _finished;
  Completer<void>? _disposed;
  StreamController<AsrResult>? _results;
  TranscriptAssembler _assembler = TranscriptAssembler();
  final Stopwatch _clock = Stopwatch();

  List<String> languages = const [];
  int apiVersion = 0;

  /// Audio chunk size the model prefers, in ms (0 before [init]).
  int chunkMs = 0;

  bool get isReady => _ready?.isCompleted ?? false;

  @override
  Future<void> init() {
    final existing = _ready;
    if (existing != null) return existing.future;
    final ready = _ready = Completer<void>();
    unawaited(_boot(ready));
    return ready.future;
  }

  Future<void> _boot(Completer<void> ready) async {
    try {
      final port = _fromWorker = ReceivePort();
      final handshake = Completer<SendPort>();
      port.listen((Object? m) {
        if (m is SendPort) {
          handshake.complete(m);
        } else {
          _onWorkerMessage(m! as List<Object?>);
        }
      });
      _isolate = await Isolate.spawn(
        tinyAsrWorkerMain,
        port.sendPort,
        debugName: 'tinyasr',
      );
      _toWorker = await handshake.future;
      final asr = await loadAsrModel();
      final vad = await loadVadModel();
      _toWorker!.send([
        'init',
        libraryPath,
        TransferableTypedData.fromList([asr]),
        TransferableTypedData.fromList([vad]),
        threads,
      ]);
    } on Object catch (e, st) {
      if (!ready.isCompleted) ready.completeError(e, st);
    }
  }

  void _onWorkerMessage(List<Object?> m) {
    switch (m[0]! as String) {
      case 'ready':
        languages = (m[1]! as List<Object?>).cast<String>();
        apiVersion = m[2]! as int;
        chunkMs = m[3]! as int;
        _ready!.complete();
      case 'started':
        _started?.complete();
      case 'events':
        _publish(m[1]! as String);
      case 'finished':
        _publish(m[1]! as String, finishing: true);
        _results?.close();
        _results = null;
        _finished?.complete();
      case 'disposed':
        _disposed?.complete();
      case 'error':
        final error = StateError('TinyASR worker (${m[1]}): ${m[2]}');
        for (final c in [_ready, _started, _finished]) {
          if (c != null && !c.isCompleted) {
            c.completeError(error);
          }
        }
        _results?.addError(error);
    }
  }

  void _publish(String json, {bool finishing = false}) {
    final sink = _results;
    if (sink == null || sink.isClosed) return;
    for (final r in _assembler.apply(
      json,
      _clock.elapsed,
      finishing: finishing,
    )) {
      sink.add(r);
    }
    if (finishing) {
      // Always end with one final result, even when the last events changed nothing.
      sink.add(
        AsrResult(text: _assembler.text, isFinal: true, at: _clock.elapsed),
      );
    }
  }

  @override
  Stream<AsrResult> start({String? language}) {
    if (!isReady) {
      throw StateError('TinyAsrRecognizer.init() must complete first');
    }
    _assembler = TranscriptAssembler();
    _clock
      ..reset()
      ..start();
    final controller = _results = StreamController<AsrResult>();
    _started = Completer<void>();
    _toWorker!.send(['start', language ?? this.language, beam]);
    return controller.stream;
  }

  @override
  void pushAudio(Float32List pcm) {
    // Messages are ordered, so 'push' after 'start' is safe without awaiting 'started'.
    _toWorker?.send([
      'push',
      TransferableTypedData.fromList([pcm]),
    ]);
  }

  @override
  Future<void> finish() {
    final done = _finished = Completer<void>();
    _toWorker!.send(['finish']);
    return done.future;
  }

  @override
  Future<void> dispose() async {
    final worker = _toWorker;
    if (worker != null) {
      _disposed = Completer<void>();
      worker.send(['dispose']);
      await _disposed!.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
    }
    _isolate?.kill(priority: Isolate.immediate);
    _fromWorker?.close();
    _isolate = null;
    _toWorker = null;
    _ready = null;
  }
}
