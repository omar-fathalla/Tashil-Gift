import '../services/receipt_deduplication_helper.dart';
import 'receipt_print_time.dart';

/// `trans/pos/store/ddmmyy`: the store and the day are part of the number.
final RegExp _fullNumber = RegExp(r'^\d+/\d+/\d+/\d{6}$');

bool _isAccepted(Map<String, dynamic> r) =>
    r['status'] == 'accepted' || r['is_valid'] == true;

bool _isRefused(Map<String, dynamic> r) =>
    !_isAccepted(r) && (r['status'] == 'rejected' || r['is_valid'] == false);

/// What makes two attempts the same paper, or null when that is not certain:
/// campaign, branch and number, plus the date unless the number holds it.
String? _paperKey(Map<String, dynamic> r, String number) {
  final campaign = (r['campaignId'] ?? '').toString().trim();
  final branch = (r['branch_id'] ?? '').toString().trim();
  if (campaign.isEmpty || branch.isEmpty || number.isEmpty) return null;
  if (_fullNumber.hasMatch(number)) return '$campaign|$branch|$number';
  final date = (r['receipt_date'] ?? '').toString().trim();
  return date.isEmpty ? null : '$campaign|$branch|$number|$date';
}

String _numberOf(Map<String, dynamic> r) =>
    ReceiptDeduplicationHelper.normalizeReceiptNumber(
      r['receipt_number']?.toString(),
    );

/// The papers of an accepted record: two receipts in one photo are saved as
/// «a + b» and each of them was accepted (TAG-213).
Iterable<String> _acceptedPaperKeys(Map<String, dynamic> r) sync* {
  for (final number in {
    _numberOf(r),
    ...ReceiptDeduplicationHelper.storedComponents(r),
  }) {
    final key = _paperKey(r, number);
    if (key != null) yield key;
  }
}

/// A refused attempt that a recheck found already accepted under another
/// record (`superseded_by`, TAG-207). Deleting that record clears the field.
bool isSupersededRefusal(Map<String, dynamic> r) =>
    _isRefused(r) && (r['superseded_by'] ?? '').toString().isNotEmpty;

/// [receipts] without the refused attempts of a paper that was accepted, so it
/// shows as accepted only (TAG-206). The records themselves are not touched,
/// and an uncertain match stays visible.
List<Map<String, dynamic>> withoutSupersededRefusals(
  List<Map<String, dynamic>> receipts,
) {
  final accepted = <String, List<int?>>{};
  for (final r in receipts.where(_isAccepted)) {
    for (final key in _acceptedPaperKeys(r)) {
      (accepted[key] ??= []).add(receiptTimeMinutes(r['receipt_time']));
    }
  }
  // TAG-234: a number printed again two hours later may be another customer's.
  bool hidden(Map<String, dynamic> r) {
    final mine = receiptTimeMinutes(r['receipt_time']);
    return accepted[_paperKey(r, _numberOf(r))]?.any(
          (t) => t == null || mine == null || (t - mine).abs() < 120,
        ) ??
        false;
  }

  return [
    for (final r in receipts)
      if (!isSupersededRefusal(r) &&
          (!_isRefused(r) || !hidden(r)))
        r,
  ];
}
