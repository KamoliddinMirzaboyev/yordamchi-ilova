import 'package:nlu/nlu.dart';

import '../../core/online_info.dart';
import '../../l10n/app_localizations.dart';

/// What is shown and what is read aloud for one answer.
typedef Answer = ({String text, String spoken});

String _sky(AppLocalizations l, int code) {
  if (code == 0) return l.skyClear;
  if (code <= 2) return l.skyPartly;
  if (code == 3) return l.skyCloudy;
  if (code == 45 || code == 48) return l.skyFog;
  if (code >= 51 && code <= 57) return l.skyDrizzle;
  if (code >= 61 && code <= 67) return l.skyRain;
  if (code >= 71 && code <= 77) return l.skySnow;
  if (code >= 80 && code <= 82) return l.skyShowers;
  if (code == 85 || code == 86) return l.skySnow;
  if (code >= 95) return l.skyThunder;
  return l.skyCloudy;
}

/// -3 -> "-3", spoken "minus uch".
String _deg(int v) => v > 0 ? '+$v' : '$v';
String _degWords(int v) => v < 0 ? 'minus ${uzNumber(-v)}' : uzNumber(v);

Answer weatherAnswer(
  AppLocalizations l,
  City city,
  int dayOffset,
  WeatherInfo w,
) {
  final day = dayOffset == 1 ? l.dayTomorrow : l.dayToday;
  final sky = _sky(l, w.code);
  return (
    text: l.weatherText(
      city.name,
      day,
      sky,
      _deg(w.temp),
      _deg(w.max),
      _deg(w.min),
      '${w.rainChance}',
      '${w.windKmh}',
    ),
    spoken: l.weatherSpoken(
      city.name,
      day,
      sky,
      _degWords(w.temp),
      _degWords(w.max),
      _degWords(w.min),
      uzNumber(w.rainChance),
    ),
  );
}

String prayerName(AppLocalizations l, Prayer p) => switch (p) {
  Prayer.fajr => l.prayerFajr,
  Prayer.sunrise => l.prayerSunrise,
  Prayer.dhuhr => l.prayerDhuhr,
  Prayer.asr => l.prayerAsr,
  Prayer.maghrib => l.prayerMaghrib,
  Prayer.isha => l.prayerIsha,
};

String _timeWords(DateTime t) => t.minute == 0
    ? uzNumber(t.hour)
    : '${uzNumber(t.hour)} ${uzNumber(t.minute)}';

/// [prayer] null: the next one (or tomorrow's Bomdod after Xufton); [all]: the whole day.
Answer prayerAnswer(
  AppLocalizations l,
  City city,
  DateTime now, {
  Prayer? prayer,
  bool all = false,
}) {
  final today = prayerTimes(now, city.lat, city.lon);
  if (all) {
    final lines = [
      for (final p in Prayer.values) '${prayerName(l, p)}  ${hhmm(today[p])}',
    ];
    return (
      text: '${city.name}\n${lines.join('\n')}',
      spoken: l.prayerAllSpoken(
        city.name,
        [
          for (final p in Prayer.values)
            '${prayerName(l, p)} ${_timeWords(today[p])}',
        ].join('. '),
      ),
    );
  }
  Prayer which;
  DateTime when;
  if (prayer != null) {
    which = prayer;
    when = today[prayer];
    if (!when.isAfter(now) && prayer == Prayer.fajr) {
      // Asked after Bomdod has passed: still today's time, it is what people want to know.
    }
  } else {
    final next = today.next(now);
    if (next != null) {
      which = next.key;
      when = next.value;
    } else {
      final tomorrow = prayerTimes(
        now.add(const Duration(days: 1)),
        city.lat,
        city.lon,
      );
      which = Prayer.fajr;
      when = tomorrow[Prayer.fajr];
    }
  }
  final name = prayerName(l, which);
  const key = '';
  return (
    text: l.prayerOne(city.name, name, hhmm(when), key),
    spoken: l.prayerOneSpoken(city.name, name, _timeWords(when), key),
  );
}

String currencyName(AppLocalizations l, String code) => switch (code) {
  'USD' => l.curUSD,
  'EUR' => l.curEUR,
  'RUB' => l.curRUB,
  'KZT' => l.curKZT,
  'CNY' => l.curCNY,
  'GBP' => l.curGBP,
  _ => l.curUZS,
};

/// [rateFrom] and [rateTo]: so'm per one unit (1 for UZS).
Answer currencyAnswer(
  AppLocalizations l,
  double amount,
  String from,
  String to,
  double rateFrom,
  double rateTo,
) {
  final result = amount * rateFrom / rateTo;
  String show(double v, String code) => code == 'UZS'
      ? groupDigits(v.round())
      : groupDigits(v, decimals: v == v.roundToDouble() ? 0 : 2);
  String say(double v, String code) => code == 'UZS'
      ? uzNumberBig(v.round())
      : uzAmount(double.parse(v.toStringAsFixed(2)));
  final unitRate = rateFrom / rateTo;
  final rateText = from == 'UZS'
      ? '1 ${currencyName(l, to)} = ${groupDigits(rateTo.round())} ${l.curUZS}'
      : '1 ${currencyName(l, from)} = ${show(unitRate, to)} ${currencyName(l, to)}';
  return (
    text: l.currencyText(
      show(amount, from),
      currencyName(l, from),
      show(result, to),
      currencyName(l, to),
      rateText,
    ),
    spoken: l.currencySpoken(
      say(amount, from),
      currencyName(l, from),
      say(result, to),
      currencyName(l, to),
    ),
  );
}
