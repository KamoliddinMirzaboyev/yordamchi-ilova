// ignore_for_file: avoid_print
// Dev tool: transcribe a raw 16 kHz mono float32 file with the host library.
// Make one with: gst-launch-1.0 -q filesrc location=in.mp3 ! decodebin ! audioconvert ! audioresample ! \
//   audio/x-raw,format=F32LE,rate=16000,channels=1 ! filesink location=out.f32
// Run: dart run tool/transcribe.dart out.f32 uz-Cyrl uz-Latn

import 'dart:io';
import 'dart:typed_data';

import 'package:asr/asr.dart';

Future<void> main(List<String> args) async {
  final root = Directory.current.parent.parent.path;
  final bytes = File(args[0]).readAsBytesSync();
  final pcm = Float32List.view(bytes.buffer, 0, bytes.length ~/ 4);
  for (final lang in args.skip(1)) {
    final rec = TinyAsrRecognizer(
      libraryPath: '$root/native/build/host/libtinyasr.so',
      loadAsrModel: File('$root/app/assets/models/uz.tzf.gz').readAsBytes,
      loadVadModel: File('$root/app/assets/models/silero_vad.onnx.gz')
          .readAsBytes,
      language: lang,
    );
    await rec.init();
    final results = <AsrResult>[];
    final sub = rec.start().listen(results.add);
    final sw = Stopwatch()..start();
    for (var i = 0; i < pcm.length; i += 1600) {
      rec.pushAudio(
        Float32List.sublistView(pcm, i, (i + 1600).clamp(0, pcm.length)),
      );
    }
    await rec.finish();
    await sub.asFuture<void>();
    print('[$lang] ${sw.elapsedMilliseconds} ms: ${results.last.text}');
    await rec.dispose();
  }
}
