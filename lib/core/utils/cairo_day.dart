/// The Cairo clock on its own, with no other import, so a screen that only
/// needs a day does not pull in the receipt code (TAG-325).
library;

DateTime _lastWeekdayOfMonth(int year, int month, int weekday) {
  var d = DateTime.utc(year, month + 1, 0); // last day of month
  while (d.weekday != weekday) {
    d = d.subtract(const Duration(days: 1));
  }
  return d;
}

/// Cairo UTC offset (hours) at [instant].
/// Egypt uses UTC+2, with summer time UTC+3 (2023 onwards) from 00:00 local
/// on the last Friday of April to 24:00 local on the last Thursday of October.
int cairoUtcOffsetHours(DateTime instant) {
  final u = instant.toUtc();
  if (u.year < 2023) return 2;
  final startDay = _lastWeekdayOfMonth(u.year, 4, DateTime.friday);
  final dstStartUtc = startDay.subtract(const Duration(hours: 2));
  final endDay = _lastWeekdayOfMonth(u.year, 10, DateTime.thursday);
  final dstEndUtc = endDay.add(const Duration(hours: 24 - 3));
  return (!u.isBefore(dstStartUtc) && u.isBefore(dstEndUtc)) ? 3 : 2;
}

/// Cairo calendar day of [instant], as a plain local `DateTime(y, m, d)`
/// (same shape as `AiReceiptService.parseReceiptDate` results).
DateTime cairoCalendarDay(DateTime instant) {
  final u = instant.toUtc();
  final c = u.add(Duration(hours: cairoUtcOffsetHours(u)));
  return DateTime(c.year, c.month, c.day);
}

/// The UTC instant of Cairo 00:00 on calendar day (y, m, d).
DateTime cairoStartOfDay(int year, int month, int day) {
  final base = DateTime.utc(year, month, day);
  final summer = base.subtract(const Duration(hours: 3));
  if (cairoUtcOffsetHours(summer) == 3) return summer;
  return base.subtract(const Duration(hours: 2));
}
