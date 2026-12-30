/// Takes a stored receipt line back to what was read, before the app's rules
/// filled it (the table in TAG-306). For receipts saved by a phone: the scan
/// on the server keeps its own reading (TAG-273, step 3).
library;

import 'package:al_mraay/core/scan/promotional_rule_matcher.dart';
import 'package:al_mraay/core/scan/receipt_lines.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';

/// The line as read, or null when it can no longer be told: a fill that kept
/// the name only may have wiped the printed code (TAG-212).
///
/// [nameToBarcode] is the scan's catalog: after the rules ran, the app
/// appended the catalog name to a line whose barcode it knows (TAG-137).
ExtractedProductItem? originalLine(ExtractedProductItem line, Map<String, String> nameToBarcode) {
  final barcode = line.barcode.trim();
  final catalogName = barcode.isEmpty ? null : PromotionalRuleMatcher.catalogNameOfBarcode(barcode, nameToBarcode);
  final suffix = catalogName == null ? '' : ' $catalogName';
  final name = suffix.length > 1 && line.name.endsWith(suffix)
      ? line.name.substring(0, line.name.length - suffix.length)
      : line.name;
  switch (line.barcodeSource) {
    case '':
      return line.copyWith(name: name);
    case kBarcodeSourceCatalogNameFill:
      return null;
    case kBarcodeSourceCatalogDigitFix:
      if (line.barcodeRead.isEmpty) return null;
    case kBarcodeSourceCatalogFill || kBarcodeSourceCatalogGuess:
      if (line.nameRead.isNotEmpty || barcode.isEmpty) return null;
    default:
      return null;
  }
  return line.copyWith(name: name, barcode: line.barcodeRead, barcodeSource: '', barcodeRead: '');
}
