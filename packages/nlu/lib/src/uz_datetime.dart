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

/// "Payshanba, 17-dekabr, 2026-yil".
String dateText(DateTime d) =>
    '${_cap(uzWeekdays[d.weekday - 1])}, ${d.day}-${uzMonths[d.month - 1]}, ${d.year}-yil';

/// "Bugun payshanba, o'n yettinchi dekabr, ikki ming yigirma oltinchi yil."
String dateSpoken(DateTime d) =>
    'Bugun ${uzWeekdays[d.weekday - 1]}, ${uzOrdinal(d.day)} ${uzMonths[d.month - 1]}, '
    '${uzOrdinal(d.year)} yil.';

String _cap(String s) => s[0].toUpperCase() + s.substring(1);
