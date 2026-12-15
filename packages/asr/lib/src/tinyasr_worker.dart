import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'tinyasr_bindings.dart';

/// Entry point of the worker isolate. It owns the native library, the loaded
/// models (kept warm for the whole app life) and the current session, so the
/// UI isolate never blocks on ASR math.
///
/// Protocol (all messages are `List<Object?>`, first item is the command):
///   main -> worker: init, start, push, finish, dispose
///   worker -> main: ready, started, events, finished, error, disposed
void tinyAsrWorkerMain(SendPort toMain) {
  final inbox = ReceivePort();
  toMain.send(inbox.sendPort);
  final worker = _Worker(toMain);
  inbox.listen((Object? message) {
    final msg = message! as List<Object?>;
    try {
      switch (msg[0]! as String) {
        case 'init':
          worker.init(msg);
        case 'start':
          worker.start(msg);
        case 'push':
          worker.push(msg[1]! as TransferableTypedData);
        case 'finish':
          worker.finish();
        case 'dispose':
          worker.dispose();
          inbox.close();
      }
    } on Object catch (e) {
      toMain.send(['error', msg[0], e.toString()]);
    }
  });
}

class _Worker {
  _Worker(this._toMain);

  final SendPort _toMain;
  late final TinyAsrBindings _api;
  Pointer<Void> _models = nullptr;
  Pointer<Void> _session = nullptr;
  Pointer<Float> _pcm = nullptr;
  int _pcmCapacity = 0;

  void init(List<Object?> msg) {
    final libraryPath = msg[1]! as String;
    final asr = _maybeGunzip(
      (msg[2]! as TransferableTypedData).materialize().asUint8List(),
    );
    final vad = _maybeGunzip(
      (msg[3]! as TransferableTypedData).materialize().asUint8List(),
    );
    final threads = msg[4]! as int;

    _api = TinyAsrBindings(DynamicLibrary.open(libraryPath));
    // The library copies the model bytes (tinyasr.h), so our buffers can go right after loading.
    final asrBuf = malloc<Uint8>(asr.length)
      ..asTypedList(asr.length).setAll(0, asr);
    final vadBuf = malloc<Uint8>(vad.length)
      ..asTypedList(vad.length).setAll(0, vad);
    final err = malloc<Uint8>(512);
    try {
      _models = _api.load(
        asrBuf,
        asr.length,
        vadBuf,
        vad.length,
        err.cast<Utf8>(),
        512,
      );
      if (_models == nullptr) {
        throw StateError(
          'tinyasr_load failed: ${err.cast<Utf8>().toDartString()}',
        );
      }
    } finally {
      malloc
        ..free(asrBuf)
        ..free(vadBuf)
        ..free(err);
    }
    if (threads > 1) _api.setThreads(_models, threads);

    final langs = [
      for (var i = 0; i < _api.langCount(_models); i++)
        _api.lang(_models, i).toDartString(),
    ];
    _toMain.send(['ready', langs, _api.version(), _api.chunkMs(_models)]);
  }

  static Uint8List _maybeGunzip(Uint8List bytes) {
    final isGzip = bytes.length > 2 && bytes[0] == 0x1f && bytes[1] == 0x8b;
    return isGzip ? Uint8List.fromList(gzip.decode(bytes)) : bytes;
  }

  void start(List<Object?> msg) {
    _freeSession();
    final langs = msg[1] as String?;
    final beam = msg[2]! as int;
    final langsPtr = langs == null
        ? nullptr.cast<Utf8>()
        : langs.toNativeUtf8();
    try {
      _session = _api.sessionNew(
        _models,
        langsPtr,
        nullptr.cast<Utf8>(),
        nullptr,
        beam,
        0,
      );
    } finally {
      if (langsPtr != nullptr) malloc.free(langsPtr);
    }
    if (_session == nullptr) {
      throw StateError('tinyasr_session_new returned NULL');
    }
    _toMain.send(['started']);
  }

  void push(TransferableTypedData data) {
    if (_session == nullptr) return;
    final samples = data.materialize().asFloat32List();
    if (samples.length > _pcmCapacity) {
      if (_pcm != nullptr) malloc.free(_pcm);
      _pcm = malloc<Float>(samples.length);
      _pcmCapacity = samples.length;
    }
    _pcm.asTypedList(samples.length).setAll(0, samples);
    final json = _api.sessionPush(_session, _pcm, samples.length);
    _toMain.send(['events', json == nullptr ? '' : json.toDartString()]);
  }

  void finish() {
    if (_session == nullptr) {
      _toMain.send(['finished', '']);
      return;
    }
    final json = _api.sessionFinish(_session);
    final text = json == nullptr ? '' : json.toDartString();
    _freeSession();
    _toMain.send(['finished', text]);
  }

  void _freeSession() {
    if (_session != nullptr) {
      _api.sessionFree(_session);
      _session = nullptr;
    }
  }

  void dispose() {
    _freeSession();
    if (_models != nullptr) {
      _api.free(_models);
      _models = nullptr;
    }
    if (_pcm != nullptr) {
      malloc.free(_pcm);
    }
    _pcm = nullptr;
    _toMain.send(['disposed']);
  }
}
