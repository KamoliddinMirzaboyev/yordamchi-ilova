import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import '../audio_source.dart';
import '../pcm_player.dart';

/// A recorder or player program and the arguments for raw 16-bit mono PCM on stdin/stdout.
typedef PcmTool = ({String executable, List<String> Function(int rate) args});

/// Linux microphone through whichever recorder is installed: PipeWire (Ubuntu 22.10+),
/// PulseAudio or plain ALSA. The `record` plugin needs `parecord`, which Ubuntu no longer
/// installs by default, so the app runs the tool itself.
class ProcessAudioSource implements AudioSource {
  ProcessAudioSource({List<PcmTool>? tools}) : _tools = tools ?? recorders;

  static final List<PcmTool> recorders = [
    (
      executable: 'pw-cat',
      args: (r) => [
        '--record',
        '--raw',
        '--rate',
        '$r',
        '--channels',
        '1',
        '--format',
        's16',
        '-',
      ],
    ),
    (
      executable: 'parec',
      args: (r) => ['--rate=$r', '--channels=1', '--format=s16le', '--raw'],
    ),
    (
      executable: 'arecord',
      args: (r) => ['-q', '-f', 'S16_LE', '-r', '$r', '-c', '1', '-t', 'raw'],
    ),
  ];

  final List<PcmTool> _tools;
  Process? _process;

  @override
  Future<Stream<Float32List>> start() async {
    await stop();
    for (final tool in _tools) {
      try {
        final p = await Process.start(tool.executable, tool.args(16000));
        _process = p;
        unawaited(p.stderr.drain<void>());
        final decoder = Pcm16Decoder();
        return p.stdout.map((b) => decoder.convert(Uint8List.fromList(b)));
      } on ProcessException {
        continue; // not installed: try the next one
      }
    }
    throw StateError(
      'No microphone recorder found: install pipewire-bin, pulseaudio-utils or alsa-utils',
    );
  }

  @override
  Future<void> stop() async {
    final p = _process;
    _process = null;
    if (p != null) {
      p.kill();
      await p.exitCode.timeout(const Duration(seconds: 2), onTimeout: () => -1);
    }
  }

  @override
  Future<void> dispose() => stop();
}

/// Plays the voice by feeding raw PCM to a player program (Linux).
class ProcessPcmPlayer implements PcmPlayer {
  ProcessPcmPlayer({List<PcmTool>? tools}) : _tools = tools ?? players;

  static final List<PcmTool> players = [
    (
      // pw-play cannot read raw samples from a pipe; pw-cat can with --raw.
      executable: 'pw-cat',
      args: (r) => [
        '--playback',
        '--raw',
        '--rate',
        '$r',
        '--channels',
        '1',
        '--format',
        's16',
        '-',
      ],
    ),
    (
      executable: 'pacat',
      args: (r) => ['--rate=$r', '--channels=1', '--format=s16le', '--raw'],
    ),
    (
      executable: 'aplay',
      args: (r) => ['-q', '-f', 'S16_LE', '-r', '$r', '-c', '1', '-t', 'raw'],
    ),
  ];

  final List<PcmTool> _tools;
  Process? _process;

  @override
  Future<void> play(Uint8List pcm16, int sampleRate) async {
    await stop();
    for (final tool in _tools) {
      final Process p;
      try {
        p = await Process.start(tool.executable, tool.args(sampleRate));
      } on ProcessException {
        continue;
      }
      _process = p;
      unawaited(p.stdout.drain<void>());
      unawaited(p.stderr.drain<void>());
      try {
        p.stdin.add(pcm16);
        await p.stdin.close();
      } on Object {
        // stopped while writing
      }
      await p.exitCode;
      if (identical(_process, p)) _process = null;
      await _tail(p);
      return;
    }
  }

  /// The player exits when the last samples are handed to the sound server, a moment before
  /// they come out of the speakers. Without this pause the assistant hears the end of its own
  /// sentence ("Ўчирилди.") when it starts listening again.
  Future<void> _tail(Process finished) async {
    if (_process == null) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
  }

  @override
  Future<void> stop() async {
    final p = _process;
    _process = null;
    p?.kill();
  }
}

/// A WAV file for [pcm16] (mono, 16-bit).
Uint8List wavBytes(Uint8List pcm16, int sampleRate) {
  final header = ByteData(44);
  void ascii(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      header.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  header.setUint32(4, 36 + pcm16.length, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little); // PCM
  header.setUint16(22, 1, Endian.little); // mono
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * 2, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  header.setUint32(40, pcm16.length, Endian.little);
  return (BytesBuilder(copy: false)
        ..add(header.buffer.asUint8List())
        ..add(pcm16))
      .takeBytes();
}

/// Windows: writes a WAV and plays it with the built-in SoundPlayer (no extra install).
class WindowsPcmPlayer implements PcmPlayer {
  Process? _process;
  int _n = 0;

  @override
  Future<void> play(Uint8List pcm16, int sampleRate) async {
    await stop();
    final file = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}koma_asist_${pid}_${_n++ % 4}.wav',
    );
    try {
      await file.writeAsBytes(wavBytes(pcm16, sampleRate), flush: true);
      final p = await Process.start('powershell.exe', [
        '-NoProfile',
        '-NonInteractive',
        '-Command',
        "(New-Object Media.SoundPlayer '${file.path.replaceAll("'", "''")}').PlaySync()",
      ]);
      _process = p;
      unawaited(p.stdout.drain<void>());
      unawaited(p.stderr.drain<void>());
      await p.exitCode;
      if (identical(_process, p)) {
        _process = null;
        await Future<void>.delayed(
          const Duration(milliseconds: 500),
        ); // room echo
      }
    } on Object {
      // no sound: the answer is also on the screen
    }
  }

  @override
  Future<void> stop() async {
    final p = _process;
    _process = null;
    p?.kill();
  }
}

/// Testing aid (desktop only): plays a 16 kHz mono 16-bit WAV into the assistant as if it came
/// from the microphone, in real time, then silence. Set `KOMA_ASIST_AUDIO_FILE=/path/to.wav`
/// to check "Hey Jimi, soat necha" end to end without speaking.
class FileAudioSource implements AudioSource {
  FileAudioSource(this.path, {Duration delay = const Duration(seconds: 3)})
    : _pos = -delay.inMilliseconds * 16;

  final String path;
  Timer? _timer;
  StreamController<Float32List>? _out;
  Float32List? _samples;

  /// Next sample to play; negative = silence before the file starts (models still loading).
  /// Kept across restarts, as time goes on for a real microphone too.
  int _pos;

  @override
  Future<Stream<Float32List>> start() async {
    await stop();
    final samples = _samples ??= await _load();
    const chunk = 1600; // 100 ms
    final out = _out = StreamController<Float32List>();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      final data = Float32List(chunk);
      for (var i = 0; i < chunk; i++, _pos++) {
        if (_pos >= 0 && _pos < samples.length) data[i] = samples[_pos];
      }
      out.add(data);
    });
    return out.stream;
  }

  Future<Float32List> _load() async {
    final bytes = await File(path).readAsBytes();
    final isWav =
        bytes.length > 44 &&
        String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF';
    return Pcm16Decoder().convert(isWav ? bytes.sublist(44) : bytes);
  }

  @override
  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    await _out?.close();
    _out = null;
  }

  @override
  Future<void> dispose() => stop();
}

/// A short, soft two-note "ding" (16-bit mono PCM) that says "I heard you": played when the wake
/// word is caught, so the user knows the assistant is listening to the command.
Uint8List chimePcm({int rate = 22050, double gain = 1}) {
  const notes = [
    (880.0, 0.0, 0.12),
    (1318.5, 0.09, 0.22),
  ]; // (Hz, start s, length s)
  final total = (rate * 0.36).round();
  final out = ByteData(total * 2);
  for (var i = 0; i < total; i++) {
    final t = i / rate;
    var v = 0.0;
    for (final (hz, start, len) in notes) {
      final x = t - start;
      if (x < 0 || x > len) continue;
      // Quick attack, smooth decay.
      final env = math.min(1.0, x / 0.008) * math.pow(1 - x / len, 2);
      v += math.sin(2 * math.pi * hz * x) * env * 0.22 * gain;
    }
    out.setInt16(i * 2, (v.clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return out.buffer.asUint8List();
}
