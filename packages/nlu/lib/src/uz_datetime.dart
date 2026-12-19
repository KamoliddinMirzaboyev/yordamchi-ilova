/// Uzbek words for numbers, the time and the date (offline; no locale data needed).
library;

const _ones = [
  '',
  'bir',
  'ikki',
  'uch',
  "to'rt",
  'besh',
  'olti',
  'yetti',
  'sakkiz',
  "to'qqiz",
];
const _tens = [
  '',
  "o'n",
  'yigirma',
  "o'ttiz",
  'qirq',
  'ellik',
  'oltmish',
  'yetmish',
  'sakson',
  "to'qson",
];

/// 0..9999 in words: 2026 -> "ikki ming yigirma olti".
String uzNumber(int n) {
  if (n == 0) {
    return 'nol';
  }
  final parts = <String>[];
  var rest = n;
  if (rest >= 1000) {
    parts.addAll([_ones[rest ~/ 1000], 'ming']);
    rest %= 1000;
  }
  if (rest >= 100) {
    parts.addAll([_ones[rest ~/ 100], 'yuz']);
    rest %= 100;
  }
  if (rest >= 10) {
    parts.add(_tens[rest ~/ 10]);
    rest %= 10;
  }
  if (rest > 0) {
    parts.add(_ones[rest]);
  }
  return parts.join(' ');
}

/// 17 -> "o'n yettinchi" (vowel at the end: -nchi, consonant: -inchi).
String uzOrdinal(int n) {
  final w = uzNumber(n);
  return 'aeiou'.contains(w[w.length - 1]) ? '${w}nchi' : '${w}inchi';
}

const uzWeekdays = [
  'dushanba',
  'seshanba',
  'chorshanba',
  'payshanba',
  'juma',
  'shanba',
  'yakshanba',
];
const uzMonths = [
  'yanvar',
  'fevral',
  'mart',
  'aprel',
  'may',
  'iyun',
  'iyul',
  'avgust',
  'sentabr',
  'oktabr',
  'noyabr',
  'dekabr',
];

/// What the screen shows: "Soat 15:42".
String timeText(DateTime t) =>
    'Soat ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// What is read aloud: "Soat o'n besh qirq ikki" ("Soat o'n besh" on the hour).
String timeSpoken(DateTime t) {
  final h = uzNumber(t.hour);
  if (t.minute == 0) {
    return 'Soat $h.';
  }
  return 'Soat $h, ${uzNumber(t.minute)} daqiqa.';
}

/// "Soat yigirmadan to'qqiz daqiqa o'tdi", "Soat yigirmaga o'n daqiqa qoldi", "Soat yigirma bo'ldi".
String timeSpokenNice(DateTime t) {
  String hour(int h) => h == 0 || h == 24 ? 'nol' : uzNumber(h);
  final h = t.hour;
  final m = t.minute;
  if (m == 0) {
    return 'Soat ${hour(h)} bo\'ldi.';
  }
  if (m <= 30) {
    return 'Soat ${hour(h)}dan ${uzNumber(m)} daqiqa o\'tdi.';
  }
  return 'Soat ${hour((h + 1) % 24)}ga ${uzNumber(60 - m)} daqiqa qoldi.';
}

/// The same on screen, in digits: "Soat 20 dan 9 daqiqa o'tdi".
String timeTextNice(DateTime t) {
  final h = t.hour;
  final m = t.minute;
  if (m == 0) {
    return 'Soat $h bo\'ldi';
  }
  if (m <= 30) {
    return 'Soat $h dan $m daqiqa o\'tdi';
  }
  return 'Soat ${(h + 1) % 24} ga ${60 - m} daqiqa qoldi';
}

/// "Payshanba, 17-dekabr, 2026-yil".
String dateText(DateTime d) =>
    '${_cap(uzWeekdays[d.weekday - 1])}, ${d.day}-${uzMonths[d.month - 1]}, ${d.year}-yil';

/// "Bugun payshanba, o'n yettinchi dekabr, ikki ming yigirma oltinchi yil."
String dateSpoken(DateTime d) =>
    'Bugun ${uzWeekdays[d.weekday - 1]}, ${uzOrdinal(d.day)} ${uzMonths[d.month - 1]}, '
    '${uzOrdinal(d.year)} yil.';

String _cap(String s) => s[0].toUpperCase() + s.substring(1);

/// Any whole number up to 999 999 999 999 in words: 295000 -> "ikki yuz to'qson besh ming".
String uzNumberBig(int n) {
  if (n < 0) {
    return 'minus ${uzNumberBig(-n)}';
  }
  if (n < 1000) {
    return uzNumber(n);
  }
  const units = [
    (1000000000, 'milliard'),
    (1000000, 'million'),
    (1000, 'ming'),
  ];
  final parts = <String>[];
  var rest = n;
  for (final (size, name) in units) {
    final q = rest ~/ size;
    if (q > 0) {
      parts.addAll([uzNumber(q), name]);
      rest %= size;
    }
  }
  if (rest > 0) {
    parts.add(uzNumber(rest));
  }
  return parts.join(' ');
}

/// An amount in words: 23.4 -> "yigirma uch butun to'rt", 12150.5 -> "o'n ikki ming ... butun besh".
String uzAmount(double v) {
  final cents = (v.abs() * 100).round();
  final whole = cents ~/ 100;
  final frac = cents % 100;
  final sign = v < 0 ? 'minus ' : '';
  if (frac == 0) {
    return '$sign${uzNumberBig(whole)}';
  }
  final f = frac % 10 == 0
      ? uzNumber(frac ~/ 10)
      : (frac < 10 ? 'nol ${uzNumber(frac)}' : uzNumber(frac));
  return '$sign${uzNumberBig(whole)} butun $f';
}

/// 295000 -> "295 000"; 23.4 -> "23,4" (screen text).
String groupDigits(num v, {int decimals = 0}) {
  final fixed = v.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ' ',
  );
  final sign = v < 0 ? '-' : '';
  return decimals == 0 ? '$sign$whole' : '$sign$whole,${parts[1]}';
}
