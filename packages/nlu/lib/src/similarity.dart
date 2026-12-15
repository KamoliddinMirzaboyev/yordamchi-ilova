import 'dart:math' as math;

import 'normalizer.dart';

/// Jaro similarity in [0, 1].
double jaro(String a, String b) {
  if (a == b) return 1;
  if (a.isEmpty || b.isEmpty) return 0;
  final range = math.max(0, math.max(a.length, b.length) ~/ 2 - 1);
  final aMatched = List<bool>.filled(a.length, false);
  final bMatched = List<bool>.filled(b.length, false);
  var matches = 0;
  for (var i = 0; i < a.length; i++) {
    final lo = math.max(0, i - range);
    final hi = math.min(b.length - 1, i + range);
    for (var j = lo; j <= hi; j++) {
      if (!bMatched[j] && a[i] == b[j]) {
        aMatched[i] = true;
        bMatched[j] = true;
        matches++;
        break;
      }
    }
  }
  if (matches == 0) return 0;
  var transpositions = 0;
  var k = 0;
  for (var i = 0; i < a.length; i++) {
    if (!aMatched[i]) continue;
    while (!bMatched[k]) {
      k++;
    }
    if (a[i] != b[k]) transpositions++;
    k++;
  }
  final t = transpositions / 2;
  return (matches / a.length + matches / b.length + (matches - t) / matches) /
      3;
}

/// Jaro-Winkler similarity in [0, 1]: Jaro plus a bonus for a shared prefix.
double jaroWinkler(String a, String b, {double prefixScale = 0.1}) {
  final j = jaro(a, b);
  if (j < 0.7) return j;
  final maxPrefix = math.min(4, math.min(a.length, b.length));
  var prefix = 0;
  while (prefix < maxPrefix && a[prefix] == b[prefix]) {
    prefix++;
  }
  return j + prefix * prefixScale * (1 - j);
}

/// Optimal string alignment distance (insert, delete, substitute, swap).
int editDistance(String a, String b) {
  final d = List.generate(
    a.length + 1,
    (_) => List<int>.filled(b.length + 1, 0),
  );
  for (var i = 0; i <= a.length; i++) {
    d[i][0] = i;
  }
  for (var j = 0; j <= b.length; j++) {
    d[0][j] = j;
  }
  for (var i = 1; i <= a.length; i++) {
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      var v = math.min(
        math.min(d[i - 1][j] + 1, d[i][j - 1] + 1),
        d[i - 1][j - 1] + cost,
      );
      if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
        v = math.min(v, d[i - 2][j - 2] + 1);
      }
      d[i][j] = v;
    }
  }
  return d[a.length][b.length];
}

const _phoneticMap = <String, String>{
  'q': 'k',
  'x': 'h',
  'w': 'f',
  'v': 'f',
  'c': 'k',
  'b': 'p',
  'd': 't',
  'g': 'k',
  'z': 's',
  'j': 'C',
};
const _vowels = 'aeiouy';

/// A simple phonetic key for Uzbek names. It merges sounds ASR confuses
/// (voiced/unvoiced pairs, q/k, x/h), drops vowels after the first letter and
/// collapses repeats: "Sardor", "Sardar" and "Sartor" share one key.
String phoneticKey(String input) {
  var s = fold(normalize(input));
  s = s.replaceAll('sh', 'S').replaceAll('ch', 'C').replaceAll('ng', 'N');
  final out = StringBuffer();
  String? last;
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    final isVowel = _vowels.contains(c);
    if (isVowel && i > 0) continue;
    final mapped = isVowel ? 'A' : (_phoneticMap[c] ?? c);
    if (mapped == last) continue;
    out.write(mapped);
    last = mapped;
  }
  return out.toString();
}

/// Similarity of two name tokens: spelling (70%) plus sound (30%).
double nameSimilarity(String a, String b) {
  final fa = fold(normalize(a));
  final fb = fold(normalize(b));
  if (fa == fb) return 1;
  return 0.7 * jaroWinkler(fa, fb) +
      0.3 * jaroWinkler(phoneticKey(fa), phoneticKey(fb));
}
