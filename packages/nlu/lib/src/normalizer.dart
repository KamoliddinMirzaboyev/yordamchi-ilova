/// Text normalization for Uzbek ASR output (Latin or Cyrillic).
///
/// Pure functions only. The canonical form is: lowercase Latin, a single ASCII
/// apostrophe (') for o', g' and ', no punctuation, single spaces.
library;

final _apostropheVariants = RegExp('[ʻʼʹˈ‘’‛′´`]');
final _notWordChar = RegExp(r"[^\p{L}\p{N}']+", unicode: true);
final _repeatedApostrophes = RegExp(r"'{2,}");
final _leadingApostrophes = RegExp(r"(^|\s)'+");
final _trailingApostrophes = RegExp(r"'+(?=\s|$)");
final _whitespace = RegExp(r'\s+');

const _cyrillicToLatin = <String, String>{
  'а': 'a', 'б': 'b', 'в': 'v', 'г': 'g', 'д': 'd', 'е': 'e', 'ё': 'yo',
  'ж': 'j', 'з': 'z', 'и': 'i', 'й': 'y', 'к': 'k', 'л': 'l', 'м': 'm',
  'н': 'n', 'о': 'o', 'п': 'p', 'р': 'r', 'с': 's', 'т': 't', 'у': 'u',
  'ф': 'f', 'х': 'x', 'ц': 'ts', 'ч': 'ch', 'ш': 'sh', 'щ': 'shch',
  'ъ': "'", 'ы': 'i', 'ь': '', 'э': 'e', 'ю': 'yu', 'я': 'ya',
  // Uzbek-specific letters.
  'ў': "o'", 'қ': 'q', 'ғ': "g'", 'ҳ': 'h',
  // TinyASR's uz-Latn model writes Uzbek with Turkish-style letters (verified on real output).
  'ö': "o'", 'ğ': "g'", 'ç': 'ch', 'ş': 'sh', 'ı': 'i',
};

/// Cyrillic letters after which "е" is read as "ye" (word start or after a vowel).
const _yeTriggers = 'аеёиоуэюяъўь';

/// Returns the canonical form of [input]. Idempotent.
String normalize(String input) {
  var s = input.toLowerCase();
  s = s.replaceAll(_apostropheVariants, "'");
  s = _transliterate(s);
  s = s.replaceAll(_notWordChar, ' ');
  s = s.replaceAll(_repeatedApostrophes, "'");
  s = s.replaceAllMapped(_leadingApostrophes, (m) => m[1]!);
  s = s.replaceAll(_trailingApostrophes, '');
  return s.replaceAll(_whitespace, ' ').trim();
}

/// Cyrillic (and Turkish-style Latin letters) to standard Uzbek Latin.
/// Plain Latin characters pass through unchanged.
String transliterate(String input) => _transliterate(input.toLowerCase());

String _transliterate(String s) {
  final out = StringBuffer();
  final chars = s.split('');
  for (var i = 0; i < chars.length; i++) {
    final c = chars[i];
    if (c == 'е') {
      final atBoundary =
          i == 0 ||
          chars[i - 1].trim().isEmpty ||
          _yeTriggers.contains(chars[i - 1]);
      out.write(atBoundary ? 'ye' : 'e');
      continue;
    }
    out.write(_cyrillicToLatin[c] ?? c);
  }
  return out.toString();
}

/// Removes apostrophes so "qo'ng'iroq" and "qongiroq" compare equal.
/// ASR often drops them, so every keyword comparison uses this form.
String fold(String normalized) => normalized.replaceAll("'", '');
