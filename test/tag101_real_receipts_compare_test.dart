// TAG-101: page comparison on a real sample (see
// tool/dev/tag101_real_receipts_compare.js). Skipped unless
// TAG101_REAL_CASES points at a cases file. Prints, per receipt, the page
// match with inline lists vs with the members a set-backed rule gets, and
// the server verdict, and writes a summary next to the cases file.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/product_set_membership.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _listFields = ['selectedBarcodes', 'selectedProductNames', 'selectedProductIds'];

void main() {
  final path = Platform.environment['TAG101_REAL_CASES'] ?? '';
  test('real receipts: page inline vs set-backed', () {
    final data = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    final lists = (data['lists'] as List).map((l) => (l as List).map((e) => e.toString()).toList()).toList();
    Map<String, dynamic> expand(Map<String, dynamic> rule) {
      final o = Map<String, dynamic>.from(rule);
      for (final f in _listFields) {
        final v = o[f];
        if (v is String && v.startsWith('@')) o[f] = lists[int.parse(v.substring(1))];
      }
      return o;
    }

    final inlineMaps = (data['inlineRules'] as List).map((r) => expand(Map<String, dynamic>.from(r as Map))).toList();
    final inline = inlineMaps.map(PromotionalRuleItem.fromMap).toList();
    final rows = <Map<String, dynamic>>[];
    var same = 0;
    for (final c in (data['cases'] as List).cast<Map<String, dynamic>>()) {
      final summaries = Map<String, dynamic>.from(c['summaries'] as Map);
      final stored = inlineMaps.map((m) {
        final s = summaries[m['id']];
        if (s == null) return PromotionalRuleItem.fromMap(m, eventId: 'e');
        final x = Map<String, dynamic>.from(m)..removeWhere((k, _) => _listFields.contains(k));
        x.addAll(Map<String, dynamic>.from(s as Map));
        return PromotionalRuleItem.fromMap(x, eventId: 'e');
      }).toList();
      final members = <String, ProductSetMembers>{
        for (final e in Map<String, dynamic>.from(c['members'] as Map).entries)
          ProductSetMembership.key(e.key, summaries[e.key]['productSetVersion'] as String): ProductSetMembers(
            barcodes: ((e.value as Map)['selectedBarcodes'] as List).map((x) => x.toString()).toList(),
            names: ((e.value as Map)['selectedProductNames'] as List).map((x) => x.toString()).toList(),
          ),
      };
      final hydrated = ProductSetMembership.apply(stored, members);
      final lines = (c['receipt'] as List).cast<Map<String, dynamic>>().map((l) => ExtractedProductItem(
            name: l['name'] as String,
            price: (l['price'] as num).toDouble(),
            quantity: (l['quantity'] as num).toInt(),
            isTargetCompany: l['isTargetCompany'] as bool,
            barcode: l['barcode'] as String,
          )).toList();
      String outcome(List<PromotionalRuleItem> rules) {
        final m = PromotionalRuleMatcher.matchAllWithMultipliers(
          extractedProducts: lines,
          promotionalRules: rules,
          allowCampaignMultipliers: c['allowMultipleChances'] == true,
          capSpendToAiTotal: false,
          spendLadderMode: c['spendLadderMode'] as String,
        );
        return (m.map((x) => '${x.rule.id}x${x.multiplier}').toList()..sort()).join(',');
      }

      final before = outcome(inline);
      final after = outcome(hydrated);
      if (before == after) same++;
      rows.add({'id': c['name'], 'pageInline': before, 'pageSetBacked': after, 'server': c['server'], 'stored': c['stored']});
    }
    final report = {
      'receipts': rows.length,
      'pageSame': same,
      'pageDiffs': rows.where((r) => r['pageInline'] != r['pageSetBacked']).toList(),
      'rows': rows,
    };
    File('$path.page_report.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(report));
    // ignore: avoid_print
    print('TAG101 page: ${rows.length} receipts, $same same, ${rows.length - same} different -> $path.page_report.json');
  }, skip: path.isEmpty || !File(path).existsSync() ? 'TAG101_REAL_CASES not set' : false);
}
