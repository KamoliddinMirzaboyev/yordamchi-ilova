/// Phone numbers as people say them: "sakson sakkizli to'qqiz yuz ellik yetti oltmish olti yetmish bir"
/// (88 957 66 71) or as the recognizer writes them ("88 957 66 71", "998889576671", "+998 88 ...").
/// Works on folded tokens (apostrophes removed).
library;

const _units = <String, int>{
  'nol': 0,
  'bir': 1,
  'ikki': 2,
  'uch': 3,
  'tort': 4,
  'besh': 5,
  'olti': 6,
  'yetti': 7,
  'sakkiz': 8, 'toqqiz': 9,
  // Operators' prefixes are said "sakkizli", "toqqizli", "yettili": the same digit.
  'sakkizli': 8, 'toqqizli': 9, 'yettili': 7, 'oltili': 6, 'beshli': 5,
  'sakkizlik': 8, 'toqqizlik': 9, 'yettilik': 7, 'oltilik': 6, 'beshlik': 5,
};
const _tens = <String, int>{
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

/// One spoken group at [i]: a hundred ("to'qqiz yuz ellik yetti" = 957), a tens+unit ("oltmish olti" = 66)
/// or a single digit. Returns the digits it stands for and the next index.
({String digits, int end})? _group(List<String> t, int i) {
  if (i >= t.length) return null;
  final w = t[i];
  if (RegExp(r'^\d+$').hasMatch(w)) {
    return (digits: w, end: i + 1);
  }
  var j = i;
  var value = 0;
  var any = false;
  if (_units.containsKey(t[j]) &&
      j + 1 < t.length &&
      t[j + 1] == 'yuz' &&
      t[j] != 'nol') {
    value = _units[t[j]]! * 100;
    j += 2;
    any = true;
  } else if (t[j] == 'yuz') {
    value = 100;
    j++;
    any = true;
  }
  if (j < t.length && _tens.containsKey(t[j])) {
    value += _tens[t[j]]!;
    j++;
    any = true;
    if (j < t.length && _units.containsKey(t[j]) && _units[t[j]]! > 0) {
      // "sakson sakkizli" is 88, but "yetmish bir" after "oltmish olti" is a new group, so only one unit joins.
      value += _units[t[j]]!;
      j++;
    }
    return (digits: '$value', end: j);
  }
  if (any) {
    if (j < t.length && _units.containsKey(t[j]) && _units[t[j]]! > 0) {
      value += _units[t[j]]!;
      j++;
    }
    return (digits: '$value', end: j);
  }
  if (_units.containsKey(w)) {
    return (digits: '${_units[w]}', end: i + 1);
  }
  return null;
}

class SpokenPhone {
  const SpokenPhone(this.number, this.start, this.end);

  /// Digits only, 9 (local) or 12 (with 998) long.
  final String number;

  /// Token range [start, end) of the utterance the number was read from.
  final int start;
  final int end;
}

/// Finds a phone number anywhere in [t]; null when there is none.
SpokenPhone? parseSpokenPhone(List<String> raw) {
  // "88lik" is "88" (the operator's code, said "sakson sakkizlik").
  final t = [
    for (final w in raw) RegExp(r'^(\d+)(?:lik|li)$').firstMatch(w)?[1] ?? w,
  ];
  for (var s = 0; s < t.length; s++) {
    if (_group(t, s) == null) continue;
    var digits = '';
    var i = s;
    while (true) {
      if (i < t.length && (t[i] == 'plyus' || t[i] == 'plus' || t[i] == '+')) {
        i++;
        continue;
      }
      if (digits.isNotEmpty && (t[i] == 'lik' || t[i] == 'li')) {
        i++;
        continue;
      }
      final g = _group(t, i);
      if (g == null) break;
      digits += g.digits;
      i = g.end;
      if (digits.length >= 12) break;
    }
    digits = digits.replaceAll(RegExp(r'\D'), '');
    // A full number (9 or 12 digits) or a short service number ("0611", "103", "1234").
    if (digits.length >= 3 && digits.length <= 13) {
      return SpokenPhone(digits, s, i);
    }
  }
  return null;
}
