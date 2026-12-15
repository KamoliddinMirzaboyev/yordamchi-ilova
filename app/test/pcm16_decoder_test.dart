import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yordamchi/core/audio_source.dart';

void main() {
  Uint8List le(List<int> samples) {
    final b = ByteData(samples.length * 2);
    for (var i = 0; i < samples.length; i++) {
      b.setInt16(i * 2, samples[i], Endian.little);
    }
    return b.buffer.asUint8List();
  }

  test('converts 16-bit little-endian samples to -1..1 floats', () {
    final out = Pcm16Decoder().convert(le([0, 16384, -16384, 32767, -32768]));
    expect(out, [0, 0.5, -0.5, closeTo(0.99997, 1e-4), -1]);
  });

  test('a sample split across two chunks is rejoined', () {
    final d = Pcm16Decoder();
    final bytes = le([1000, -2000, 3000]);
    final first = d.convert(Uint8List.sublistView(bytes, 0, 3));
    final second = d.convert(Uint8List.sublistView(bytes, 3));
    expect([...first, ...second], [1000 / 32768, -2000 / 32768, 3000 / 32768]);
  });

  test(
    'empty chunk yields no samples',
    () => expect(Pcm16Decoder().convert(Uint8List(0)), isEmpty),
  );

  test('a single stray byte is kept for the next chunk', () {
    final d = Pcm16Decoder();
    expect(d.convert(Uint8List.fromList([0x10])), isEmpty);
    expect(d.convert(Uint8List.fromList([0x00])), [16 / 32768]);
  });
}
