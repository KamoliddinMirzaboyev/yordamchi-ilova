import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;
import 'package:voice/voice.dart';

import 'pcm_player.dart';
import 'speech_text.dart';

/// Offline Uzbek voice: Piper `uz_UZ-cv30fd02-medium` run by sherpa-onnx in a worker isolate.
/// The model is unpacked from the app assets on first use and then kept warm.
class PiperVoiceResponder implements VoiceResponder {
  PiperVoiceResponder({PcmPlayer? player})
    : _player = player ?? MethodChannelPcmPlayer();

  final PcmPlayer _player;
  Future<_Synth>? _synth;
  int _generation = 0;

  /// Short phrases already synthesized (the greeting must not wait for the model).
  final Map<String, _Audio> _cache = {};
  double _speed = 1;

  @override
  set speed(double value) {
    final v = value.clamp(0.6, 1.6);
    if (v != _speed) {
      _speed = v;
      _cache.clear(); // the saved sounds were made at the old speed
    }
  }

  /// Loads the model ahead of the first sentence and prepares [phrases].
  @override
  Future<void> warmUp(Iterable<String> phrases) async {
    try {
      final synth = await (_synth ??= _Synth.start());
      for (final p in phrases) {
        final clean = prepareSpeech(p);
        if (clean.isEmpty || _cache.containsKey(clean)) {
          continue;
        }
        final audio = await synth.say(clean, _speed);
        if (audio != null) {
          _cache[clean] = audio;
        }
      }
    } on Object catch (e) {
      debugPrint('YVOICE warm-up failed: $e');
      _synth = null;
    }
  }

  @override
  Future<void> speak(String text) async {
    final id = ++_generation;
    final clean = prepareSpeech(text);
    if (clean.isEmpty) {
      return;
    }
    try {
      var audio = _cache[clean];
      if (audio == null) {
        final synth = await (_synth ??= _Synth.start());
        audio = await synth.say(clean, _speed);
        if (audio != null && clean.length <= 40) {
          _cache[clean] =
              audio; // short, repeated phrases ("Ha", questions) start at once
        }
      }
      if (id != _generation || audio == null) {
        return; // stopped, or a newer sentence replaced this one
      }
      await _player.play(audio.pcm, audio.rate);
    } on Object catch (e) {
      debugPrint('YVOICE speak failed: $e');
      _synth = null; // try to start again next time
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    try {
      await _player.stop();
    } on Object {
      // nothing is playing anyway
    }
  }
}

class _Audio {
  const _Audio(this.pcm, this.rate);

  final Uint8List pcm;
  final int rate;
}

class _Paths {
  const _Paths(this.model, this.tokens, this.data);

  final String model;
  final String tokens;
  final String data;
}

/// Talks to the isolate that owns the sherpa-onnx model.
class _Synth {
  _Synth._(this._port, this._replies);

  final SendPort _port;
  final ReceivePort _replies;
  final Map<int, Completer<_Audio?>> _pending = {};
  int _next = 0;

  static Future<_Synth> start() async {
    final paths = await _ensureFiles();
    final ready = ReceivePort();
    await Isolate.spawn(_entry, [
      ready.sendPort,
      paths.model,
      paths.tokens,
      paths.data,
    ]);
    final first = await ready.first;
    if (first is! SendPort) {
      throw StateError('voice model failed to load: $first');
    }
    final replies = ReceivePort();
    final synth = _Synth._(first, replies);
    replies.listen(synth._onReply);
    return synth;
  }

  void _onReply(Object? message) {
    final m = message! as List<Object?>;
    final completer = _pending.remove(m[0]! as int);
    if (m[1] == null) {
      completer?.complete(null);
      return;
    }
    final bytes = (m[1]! as TransferableTypedData).materialize().asUint8List();
    completer?.complete(_Audio(bytes, m[2]! as int));
  }

  Future<_Audio?> say(String text, double speed) {
    final id = _next++;
    final c = _pending[id] = Completer<_Audio?>();
    _port.send([id, text, _replies.sendPort, speed]);
    return c.future;
  }

  static const _version = 'v1';

  /// Unpacks the assets to the app's private folder once.
  static Future<_Paths> _ensureFiles() async {
    final base = await getApplicationSupportDirectory();
    // Native separators: the paths go to sherpa-onnx's C code (Windows wants backslashes).
    final sep = Platform.pathSeparator;
    final dir = Directory('${base.path}${sep}piper_uz_$_version');
    final ok = File('${dir.path}${sep}ready');
    final paths = _Paths(
      '${dir.path}${sep}uz.onnx',
      '${dir.path}${sep}tokens.txt',
      '${dir.path}${sep}espeak-ng-data',
    );
    if (await ok.exists()) {
      return paths;
    }
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    await dir.create(recursive: true);
    final model = (await rootBundle.load('assets/tts/uz.onnx.gz')).buffer
        .asUint8List();
    final tokens = (await rootBundle.load('assets/tts/tokens.txt')).buffer
        .asUint8List();
    final data = (await rootBundle.load('assets/tts/espeak-ng-data.zip')).buffer
        .asUint8List();
    await File(paths.tokens).writeAsBytes(tokens);
    await Isolate.run(() {
      File(paths.model).writeAsBytesSync(gzip.decode(model));
      final archive = ZipDecoder().decodeBytes(data);
      for (final f in archive) {
        final target =
            '${paths.data}${Platform.pathSeparator}'
            '${f.name.replaceAll('/', Platform.pathSeparator)}';
        if (f.isFile) {
          File(target)
            ..createSync(recursive: true)
            ..writeAsBytesSync(f.content);
        }
      }
    });
    await ok.writeAsString('1');
    return paths;
  }

  static void _entry(List<Object?> args) {
    final out = args[0]! as SendPort;
    try {
      sherpa.initBindings();
      final tts = sherpa.OfflineTts(
        sherpa.OfflineTtsConfig(
          model: sherpa.OfflineTtsModelConfig(
            vits: sherpa.OfflineTtsVitsModelConfig(
              model: args[1]! as String,
              tokens: args[2]! as String,
              dataDir: args[3]! as String,
              // The voice's own recommended settings (see its model card).
              noiseScale: 0.5,
              noiseScaleW: 0.333,
            ),
            numThreads: 2,
            debug: false,
          ),
        ),
      );
      final inbox = ReceivePort();
      out.send(inbox.sendPort);
      inbox.listen((Object? m) {
        final msg = m! as List<Object?>;
        final reply = msg[2]! as SendPort;
        try {
          final audio = tts.generate(
            text: msg[1]! as String,
            speed: msg[3]! as double,
          );
          final pcm = Int16List(audio.samples.length);
          for (var i = 0; i < pcm.length; i++) {
            pcm[i] = (audio.samples[i].clamp(-1.0, 1.0) * 32767).round();
          }
          reply.send([
            msg[0],
            TransferableTypedData.fromList([pcm.buffer.asUint8List()]),
            audio.sampleRate,
          ]);
        } on Object {
          reply.send([msg[0], null, 0]);
        }
      });
    } on Object catch (e) {
      out.send('$e');
    }
  }
}
