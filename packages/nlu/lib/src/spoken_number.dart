/// Numbers as the speech recognizer writes them: digits ("23 4" for 23.4, "1 000 000") or words
/// ("yigirma uch butun to'rt", "ikki yuz ellik ming"). Works on folded tokens (apostrophes removed).
library;

const _small = <String, int>{
  'nol': 0,
  'bir': 1,
  'ikki': 2,
  'uch': 3,
  'tort': 4,
  'besh': 5,
  'olti': 6,
  'yetti': 7,
  'sakkiz': 8,
  'toqqiz': 9,
  'on': 10,
  'yigirma': 20,
  'ottiz': 30,
  'qirq': 40,
  'ellik': 50,
  'oltmish': 60,
  'yetmish': 70,
  'sakson': 80,
  'toqson': 90,
};
const _scales = <String, int>{
  'yuz': 100,
  'ming': 1000,
  'million': 1000000,
  'milyon': 1000000,
  'milliard': 1000000000,
};

/// Words between the whole and the fractional part: "23 butun 4", "23 nuqta 4", "23 u 4".
const decimalWords = {'butun', 'nuqta', 'vergul', 'u'};

class Parsed {
  const Parsed(this.value, this.end);
  final double value;

  /// Index of the first token after the number.
  final int end;
}

bool _isDigits(String w) => RegExp(r'^\d+$').hasMatch(w);

/// Reads a number starting at [start], or null if there is none.
Parsed? parseNumberAt(List<String> t, int start) {
  if (start >= t.length) {
    return null;
  }
  final whole = _wholeAt(t, start);
  if (whole == null) {
    return null;
  }
  var value = whole.value;
  var end = whole.end;
  // "23 butun 4", "23 u 4", "23 nuqta 45"
  if (end + 1 < t.length &&
      decimalWords.contains(t[end]) &&
      _isDigits(t[end + 1])) {
    final frac = t[end + 1];
    value += int.parse(frac) / _pow10(frac.length);
    end += 2;
  } else if (end + 1 < t.length && decimalWords.contains(t[end])) {
    final f = _wholeAt(t, end + 1);
    if (f != null && f.value < 10 && f.value == f.value.roundToDouble()) {
      value += f.value / 10;
      end = f.end;
    }
  }
  return Parsed(value, end);
}

double _pow10(int n) {
  var r = 1.0;
  for (var i = 0; i < n; i++) {
    r *= 10;
  }
  return r;
}

Parsed? _wholeAt(List<String> t, int start) {
  if (_isDigits(t[start])) {
    // "1 000 000": later groups of exactly three digits after a group of 1-3 digits.
    var digits = t[start];
    var end = start + 1;
    if (digits.length <= 3) {
      while (end < t.length &&
          t[end].length == 3 &&
          _isDigits(t[end]) &&
          // "23 456" is 23456 only when it is not followed by a decimal reading: keep it simple
          // and treat exact three-digit groups as thousands.
          true) {
        digits += t[end];
        end++;
      }
    }
    var value = double.parse(digits);
    // "5 ming", "3 million"
    while (end < t.length &&
        _scales.containsKey(t[end]) &&
        _scales[t[end]]! >= 1000) {
      value *= _scales[t[end]]!;
      end++;
    }
    return Parsed(value, end);
  }
  // Words: accumulate like "ikki yuz ellik ming besh".
  var total = 0.0;
  var current = 0.0;
  var i = start;
  var any = false;
  while (i < t.length) {
    final w = t[i];
    final s = _small[w];
    if (s != null) {
      current += s;
      any = true;
    } else if (w == 'yuz' && (any || true)) {
      current = (current == 0 ? 1 : current) * 100;
      any = true;
    } else if (_scales.containsKey(w) && _scales[w]! >= 1000) {
      total += (current == 0 ? 1 : current) * _scales[w]!;
      current = 0;
      any = true;
    } else {
      break;
    }
    i++;
  }
  if (!any) {
    return null;
  }
  return Parsed(total + current, i);
}
