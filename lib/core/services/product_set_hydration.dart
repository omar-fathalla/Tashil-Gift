import 'package:cloud_functions/cloud_functions.dart';

import '../../features/admin/domain/event_model.dart';
import 'ai_receipt_service.dart' show ExtractedProductItem;

/// TAG-101: product-set rules on the client.
///
/// A product-set rule keeps only its summary on the campaign doc. Before
/// PromotionalRuleMatcher runs, the receipt page sends the receipt lines to
/// the `resolveReceiptProductSets` callable, which answers, for those lines
/// only, which product-set rules each line belongs to (by barcode or by
/// name). [hydrate] then puts the line's OWN barcode / name into the rule's
/// in-memory lists, so explicit membership is exactly the server's. Counts
/// and grouping read the summary (PromotionalRuleItem.scope*). This is for
/// display only: the claim recomputes everything on the server.
class ProductSetHydration {
  static const int capability = 1;

  /// Sent with decrementCampaignPrize / saveCampaignEdit / saveCampaignProductSet.
  static const Map<String, int> clientCapabilities = {'productSets': capability};

  static const String resolveCallable = 'resolveReceiptProductSets';
  static const int maxLines = 200;

  /// Every receipt is hydrated again (a rule hydrated for the previous
  /// receipt holds that receipt's lines).
  static bool needsHydration(List<PromotionalRuleItem> rules) => rules.any((r) => r.isProductSetBacked);

  /// Request body for [resolveCallable].
  static Map<String, dynamic> buildRequest(String eventId, List<ExtractedProductItem> lines) => {
        'eventId': eventId,
        'lines': [
          for (final l in lines.take(maxLines)) {'name': l.name, 'barcode': l.barcode.trim()},
        ],
      };

  /// Rules with each product-set rule's lists rebuilt from [response]
  /// (`{lines: [{index, rules: [{ruleId, barcode, name}]}]}`) for [lines].
  /// Inline rules are returned unchanged.
  static List<PromotionalRuleItem> hydrate(
    List<PromotionalRuleItem> rules,
    List<ExtractedProductItem> lines,
    Map<String, dynamic> response,
  ) {
    final barcodes = <String, Set<String>>{};
    final names = <String, Set<String>>{};
    final raw = response['lines'];
    if (raw is List) {
      for (final entry in raw.whereType<Map>()) {
        final index = (entry['index'] as num?)?.toInt() ?? -1;
        if (index < 0 || index >= lines.length) continue;
        final line = lines[index];
        for (final m in (entry['rules'] as List? ?? const []).whereType<Map>()) {
          final id = m['ruleId']?.toString() ?? '';
          if (id.isEmpty) continue;
          if (m['barcode'] == true && line.barcode.trim().isNotEmpty) {
            (barcodes[id] ??= <String>{}).add(line.barcode.trim());
          }
          if (m['name'] == true && line.name.trim().isNotEmpty) {
            (names[id] ??= <String>{}).add(line.name.trim());
          }
        }
      }
    }
    return [
      for (final r in rules)
        r.isProductSetBacked
            ? r.copyWith(
                selectedBarcodes: (barcodes[r.id] ?? const <String>{}).toList(),
                selectedProductNames: (names[r.id] ?? const <String>{}).toList(),
                selectedProductIds: const [],
                productSetHydrated: true,
              )
            : r,
    ];
  }

  /// Calls [resolveCallable] and hydrates. Throws when the server cannot
  /// answer: the page must not evaluate a product-set rule without it (no
  /// fallback to "whole company").
  static Future<List<PromotionalRuleItem>> resolve({
    required FirebaseFunctions functions,
    required String eventId,
    required List<PromotionalRuleItem> rules,
    required List<ExtractedProductItem> lines,
  }) async {
    if (!needsHydration(rules)) return rules;
    final res = await functions
        .httpsCallable(resolveCallable, options: HttpsCallableOptions(timeout: const Duration(seconds: 20)))
        .call<dynamic>(buildRequest(eventId, lines));
    final data = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : <String, dynamic>{};
    return hydrate(rules, lines, data);
  }
}
