import 'receipt_date_window.dart';

/// Disambiguates and parses receipt dates supporting both DD/MM/YYYY and MM/DD/YYYY formats.
/// When ambiguous (e.g. 09/10/26), cross-references against current time and campaign window.
DateTime? parseReceiptDateText(
  String dateStr, {
  DateTime? startDate,
  DateTime? endDate,
}) {
  // 2.0.162: compare against Cairo calendar days, end day inclusive.
  final DateTime? sDay = campaignFirstDay(startDate);
  final DateTime? eDay = campaignLastDay(endDate);
  try {
    // 2.0.155: take only the first date token (ignores a trailing time such
    // as "17:37") and accept '/', '-' or '.' separators. Year-first dates
    // (yyyy/mm/dd) are matched before dd/mm/yy.
    final ymd = RegExp(r'(\d{4})\s*[/\-.]\s*(\d{1,2})\s*[/\-.]\s*(\d{1,2})(?!\d)')
        .firstMatch(dateStr);
    final dmy = ymd == null
        ? RegExp(r'(?<!\d)(\d{1,2})\s*[/\-.]\s*(\d{1,2})\s*[/\-.]\s*(\d{2,4})(?!\d)')
            .firstMatch(dateStr)
        : null;
    final clean = ymd != null
        ? '${ymd.group(1)}/${ymd.group(2)}/${ymd.group(3)}'
        : dmy != null
            ? '${dmy.group(1)}/${dmy.group(2)}/${dmy.group(3)}'
            : dateStr.replaceAll(RegExp(r'[^\d/\-]'), '');
    if (clean.contains('/')) {
      final parts = clean.split('/');
      if (parts.length >= 3) {
        int a = int.parse(parts[0]);
        int b = int.parse(parts[1]);
        int year = int.parse(parts[2]);
        if (year < 100) year += 2000;

        DateTime resolveHealedDate(int y, int m, int d) {
          final direct = DateTime(y, m, d);
          if (sDay != null && direct.isBefore(sDay)) {
            final healedYear = sDay.year;
            if (y != healedYear) {
              final healedDate = DateTime(healedYear, m, d);
              final startBound = DateTime(sDay.year, sDay.month, sDay.day);
              final endBound = eDay != null
                  ? DateTime(eDay.year, eDay.month, eDay.day)
                  : DateTime(2100);
              final tomorrow = DateTime.now().add(const Duration(days: 1));
              if (!healedDate.isBefore(startBound) &&
                  !healedDate.isAfter(endBound) &&
                  !healedDate.isAfter(tomorrow)) {
                // Auto-heal thermal print digit confusion (e.g. broken loop '6' misread as '4' or '5')
                return healedDate;
              }
            }
          }
          return direct;
        }

        // Case 1: YYYY/MM/DD format.
        // 2.0.155: the third part is the day here; it was read as a 2-digit
        // year (+2000), so 2026/10/30 became day 2030 -> 2032-04-21.
        if (a > 1000) {
          return resolveHealedDate(a, b, int.parse(parts[2]));
        }

        // Case 2: Unambiguous day/month
        if (a > 12 && b <= 12) {
          // Must be DD/MM/YYYY
          return resolveHealedDate(year, b, a);
        }
        if (b > 12 && a <= 12) {
          // Must be MM/DD/YYYY
          return resolveHealedDate(year, a, b);
        }

        // Case 3: Ambiguous (both a <= 12 and b <= 12, e.g. 09/10/26)
        // Candidate 1: DD/MM/YYYY (day=a, month=b)
        // Candidate 2: MM/DD/YYYY (month=a, day=b)
        final candidateDDMM = resolveHealedDate(year, b, a);
        final candidateMMDD = resolveHealedDate(year, a, b);

        final now = DateTime.now();
        final tomorrow = now.add(const Duration(days: 1));

        // A receipt cannot be issued in the future
        final bool ddmmInFuture = candidateDDMM.isAfter(tomorrow);
        final bool mmddInFuture = candidateMMDD.isAfter(tomorrow);

        if (ddmmInFuture && !mmddInFuture) {
          return candidateMMDD;
        }
        if (mmddInFuture && !ddmmInFuture) {
          return candidateDDMM;
        }

        // Check against campaign window [sDay, eDay]
        if (sDay != null || eDay != null) {
          final startBound = sDay != null
              ? DateTime(sDay.year, sDay.month, sDay.day)
              : DateTime(2000);
          final endBound = eDay != null
              ? DateTime(eDay.year, eDay.month, eDay.day)
              : DateTime(2100);

          final bool ddmmInWindow = !candidateDDMM.isBefore(startBound) &&
              !candidateDDMM.isAfter(endBound);
          final bool mmddInWindow = !candidateMMDD.isBefore(startBound) &&
              !candidateMMDD.isAfter(endBound);

          if (mmddInWindow && !ddmmInWindow) {
            return candidateMMDD;
          }
          if (ddmmInWindow && !mmddInWindow) {
            return candidateDDMM;
          }
        }

        // Prefer candidate closest to current date
        final diffDDMM = (now.difference(candidateDDMM).inDays).abs();
        final diffMMDD = (now.difference(candidateMMDD).inDays).abs();
        if (diffMMDD < diffDDMM && diffMMDD <= 60) {
          return candidateMMDD;
        }

        return candidateDDMM;
      }
    } else if (clean.contains('-')) {
      final parts = clean.split('-');
      if (parts.length >= 3) {
        int a = int.parse(parts[0]);
        int b = int.parse(parts[1]);
        int c = int.parse(parts[2]);

        DateTime resolveHealedDate(int y, int m, int d) {
          final direct = DateTime(y, m, d);
          if (sDay != null && direct.isBefore(sDay)) {
            final healedYear = sDay.year;
            if (y != healedYear) {
              final healedDate = DateTime(healedYear, m, d);
              final startBound = DateTime(sDay.year, sDay.month, sDay.day);
              final endBound = eDay != null
                  ? DateTime(eDay.year, eDay.month, eDay.day)
                  : DateTime(2100);
              final tomorrow = DateTime.now().add(const Duration(days: 1));
              if (!healedDate.isBefore(startBound) &&
                  !healedDate.isAfter(endBound) &&
                  !healedDate.isAfter(tomorrow)) {
                return healedDate;
              }
            }
          }
          return direct;
        }

        if (a > 1000) {
          return resolveHealedDate(a, b, c);
        } else {
          int year = c < 100 ? c + 2000 : c;
          if (a > 12 && b <= 12) return resolveHealedDate(year, b, a);
          if (b > 12 && a <= 12) return resolveHealedDate(year, a, b);

          final candidateDDMM = resolveHealedDate(year, b, a);
          final candidateMMDD = resolveHealedDate(year, a, b);
          final now = DateTime.now();
          final tomorrow = now.add(const Duration(days: 1));

          if (candidateDDMM.isAfter(tomorrow) && !candidateMMDD.isAfter(tomorrow)) {
            return candidateMMDD;
          }
          if (candidateMMDD.isAfter(tomorrow) && !candidateDDMM.isAfter(tomorrow)) {
            return candidateDDMM;
          }

          if (sDay != null || eDay != null) {
            final startBound = sDay != null
                ? DateTime(sDay.year, sDay.month, sDay.day)
                : DateTime(2000);
            final endBound = eDay != null
                ? DateTime(eDay.year, eDay.month, eDay.day)
                : DateTime(2100);

            final bool ddmmInWindow = !candidateDDMM.isBefore(startBound) &&
                !candidateDDMM.isAfter(endBound);
            final bool mmddInWindow = !candidateMMDD.isBefore(startBound) &&
                !candidateMMDD.isAfter(endBound);

            if (mmddInWindow && !ddmmInWindow) return candidateMMDD;
            if (ddmmInWindow && !mmddInWindow) return candidateDDMM;
          }

          return candidateDDMM;
        }
      }
    }
  } catch (_) {}
  return null;
}
