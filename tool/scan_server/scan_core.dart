/// The scan rules as the server calls them: JSON in, JSON out (TAG-273).
/// The same function runs natively in test/tag273_scan_server_parity_test.dart
/// and, compiled, in functions/test/tag273_scan_server_parity.test.js.
library;

import 'dart:convert';

import 'package:al_mraay/core/scan/product_set_membership.dart';
import 'package:al_mraay/core/scan/promotional_rule_matcher.dart';
import 'package:al_mraay/core/scan/receipt_lines.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/promotional_rule.dart';

Map<String, dynamic> _map(Object? v) => Map<String, dynamic>.from(v as Map);
List<Object?> _list(Object? v) => (v as List?) ?? const [];

/// `{rules, lines, catalog?, companyTotal?, allowMultipleChances, spendLadderMode}`
/// to `{eligible, units, value, rules, lines}`, or `{error}`. Set-backed rules
/// are refused for now: their members need a loader on the server (step 2).
Future<String> judgeReceipt(String input) async {
  final c = _map(jsonDecode(input));
  final rules = [for (final r in _list(c['rules'])) PromotionalRuleItem.fromMap(_map(r))];
  if (ProductSetRules.needsMembers(rules)) {
    return jsonEncode({'error': 'product_set_unavailable'});
  }
  var lines = [for (final l in _list(c['lines'])) ExtractedProductItem.fromJson(_map(l))];
  final catalog = [
    for (final p in _list(c['catalog']).map(_map))
      CatalogProductRef(name: '${p['name'] ?? ''}', barcode: '${p['barcode'] ?? ''}'),
  ];
  if (catalog.isNotEmpty) {
    lines = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, rules: rules, catalog: catalog);
  }
  final matches = PromotionalRuleMatcher.matchAllWithMultipliers(
    extractedProducts: lines,
    promotionalRules: rules,
    allowCampaignMultipliers: c['allowMultipleChances'] == true,
    capSpendToAiTotal: false,
    spendLadderMode: normalizeSpendLadderMode(c['spendLadderMode']),
  );
  return jsonEncode({
    'eligible': matches.isNotEmpty,
    'units': matches.fold<int>(0, (s, m) => s + m.multiplier),
    'value': PromotionalRuleMatcher.matchedValue(matches),
    'rules': [for (final m in matches) {'id': m.rule.id, 'times': m.multiplier}],
    'lines': [for (final l in lines) l.toJson()],
  });
}
