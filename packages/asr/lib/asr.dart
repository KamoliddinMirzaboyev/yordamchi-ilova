/// Speech recognition interface. The engine behind it (TinyASR, GPL-3.0) can
/// be swapped without touching the rest of the app.
library;

export 'src/speech_recognizer.dart';
export 'src/tinyasr_recognizer.dart';
export 'src/transcript_assembler.dart';
