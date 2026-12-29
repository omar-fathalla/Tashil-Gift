import '../../../core/services/ai_receipt_service.dart';
import '../../admin/domain/event_model.dart';

/// Where the scan is now (TAG-282). [webText] is the web link's own line; the
/// app shows its short one, `AppStrings.repScanStep`.
enum RepScanStep {
  prepare(0, '1/3 جاري معايرة الصورة وضبط التباين محلياً...'),
  read(1, '2/3 جاري قراءة وتدقيق الفاتورة بالذكاء الاصطناعي...'),
  prices(1, '2/3 جاري مراجعة أسعار منتجات العرض...'),
  readAgain(1, '2/3 جاري مراجعة الفاتورة مرة تانية للتأكد...'),
  savePhoto(2, '2/3 جاري حفظ صورة الفاتورة في التخزين السحابي...'),
  gift(2, '3/3 جاري حفظ المعاملة وتجهيز الجائزة...');

  const RepScanStep(this.stage, this.webText);

  /// The app's three stages: 0 prepare, 1 read, 2 gift.
  final int stage;
  final String webText;
}

/// The names of the lines that counted, for the app's scan card (TAG-282).
/// Shown only; nothing is decided from it. One name per item, in the
/// receipt's order.
List<String> countedItemNames(
  List<ExtractedProductItem> products,
  List<List<PromotionalRuleItem>> ruleGroups,
) {
  final names = <String>{};
  for (final p in products) {
    if (!ruleGroups.any((rules) => PromotionalRuleMatcher.acceptedByAnyRule(p, rules))) continue;
    final name = shortItemName(p.name);
    if (name.isNotEmpty) names.add(name);
  }
  return names.toList();
}

/// A line that matched the catalog carries both names, the printed one then
/// the catalog's (`catalogEnrichedName`). When both start with the same two
/// words, only the catalog's is kept.
String shortItemName(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  for (var i = 2; i + 1 < words.length; i++) {
    if (words[i] == words[0] && words[i + 1] == words[1]) return words.sublist(i).join(' ');
  }
  return words.join(' ');
}
