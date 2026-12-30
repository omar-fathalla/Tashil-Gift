/// The printed numbers inside one upload, with no other import (TAG-326).
class ReceiptNumbers {
  const ReceiptNumbers._();

  /// Firestore field holding every physical receipt number in an upload.
  static const String componentsField = 'component_receipt_numbers';

  /// Cleans and normalizes a receipt number for consistent queries and comparisons.
  static String normalizeReceiptNumber(String? raw) {
    if (raw == null) return '';
    return raw.trim().replaceAll(RegExp(r'\s+'), '');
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
