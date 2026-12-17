import 'normalizer.dart';
import 'similarity.dart';

/// Result of [WakeWord.match]: what follows the wake phrase in the same utterance.
class WakeMatch {
  const WakeMatch(this.remainder);

  /// Normalized text after the wake phrase; empty when only the wake phrase was said.
  final String remainder;
}

/// Detects a spoken wake phrase ("Hey Jimi") at the start of recognized text.
///
/// The speech model is Uzbek, so a foreign name arrives spelled in many ways
/// (джими, жимми, jimmy...). Rules, chosen to avoid false triggers on ordinary Uzbek words:
/// - "hey", "hay" or "xey" followed by the name: the name may be one edit away from the configured one;
/// - the name alone at the very start: must match exactly after canonicalization.
class WakeWord {
  WakeWord(String name) : _name = _canon(name);

  final String _name;

  static const _fillers = {
    'hey',
    'hay',
    'hei',
    'hej',
    'xey',
    'xay',
    'hi',
    'ey',
  };

  /// Collapses spelling variants: jimmy/jimi/djimi/жими -> "jimi".
  static String _canon(String word) {
    var s = fold(normalize(word));
    s = s.replaceAll('dzh', 'j').replaceAll('dj', 'j').replaceAll('zh', 'j');
    s = s.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!); // jimmi -> jimi
    if (s.endsWith('y')) {
      s = '${s.substring(0, s.length - 1)}i'; // jimmy -> jimi
    }
    return s;
  }

  WakeMatch? match(String text) {
    final original = normalize(text)
        .split(' ')
        .where((t) => t.isNotEmpty)
        .toList();
    final tokens = [for (final t in original) fold(t)];
    if (tokens.isEmpty || _name.isEmpty) {
      return null;
    }
    var i = 0;
    var filler = false;
    if (_fillers.contains(tokens[0])) {
      filler = true;
      i = 1;
    } else {
      // "heyjimi" written as one word.
      for (final f in _fillers) {
        if (tokens[0].startsWith(f) && tokens[0].length > f.length) {
          final rest = _canon(tokens[0].substring(f.length));
          if (_same(rest, filler: true)) {
            return WakeMatch(original.sublist(1).join(' '));
          }
        }
      }
    }
    if (i >= tokens.length) {
      return null;
    }
    if (_same(_canon(tokens[i]), filler: filler)) {
      return WakeMatch(original.sublist(i + 1).join(' '));
    }
    return null;
  }

  bool _same(String candidate, {required bool filler}) {
    if (candidate == _name) {
      return true;
    }
    return filler &&
        candidate.length >= 3 &&
        editDistance(candidate, _name) <= 1;
  }
}
