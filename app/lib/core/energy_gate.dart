import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

/// Result of feeding one audio chunk to [EnergyGate].
class GateOutput {
  const GateOutput(this.forward, {this.closed = false});

  /// Chunks to give to the recognizer (empty while it is quiet).
  final List<Float32List> forward;

  /// The gate has just closed: an utterance is over.
  final bool closed;
}

/// A cheap "is anybody talking" switch in front of the speech recognizer.
///
/// Waiting for a wake word with the recognizer running on silence burns ~50-100 % of a
/// CPU core. This gate costs a few multiplications per chunk: the recognizer only gets audio
/// when the level rises above the (slowly adapting) background noise, plus a short pre-roll so
/// the first syllable is not cut and a hang-over so the last one is not either.
class EnergyGate {
  EnergyGate({
    this.sampleRate = 16000,
    this.minRms = 0.006,
    this.ratio = 2.2,
    this.preRoll = const Duration(milliseconds: 800),
    this.hangover = const Duration(milliseconds: 900),
    this.maxOpen = const Duration(seconds: 15),
  }) : _floor = minRms / ratio;

  final int sampleRate;

  /// Never open below this level (float samples, -1..1).
  final double minRms;

  /// Speech must exceed the noise floor by this factor.
  final double ratio;
  final Duration preRoll;
  final Duration hangover;

  /// A gate that stays open this long is probably looking at constant noise: it re-learns the floor.
  final Duration maxOpen;

  double _floor;
  bool _open = false;
  int _hangoverLeft = 0;
  int _openSamples = 0;
  int _preRollSamples = 0;
  final Queue<Float32List> _preRoll = Queue();

  bool get isOpen => _open;
  double get threshold => math.max(minRms, _floor * ratio);

  int _samples(Duration d) => d.inMicroseconds * sampleRate ~/ 1000000;

  static double _rms(Float32List chunk) {
    if (chunk.isEmpty) {
      return 0;
    }
    var sum = 0.0;
    for (final v in chunk) {
      sum += v * v;
    }
    return math.sqrt(sum / chunk.length);
  }

  GateOutput process(Float32List chunk) {
    final level = _rms(chunk);
    final loud = level > threshold;
    if (!_open) {
      if (!loud) {
        _floor = _floor * 0.95 + level * 0.05; // follow the background slowly
        _preRoll.addLast(chunk);
        _preRollSamples += chunk.length;
        final cap = _samples(preRoll);
        while (_preRollSamples > cap && _preRoll.length > 1) {
          _preRollSamples -= _preRoll.removeFirst().length;
        }
        return const GateOutput([]);
      }
      _open = true;
      _openSamples = 0;
      _hangoverLeft = _samples(hangover);
      final out = [..._preRoll, chunk];
      _preRoll.clear();
      _preRollSamples = 0;
      _openSamples += chunk.length;
      return GateOutput(out);
    }
    _openSamples += chunk.length;
    if (loud) {
      _hangoverLeft = _samples(hangover);
    } else {
      _hangoverLeft -= chunk.length;
    }
    if (_openSamples > _samples(maxOpen)) {
      // Never quiet for this long: treat the current level as the new background.
      _floor = math.max(_floor, level * 0.9);
      _hangoverLeft = 0;
    }
    if (_hangoverLeft <= 0) {
      _open = false;
      return GateOutput([chunk], closed: true);
    }
    return GateOutput([chunk]);
  }

  /// Treat the gate as already open (speech is known to be going on): it closes after the
  /// usual hang-over of silence.
  void open() {
    _open = true;
    _hangoverLeft = _samples(hangover);
    _openSamples = 0;
  }

  void reset() {
    _open = false;
    _hangoverLeft = 0;
    _preRoll.clear();
    _preRollSamples = 0;
  }
}
