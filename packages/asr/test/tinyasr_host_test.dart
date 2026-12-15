// ignore_for_file: avoid_print
@TestOn('linux || mac-os')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:asr/asr.dart';
import 'package:test/test.dart';

/// Runs the real model on the dev machine. Needs:
///   scripts/build_host.sh and scripts/fetch_models.sh
/// and, for the speech test, a 16 kHz mono float32 raw file in $YORDAMCHI_SAMPLE_F32.
/// Skipped when those are missing, so CI without models stays green.
void main() {
  final root = Directory.current.parent.parent.path;
  final lib = File('$root/native/build/host/libtinyasr.so');
  final asr = File('$root/app/assets/models/uz.tzf.gz');
  final vad = File('$root/app/assets/models/silero_vad.onnx.gz');
  final skip = (lib.existsSync() && asr.existsSync() && vad.existsSync())
      ? null
      : 'native lib or models missing (run scripts/build_host.sh, scripts/fetch_models.sh)';

  late TinyAsrRecognizer rec;

  setUpAll(() async {
    if (skip != null) return;
    rec = TinyAsrRecognizer(
      libraryPath: lib.path,
      loadAsrModel: asr.readAsBytes,
      loadVadModel: vad.readAsBytes,
    );
    await rec.init();
  });
  tearDownAll(() async {
    if (skip == null) await rec.dispose();
  });

  test('loads the Uzbek model', () {
    expect(rec.apiVersion, greaterThan(0));
    expect(rec.languages, isNotEmpty);
    print(
      'languages: ${rec.languages}, api ${rec.apiVersion}, chunk ${rec.chunkMs} ms',
    );
  }, skip: skip);

  test('silence produces a final empty result', () async {
    final results = rec.start();
    final collected = results.toList();
    for (var i = 0; i < 5; i++) {
      rec.pushAudio(Float32List(16000 ~/ 2));
    }
    await rec.finish();
    final list = await collected;
    expect(list.last.isFinal, isTrue);
    expect(list.last.text, isEmpty);
  }, skip: skip);

  test(
    'recognizes a real sample',
    () async {
      final path = Platform.environment['YORDAMCHI_SAMPLE_F32'];
      if (path == null || !File(path).existsSync()) {
        markTestSkipped(
          'set YORDAMCHI_SAMPLE_F32 to a 16 kHz mono float32 file',
        );
        return;
      }
      final bytes = File(path).readAsBytesSync();
      final pcm = Float32List.view(
        bytes.buffer,
        bytes.offsetInBytes,
        bytes.lengthInBytes ~/ 4,
      );
      final results = <AsrResult>[];
      final sub = rec.start().listen(results.add);
      const chunk = 1600; // 100 ms, like the microphone will deliver
      final sw = Stopwatch()..start();
      for (var i = 0; i < pcm.length; i += chunk) {
        rec.pushAudio(
          Float32List.sublistView(pcm, i, (i + chunk).clamp(0, pcm.length)),
        );
      }
      await rec.finish();
      await sub.asFuture<void>();
      print(
        'audio ${(pcm.length / 16000).toStringAsFixed(1)} s, processed in ${sw.elapsedMilliseconds} ms',
      );
      print('FINAL: ${results.last.text}');
      expect(results.last.isFinal, isTrue);
      expect(results.last.text, isNotEmpty);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
