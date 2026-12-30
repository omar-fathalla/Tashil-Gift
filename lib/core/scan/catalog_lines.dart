import 'receipt_lines.dart';

/// The lines to look up in the company catalog: the name and barcode as read.
/// TAG-212: the cut size and the price are no barcode, so such a line is
/// looked up by its name. TAG-223: a line whose name ends with the till's
/// price is looked up without it too, and one whose short code may be the
/// price also without the code (a catalog may hold a real short code). These
/// come last, so the server's line limit never drops a line as read for them.
List<Map<String, String>> catalogLines(Iterable<dynamic> products) {
  final asRead = <Map<String, String>>[];
  final unglued = <Map<String, String>>[];
  for (final p in products) {
    final name = (p.name as String?)?.trim() ?? '';
    final code = (p.barcode as String?)?.trim() ?? '';
    final item = p is ExtractedProductItem ? p : null;
    final codeIsPrice = item?.sizeGluedToPrice != null;
    final surely = codeIsPrice && code.contains(RegExp('[.,]'));
    asRead.add({'name': name, 'barcode': surely ? '' : code});
    if (codeIsPrice && !surely) unglued.add({'name': name, 'barcode': ''});
    final cleaned = item?.nameWithoutPrice;
    if (cleaned != null && (code.isEmpty || codeIsPrice)) {
      unglued.add({'name': cleaned.name, 'barcode': ''});
    }
  }
  return [...asRead, ...unglued];
}
