import 'dart:async';
import 'dart:typed_data';

import 'package:asr/asr.dart';
import 'package:yordamchi/core/audio_source.dart';
import 'package:yordamchi/core/mic_permission.dart';

class FakeRecognizer implements SpeechRecognizer {
  FakeRecognizer({this.initError});

  Object? initError;
  int initCalls = 0;
  int startCalls = 0;
  int finishCalls = 0;
  final List<Float32List> pushed = [];
  StreamController<AsrResult>? _controller;

  @override
  Future<void> init() async {
    initCalls++;
    final error = initError;
    if (error != null) throw error;
  }

  @override
  Stream<AsrResult> start() {
    startCalls++;
    return (_controller = StreamController<AsrResult>()).stream;
  }

  void emit(String text, {bool isFinal = false, bool endOfTurn = false}) {
    _controller!.add(
      AsrResult(
        text: text,
        isFinal: isFinal,
        endOfTurn: endOfTurn,
        at: Duration.zero,
      ),
    );
  }

  @override
  void pushAudio(Float32List pcm) => pushed.add(pcm);

  @override
  Future<void> finish() async {
    finishCalls++;
    final c = _controller;
    if (c != null && !c.isClosed) {
      // close() only completes once someone listens; do not wait for it.
      unawaited(c.close());
    }
  }

  @override
  Future<void> dispose() async {}
}

class FakeAudio implements AudioSource {
  StreamController<Float32List>? _controller;
  int startCalls = 0;
  int stopCalls = 0;
  Object? startError;

  void emit(Float32List chunk) => _controller!.add(chunk);

  @override
  Future<Stream<Float32List>> start() async {
    startCalls++;
    final error = startError;
    if (error != null) throw error;
    return (_controller = StreamController<Float32List>()).stream;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> dispose() async {}
}

class FakePermissions implements MicPermissionGateway {
  FakePermissions({this.current = MicPermission.granted, this.afterRequest});

  MicPermission current;

  /// What the system dialog returns; null = unchanged.
  MicPermission? afterRequest;
  int requests = 0;
  int settingsOpened = 0;

  @override
  Future<MicPermission> status() async => current;

  @override
  Future<MicPermission> request() async {
    requests++;
    return current = afterRequest ?? current;
  }

  @override
  Future<void> openSettings() async {
    settingsOpened++;
  }
}
