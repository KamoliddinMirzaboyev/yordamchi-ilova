import 'dart:typed_data';

import 'package:record/record.dart';

/// Microphone as a stream of 16 kHz mono float PCM (-1..1), what the ASR expects.
abstract interface class AudioSource {
  Future<Stream<Float32List>> start();
  Future<void> stop();
  Future<void> dispose();
}

/// Converts little-endian 16-bit PCM chunks to floats. Chunks from the platform
/// may split a sample across two buffers, so a stray byte is carried over.
class Pcm16Decoder {
  int? _carry;

  Float32List convert(Uint8List bytes) {
    final carry = _carry;
    final total = bytes.length + (carry == null ? 0 : 1);
    final samples = total ~/ 2;
    final out = Float32List(samples);
    var i = 0; // index into bytes
    for (var s = 0; s < samples; s++) {
      final int lo;
      if (s == 0 && carry != null) {
        lo = carry;
      } else {
        lo = bytes[i++];
      }
      final hi = bytes[i++];
      var v = (hi << 8) | lo;
      if (v >= 0x8000) v -= 0x10000;
      out[s] = v / 32768.0;
    }
    _carry = i < bytes.length ? bytes[i] : null;
    return out;
  }
}

class RecordAudioSource implements AudioSource {
  final AudioRecorder _recorder = AudioRecorder();

  @override
  Future<Stream<Float32List>> start() async {
    final decoder = Pcm16Decoder();
    final bytes = await _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
        // Tuned for speech recognition: louder, less processed than the default source,
        // so a quiet "Hey Jimi" from across the car still gets through.
        autoGain: true,
        // Never take audio focus: listening must not pause the driver's music, YouTube or Telegram
        // (the default asks for focus on every (re)start of the microphone).
        audioInterruption: AudioInterruptionMode.none,
        androidConfig: AndroidRecordConfig(
          audioSource: AndroidAudioSource.voiceRecognition,
        ),
      ),
    );
    return bytes.map(decoder.convert);
  }

  @override
  Future<void> stop() async {
    await _recorder.stop();
  }

  @override
  Future<void> dispose() => _recorder.dispose();
}
