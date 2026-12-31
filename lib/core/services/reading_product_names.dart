/// TAG-256 (AIR-109): which product names the receipt reading is told about.
///
/// A rule list holds each product under its correct name, and may hold the
/// same barcode again under spellings the till or the reading once produced.
/// Those spellings exist to MATCH a line. Sent to the reading they did harm:
/// they pushed the list over the old limit of 120 names, so the reading saw
/// only the first 40 names and none of the others.
///
/// The reading now gets one name per barcode (the first in the rule), and the
/// limit counts those names. Matching still uses every spelling ([all]).
library;

import '../../features/admin/domain/promotional_rule.dart';

class ReadingProductNames {
  /// Every name and brand, spellings included: company detection
  /// (`targetBrands`) and sub brands. Never sent to the reading as is.
  final List<String> all;

  /// What the reading may see: [all] without the extra spellings.
  final List<String> forReading;

  /// Some names come from a stored product set (TAG-308): a big offer, so the
  /// open sentence whatever their number.
  final bool _fromSet;

  const ReadingProductNames._(this.all, this.forReading, this._fromSet);

  /// A list of up to this many entries (spellings included) keeps the strict
  /// sentence «the products of this offer are: [...]». Longer lists keep the
  /// open one («covers N products, such as: ...»): in the TAG-256 test the
  /// strict sentence made the reading leave out 32 of 45 lines that are not in
  /// the offer, and the rep page and the re-count need those lines.
  static const int strictSentenceLimit = 120;

  /// The open sentence writes every name up to this many products; above it
  /// only the first [examples].
  static const int fullListLimit = 300;
  static const int examples = 40;

  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);

  /// The rule's names with the barcode on the same line (trimmed, the barcode
  /// may be blank), or null when the two lists do not line up and no name can
  /// be tied to a barcode.
  static List<({String name, String barcode})>? pairs(PromotionalRuleItem r) {
    final names = r.selectedProductNames;
    final barcodes = r.selectedBarcodes;
    if (names.length != barcodes.length || names.any((n) => n.trim().isEmpty)) return null;
    return [for (var i = 0; i < names.length; i++) (name: names[i].trim(), barcode: barcodes[i].trim())];
  }

  /// [requiredProducts] comes from the page and already holds the rule names,
  /// so spellings are taken out of it as well.
  factory ReadingProductNames.of(
    Iterable<String> requiredProducts,
    Iterable<PromotionalRuleItem> rules,
  ) {
    final all = <String>{...requiredProducts};
    final keep = <String>{};
    final spellings = <String>{};
    var fromSet = false;
    for (final r in rules) {
      final setNames = r.productSet?.readingNames ?? const <String>[];
      if (r.isSetBacked && setNames.isNotEmpty) {
        fromSet = true;
        all
          ..addAll(setNames)
          ..addAll(r.productSet!.brandHints);
        keep.addAll(setNames);
        spellings.addAll(r.productSet!.brandHints);
        continue;
      }
      // TAG-101: a set-backed rule (50k products) gives the prompt its brand
      // words only, never the product list.
      final names = [
        for (final n in r.isSetBacked ? r.productSet!.brandHints : r.selectedProductNames)
          if (n.trim().isNotEmpty) n.trim(),
      ];
      all.addAll(names);
      final brands = [
        for (final b in r.requiredBrands)
          if (b.trim().isNotEmpty) b.trim(),
      ];
      all.addAll(brands);
      keep.addAll(brands);
      final paired = r.isSetBacked ? null : pairs(r);
      // Names and barcodes that do not line up can't be paired: all are kept.
      if (paired == null || paired.any((p) => p.barcode.isEmpty)) {
        keep.addAll(names);
        continue;
      }
      final named = <String>{};
      for (final p in paired) {
        // An entry with no letter («15225») is a misread price, not a name.
        if (_letter.hasMatch(p.name) && named.add(p.barcode)) {
          keep.add(p.name);
        } else {
          spellings.add(p.name);
        }
      }
    }
    spellings.removeAll(keep);
    final forReading = [
      for (final n in all)
        if (!spellings.contains(n.trim())) n,
    ];
    final list = all.toList();
    return ReadingProductNames._(list, forReading.isEmpty ? list : forReading, fromSet);
  }

  bool get _strict => !_fromSet && all.length <= strictSentenceLimit;

  /// Names written in the instructions, saved on the receipt.
  int get sentCount =>
      _strict || forReading.length <= fullListLimit ? forReading.length : examples;

  /// [requiredProducts] without the extra spellings, for a campaign prompt
  /// that uses {REQUIRED_PRODUCTS}.
  List<String> withoutSpellings(Iterable<String> requiredProducts) {
    final seen = forReading.toSet();
    return [
      for (final n in requiredProducts)
        if (seen.contains(n)) n,
    ];
  }

  /// The instruction line about the offer's products.
  String condition(String targetCompany) {
    if (forReading.isEmpty) {
      return 'ابحث عن كافة الأصناف المشتراة، وقم بتصفيتها لتحديد المنتجات التابعة لشركة "$targetCompany" فقط وجمع أسعارها.';
    }
    if (_strict) {
      return 'تنبيه خاص بالمنتجات المشروطة بالعرض: المنتجات المشمولة في هذا العرض هي: [${forReading.join("، ")}]. يجب أن تحتوي الفاتورة على واحد أو أكثر من هذه المنتجات المحددة، ويتم احتساب إجمالي (targetCompanyTotal) بناءً على أسعار منتجات شركة "$targetCompany" المشمولة بالعرض.';
    }
    return 'تنبيه خاص بالمنتجات المشروطة بالعرض: العرض يشمل ${forReading.length} صنفاً معتمداً لشركة "$targetCompany" (مثل: ${forReading.take(sentCount).join("، ")}... إلخ). ابحث عن كافة أصناف وعلامات شركة "$targetCompany" بالفاتورة واحسب إجمالي (targetCompanyTotal) بناءً على المنتجات التابعة للشركة.';
  }
}
