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
    'ei',
    'he',
    'xe',
    'ay',
    'ai',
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
    // The name alone counts only as the very first word. "Hey <name>" counts anywhere: while
    // a video or a conversation is going on, the phrase arrives in the middle of a long text.
    if (_same(_canon(tokens[0]), filler: false)) {
      return WakeMatch(original.sublist(1).join(' '));
    }
    for (var i = 0; i < tokens.length; i++) {
      if (_fillers.contains(tokens[i])) {
        if (i + 1 < tokens.length &&
            _same(_canon(tokens[i + 1]), filler: true)) {
          return WakeMatch(original.sublist(i + 2).join(' '));
        }
        continue;
      }
      // "heyjimi" written as one word.
      for (final f in _fillers) {
        if (tokens[i].length > f.length && tokens[i].startsWith(f)) {
          if (_same(_canon(tokens[i].substring(f.length)), filler: true)) {
            return WakeMatch(original.sublist(i + 1).join(' '));
          }
        }
      }
    }
    return null;
  }

  bool _same(String candidate, {required bool filler}) {
    if (candidate == _name) {
      return true;
    }
    if (!filler || candidate.length < 3) {
      return false;
    }
    final d = editDistance(candidate, _name);
    // After "hey" the model often mangles a foreign name ("jim", "jimir", "jemi"):
    // allow two edits when the first letter still agrees.
    return d <= 1 || (d <= 2 && candidate[0] == _name[0]);
  }
}
