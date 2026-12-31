/// The printed numbers inside one upload, with no other import (TAG-326).
class ReceiptNumbers {
  const ReceiptNumbers._();

  /// Firestore field holding every physical receipt number in an upload.
  static const String componentsField = 'component_receipt_numbers';

  /// TAG-398: the word printed before the number ("Trans:203", "Trans No. 203").
  /// Read with it, one paper had a second number that no check linked to 203.
  /// Same pattern as `NUMBER_LABEL` in functions/receipt_duplicate_check.js
  /// (test/fixtures/receipt_number_labels.json).
  static final RegExp _label = RegExp(
    r'(^|\+)(\s*)trans(?:action)?\s*(?:no|num|number|id)?[\s.:#-]*(?=[\d\u0660-\u0669\u06F0-\u06F9])',
    caseSensitive: false,
  );

  static String withoutLabel(String raw) =>
      raw.replaceAllMapped(_label, (m) => '${m[1]}${m[2]}');

  /// Cleans and normalizes a receipt number for consistent queries and comparisons.
  static String normalizeReceiptNumber(String? raw) {
    if (raw == null) return '';
    return withoutLabel(raw).trim().replaceAll(RegExp(r'\s+'), '');
  }

  /// Physical receipt numbers inside one upload. A combined upload stores
  /// them joined with ' + '; a single receipt yields one entry.
  static List<String> componentReceiptNumbers(String? raw) {
    final out = <String>[];
    for (final part in normalizeReceiptNumber(raw).split('+')) {
      if (part.isNotEmpty && !out.contains(part)) out.add(part);
    }
    return out;
  }

  /// Components of a stored receipt. Records saved before the array field
  /// existed fall back to splitting their joined receipt_number.
  static List<String> storedComponents(Map<String, dynamic> data) {
    final raw = data[componentsField];
    if (raw is List && raw.isNotEmpty) {
      final out = <String>[];
      for (final v in raw) {
        final n = normalizeReceiptNumber(v?.toString());
        if (n.isNotEmpty && !out.contains(n)) out.add(n);
      }
      if (out.isNotEmpty) return out;
    }
    return componentReceiptNumbers(data['receipt_number']?.toString());
  }
}
