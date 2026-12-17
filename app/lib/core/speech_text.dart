import 'package:nlu/nlu.dart' show transliterate;

/// Turns on-screen text into something the Uzbek voice can read: Latin letters, plain apostrophes,
/// no symbols or emoji, lines joined by a pause.
String prepareSpeech(String text) {
  var s = transliterate(text);
  s = s.replaceAll(RegExp("[\u02BB\u02BC\u2019\u2018`\u00B4]"), "'");
  s = s.replaceAll(RegExp(r'[\r\n]+'), '. ');
  s = s.replaceAll('…', '.');
  // Keep letters, digits and basic punctuation only.
  s = s.replaceAll(RegExp(r"[^\p{L}\p{N}\s.,!?:;'\-]", unicode: true), ' ');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return s;
}
