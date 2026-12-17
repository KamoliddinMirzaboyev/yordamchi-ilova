import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yordamchi/core/energy_gate.dart';

Float32List chunk(double amplitude, {int ms = 100}) {
  final n = 16 * ms;
  return Float32List.fromList([
    for (var i = 0; i < n; i++) amplitude * math.sin(i * 0.3),
  ]);
}

int samples(List<Float32List> l) => l.fold(0, (a, b) => a + b.length);

void main() {
  test('quiet audio is never forwarded', () {
    final gate = EnergyGate();
    for (var i = 0; i < 100; i++) {
      expect(gate.process(chunk(0.002)).forward, isEmpty);
    }
    expect(gate.isOpen, isFalse);
  });

  test('speech opens the gate and brings the pre-roll along', () {
    final gate = EnergyGate();
    for (var i = 0; i < 10; i++) {
      gate.process(chunk(0.002));
    }
    final out = gate.process(chunk(0.2));
    expect(gate.isOpen, isTrue);
    // 500 ms of the quiet audio before it + the loud chunk itself
    expect(samples(out.forward), 16 * 500 + 16 * 100);
  });

  test('stays open through short pauses', () {
    final gate = EnergyGate();
    gate.process(chunk(0.2));
    for (var i = 0; i < 5; i++) {
      final out = gate.process(chunk(0.002)); // 500 ms pause < hang-over
      expect(out.closed, isFalse);
      expect(out.forward, isNotEmpty);
    }
    expect(gate.isOpen, isTrue);
  });

  test('closes after the hang-over and says so once', () {
    final gate = EnergyGate();
    gate.process(chunk(0.2));
    var closedCount = 0;
    for (var i = 0; i < 20; i++) {
      if (gate.process(chunk(0.002)).closed) {
        closedCount++;
      }
    }
    expect(closedCount, 1);
    expect(gate.isOpen, isFalse);
    expect(gate.process(chunk(0.002)).forward, isEmpty);
  });

  test('constant loud noise is learned as the background', () {
    final gate = EnergyGate();
    var closed = false;
    for (var i = 0; i < 400; i++) {
      closed = gate.process(chunk(0.05)).closed || closed;
    }
    expect(closed, isTrue, reason: 'it must not stay open forever');
    // After learning, the same noise no longer opens it.
    for (var i = 0; i < 30; i++) {
      gate.process(chunk(0.05));
    }
    expect(gate.threshold, greaterThan(0.05));
  });

  test('speech over a noisy floor still opens it', () {
    final gate = EnergyGate();
    for (var i = 0; i < 100; i++) {
      gate.process(chunk(0.02));
    }
    expect(gate.process(chunk(0.3)).forward, isNotEmpty);
  });
}
