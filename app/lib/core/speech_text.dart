import 'package:nlu/nlu.dart' show transliterate;

/// Turns on-screen text into something the Uzbek voice can read: Latin letters, plain apostrophes,
/// no symbols or emoji, lines joined by a pause.
String prepareSpeech(String text) {
  var s = _pronounceForeign(transliterate(text));
  s = s.replaceAll(RegExp("[\u02BB\u02BC\u2019\u2018`\u00B4]"), "'");
  s = s.replaceAll(RegExp(r'[\r\n]+'), '. ');
  s = s.replaceAll('…', '.');
  // Keep letters, digits and basic punctuation only.
  s = s.replaceAll(RegExp(r"[^\p{L}\p{N}\s.,!?:;'\-]", unicode: true), ' ');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return s;
}

/// English names the Uzbek voice would spell out letter by letter, written as they sound
/// ("Bluetooth" -> "Blutuz"). Endings ("Bluetoothni") stay.
const _foreign = <String, String>{
  r'blue\s?tooth': 'Blutuz',
  r'wi[\s-]?fi': 'Vay fay',
  r'hot\s?spot': 'Xotspot',
  r'google\s+chrome': 'Gugl Xrom',
  r'chrome': 'Xrom',
  r'google': 'Gugl',
  r'youtube': 'Yutub',
  r'whatsapp': 'Votsap',
  r'facebook': 'Feysbuk',
  r'firefox': 'Fayerfoks',
  r'online': 'Onlayn',
  r'offline': 'Oflayn',
};

String _pronounceForeign(String s) {
  _foreign.forEach((pattern, spoken) {
    s = s.replaceAllMapped(
      RegExp('(?<![\\p{L}])$pattern', caseSensitive: false, unicode: true),
      (m) => spoken,
    );
  });
  return s;
}
