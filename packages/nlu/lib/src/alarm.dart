/// "6 ga budilnik qo'y": spoken time -> the next moment that fits. Pure functions.
library;

import 'intent.dart';

/// The next time the alarm should ring for [hour]:[minute].
///
/// A bare "6" is read as 6:00 or 18:00, whichever comes first after [now];
/// "ertalab" / "kechqurun" fix the half of the day. Hours above 12 are taken as spoken.
DateTime nextAlarm(DateTime now, int hour, int minute, {DayPeriod? period}) {
  final candidates = <int>[];
  if (hour > 12 || hour == 0) {
    candidates.add(hour % 24);
  } else if (period == DayPeriod.morning) {
    candidates.add(hour % 12);
  } else if (period == DayPeriod.evening) {
    candidates.add(hour % 12 + 12);
  } else {
    candidates
      ..add(hour % 12)
      ..add(hour % 12 + 12);
  }
  DateTime? best;
  for (final h in candidates) {
    var t = DateTime(now.year, now.month, now.day, h, minute);
    if (!t.isAfter(now)) {
      t = DateTime(now.year, now.month, now.day + 1, h, minute);
    }
    if (best == null || t.isBefore(best)) {
      best = t;
    }
  }
  return best!;
}
