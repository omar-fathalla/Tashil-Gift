import 'arabic_numbers_utils.dart';

final _time = RegExp(r'(?:^|\s)(\d{1,2}):(\d{2})(?::\d{2})?\s*(am|pm|a\.m\.|p\.m\.|ص|م)?$');

/// The time printed on a receipt as a 24-hour "HH:MM", or '' when it is not a
/// clear time (TAG-234). The server compares it between two papers that carry
/// one number, so a doubtful value is dropped, never repaired.
String printedReceiptTime(Object? raw) {
  final m = _time.firstMatch('${raw ?? ''}'.toEnglishDigits().trim().toLowerCase());
  if (m == null) return '';
  var hour = int.parse(m[1]!);
  final minute = int.parse(m[2]!);
  final half = m[3];
  if (minute > 59 || hour > 23) return '';
  if (half != null && hour <= 12) {
    final pm = half.startsWith('p') || half == 'م';
    if (hour == 0) return '';
    hour = hour % 12 + (pm ? 12 : 0);
  }
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(hour)}:${two(minute)}';
}

/// Minutes of a stored "HH:MM", or null.
int? receiptTimeMinutes(Object? stored) {
  final t = printedReceiptTime(stored);
  return t.isEmpty ? null : int.parse(t.substring(0, 2)) * 60 + int.parse(t.substring(3));
}

final _ownPrintId = RegExp(r'^rcpt_.+_t([01]\d|2[0-3])[0-5]\d$');

/// Whether the server gave this receipt its own document because another paper
/// of the same day already held the number (TAG-234). The id cannot be edited.
bool isRepeatedNumberDocId(Object? docId) => _ownPrintId.hasMatch('${docId ?? ''}');
