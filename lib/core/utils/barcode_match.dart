/// TAG-86: when a receipt barcode counts as a catalog barcode.
///
/// Exact match always counts. A prefix match only covers the real POS
/// variation (a 12-digit UPC printed as a 13-digit EAN, or the other way
/// round): one code has exactly 12 digits and the other exactly 13. A
/// truncated catalog code such as `622115510` (9 digits) must never swallow
/// every Unilever barcode that starts with it, and a 14-digit reading (one
/// digit too many) must never count as the 13-digit code it starts with
/// (TAG-171). Mirrors barcodePrefixVariant in
/// functions/consuming_spend_ladder.js.
library;

final RegExp _upc12 = RegExp(r'^\d{12}$');
final RegExp _ean13 = RegExp(r'^\d{13}$');

/// Whether [receipt] and [catalog] name the same product.
bool barcodesMatch(String receipt, String catalog) {
  final a = receipt.trim();
  final b = catalog.trim();
  if (a.isEmpty || b.isEmpty) return false;
  if (a == b) return true;
  return barcodePrefixVariant(a, b);
}

/// The 12/13-digit prefix variation only (no exact match).
bool barcodePrefixVariant(String receipt, String catalog) {
  final a = receipt.trim();
  final b = catalog.trim();
  final (shorter, longer) = a.length <= b.length ? (a, b) : (b, a);
  return _upc12.hasMatch(shorter) && _ean13.hasMatch(longer) && longer.startsWith(shorter);
}

/// TAG-128 (Mohamed, 7 Dec): a 14-digit carton (GTIN-14) of an item carries
/// the item's EAN-13 without its check digit in digits 2-13. Compares those
/// 12 digits with the first 12 of the 13-digit code, either way round. Used
/// only by the exclusion list of an «all company except» rule; mirrors
/// gtin14CartonMatch in functions/product_scope.js.
bool gtin14CartonMatch(String a, String b) {
  final x = a.trim();
  final y = b.trim();
  final digits = RegExp(r'^\d+$');
  if (!digits.hasMatch(x) || !digits.hasMatch(y)) return false;
  final carton = x.length == 14 ? x : y;
  final unit = identical(carton, x) ? y : x;
  if (carton.length != 14 || unit.length != 13) return false;
  return carton.substring(1, 13) == unit.substring(0, 12);
}
