/// Prayer times worked out on the phone from the sun's position (no internet, no location).
///
/// Method: Muslim World League (Fajr 18°, Isha 17°), Hanafi Asr (shadow = twice the object),
/// the usual choice in Uzbekistan. It can differ by a few minutes from a mosque's printed timetable.
library;

import 'dart:math' as math;

enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

class PrayerTimes {
  const PrayerTimes(this.date, this.times);

  final DateTime date;
  final Map<Prayer, DateTime> times;

  DateTime operator [](Prayer p) => times[p]!;

  /// The first prayer after [now] today, or null once Isha has passed.
  /// (The sunrise is not a prayer, but "when is the sun rising" is asked just as often.)
  MapEntry<Prayer, DateTime>? next(DateTime now) {
    for (final p in Prayer.values) {
      if (times[p]!.isAfter(now)) {
        return MapEntry(p, times[p]!);
      }
    }
    return null;
  }
}

double _rad(double d) => d * math.pi / 180;
double _deg(double r) => r * 180 / math.pi;
double _fix(double v, double m) => v - m * (v / m).floorToDouble();

/// Times for [date] at the place, as local wall-clock [DateTime]s ([utcOffsetHours], 5 for Uzbekistan).
PrayerTimes prayerTimes(
  DateTime date,
  double lat,
  double lon, {
  double utcOffsetHours = 5,
  double fajrAngle = 18,
  double ishaAngle = 17,
  double asrFactor = 2,
}) {
  final day = DateTime.utc(date.year, date.month, date.day);
  // Julian day at 12:00 UT of that date.
  final jd =
      day.difference(DateTime.utc(2000, 1, 1, 12)).inHours / 24 +
      2451545.0 +
      0.5;
  final d = jd - 2451545.0;

  // The sun's declination and the equation of time at local noon (good to a few seconds).
  final g = _fix(357.529 + 0.98560028 * d, 360);
  final q = _fix(280.459 + 0.98564736 * d, 360);
  final l = _fix(
    q + 1.915 * math.sin(_rad(g)) + 0.020 * math.sin(_rad(2 * g)),
    360,
  );
  final e = 23.439 - 0.00000036 * d;
  final ra =
      _fix(
        _deg(
          math.atan2(math.cos(_rad(e)) * math.sin(_rad(l)), math.cos(_rad(l))),
        ),
        360,
      ) /
      15;
  final decl = _deg(math.asin(math.sin(_rad(e)) * math.sin(_rad(l))));
  final eqt = q / 15 - ra;
  final eqtHours = eqt > 12 ? eqt - 24 : (eqt < -12 ? eqt + 24 : eqt);

  final noon = 12 + utcOffsetHours - lon / 15 - eqtHours;

  // Hours before/after noon when the sun is [angle] degrees below the horizon (negative = above).
  double? hoursAt(double angle) {
    final x =
        (-math.sin(_rad(angle)) - math.sin(_rad(lat)) * math.sin(_rad(decl))) /
        (math.cos(_rad(lat)) * math.cos(_rad(decl)));
    if (x < -1 || x > 1) {
      return null; // the sun never gets there (far north in summer)
    }
    return _deg(math.acos(x)) / 15;
  }

  final sunHours = hoursAt(0.833)!;
  final fajrHours = hoursAt(fajrAngle) ?? sunHours + 1.5;
  final ishaHours = hoursAt(ishaAngle) ?? sunHours + 1.5;
  // Asr: the sun's altitude when the shadow is [asrFactor] times the object plus its noon shadow.
  final asrAlt = _deg(
    math.atan(1 / (asrFactor + math.tan(_rad((lat - decl).abs())))),
  );
  final asrHours = hoursAt(-asrAlt) ?? sunHours;

  DateTime at(double hours) {
    final minutes = (hours * 60).round();
    return DateTime(
      date.year,
      date.month,
      date.day,
    ).add(Duration(minutes: minutes));
  }

  return PrayerTimes(date, {
    Prayer.fajr: at(noon - fajrHours),
    Prayer.sunrise: at(noon - sunHours),
    Prayer.dhuhr: at(
      noon + 2 / 60,
    ), // a couple of minutes after the sun passes the middle
    Prayer.asr: at(noon + asrHours),
    Prayer.maghrib: at(noon + sunHours),
    Prayer.isha: at(noon + ishaHours),
  });
}

String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
