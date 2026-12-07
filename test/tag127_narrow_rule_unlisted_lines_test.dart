// TAG-127: Unilever receipts got fewer vouchers than the ladder pays. rule_1
// («300 -> 50 from the following items only», its own 250 barcodes) took a
// line that is on no rule list (an item missing from the lists, a 14-digit
// carton barcode) through its brand words (شامبو، صابون) before the
// 200 / 400 / 700 ladder could count it. The TAG-85 guard only protects lines
// the ladder *lists*, and the TAG-102 best-value check only ran for listed
// lines.
//
// Now the page also prices the receipt with the narrow offer kept to its own
// list for lines a company-wide spend rule accepts, and without the narrow
// offers that hold such lines, and keeps the way that pays the customer most.
//
// Rules: the real Unilever rules of test/fixtures/tag85_unilever_rule_scope.json.
// Receipts: the lines of 255/15/418/031226 (773 EGP) and 28/28/418/051226
// (1,110 EGP), with no customer data.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

final Map<String, dynamic> fx = jsonDecode(
  File('test/fixtures/tag85_unilever_rule_scope.json').readAsStringSync(),
) as Map<String, dynamic>;

List<PromotionalRuleItem> unileverRules() => [
      for (final raw in (fx['rules'] as List))
        PromotionalRuleItem.fromMap({
          ...Map<String, dynamic>.from(raw as Map),
          if (raw['selectedBarcodes'] == r'$ladder') 'selectedBarcodes': fx['ladderBarcodes'],
        }),
    ];

ExtractedProductItem line(String name, String barcode, double price,
        {int qty = 1, bool target = true}) =>
    ExtractedProductItem(
      name: name,
      barcode: barcode,
      quantity: qty,
      price: price,
      isTargetCompany: target,
    );

List<MatchedPromotionalRuleResult> match(
  List<ExtractedProductItem> products,
  List<PromotionalRuleItem> rules, {
  int maxUnits = 12,
}) =>
    PromotionalRuleMatcher.matchAllWithMultipliers(
      result: AiReceiptAnalysisResult(
        isValid: true,
        receiptNumber: 'tag127',
        targetCompanyTotal:
            products.where((p) => p.isTargetCompany).fold<double>(0, (s, p) => s + p.actualLineSpend),
        receiptDate: '2026-12-03',
        extractedProducts: products,
        message: '',
      ),
      promotionalRules: rules,
      allowCampaignMultipliers: true,
      maxUnitsPerReceipt: maxUnits,
      spendLadderMode: 'exclusive',
    );

Map<String, int> unitsByRule(List<MatchedPromotionalRuleResult> m) =>
    {for (final r in m) r.rule.id: r.multiplier};

int vouchers(List<MatchedPromotionalRuleResult> m) => PromotionalRuleMatcher.matchedValue(m).round();

// 255/15/418/031226: the first two lines are on the ladder list, the third
// (Sunsilk shampoo + conditioner 2-on-2) is on no list and no catalog.
List<ExtractedProductItem> receipt773() => [
      line('دوف شامبو 400 مل', '6221155607584', 139),
      line('صانسيلك شامبو 600 مل', '6221155612175', 295),
      line('صانسيلك شامبو 350 + بلسم 350 عرض 2 اون 2', '6221155611604', 339),
    ];

// 28/28/418/051226: one carton line, 14-digit barcode on no list.
List<ExtractedProductItem> receipt1110() => [
      line('صابون كلاسيكية 110 جرام كرتونة × 48', '06221155215987', 1110),
    ];

void main() {
  final rules = unileverRules();
  final r1 = rules.firstWhere((r) => r.id == 'rule_1');
  final ladder = (fx['ladderBarcodes'] as List).cast<String>().toSet();

  group('fixture shape', () {
    test('rule_1 is a narrow listed offer, the ladder is company-wide', () {
      expect(PromotionalRuleMatcher.isNarrowListedSpendRule(r1), isTrue);
      for (final id in ['rule_2', 'rule_3', 'rule_4']) {
        final r = rules.firstWhere((x) => x.id == id);
        expect(PromotionalRuleMatcher.isNarrowListedSpendRule(r), isFalse, reason: id);
        expect(PromotionalRuleMatcher.isCompanyWideSpendRule(r), isTrue, reason: id);
      }
    });
    test('the unlisted lines are on no rule list', () {
      for (final l in [receipt773().last, receipt1110().single]) {
        expect(r1.selectedBarcodes.contains(l.barcode), isFalse);
        expect(ladder.contains(l.barcode), isFalse);
        expect(ladder.contains(l.barcode.replaceFirst(RegExp('^0'), '')), isFalse);
      }
    });
  });

  group('the two receipts', () {
    test('773 EGP: 200 (rule_4), not 50 + 100', () {
      final m = match(receipt773(), rules);
      expect(unitsByRule(m), {'rule_4': 1});
      expect(vouchers(m), 200);
    });
    test('1,110 EGP carton: 200 + 100, not 3 x 50', () {
      final m = match(receipt1110(), rules);
      expect(unitsByRule(m), {'rule_4': 1, 'rule_3': 1});
      expect(vouchers(m), 300);
    });
    test('without the unlisted line, 773 keeps its old ladder answer', () {
      final m = match(receipt773().take(2).toList(), rules);
      expect(unitsByRule(m), {'rule_3': 1});
      expect(vouchers(m), 100);
    });
  });

  group('the customer never gets less', () {
    final a = r1.selectedBarcodes[0];
    final b = r1.selectedBarcodes[1];

    test('lines only on the rule_1 list stay with rule_1', () {
      final m = match([line('اكس اسبراي', a, 160), line('لوكس شاور جيل', b, 160)], rules);
      expect(unitsByRule(m), {'rule_1': 1});
      expect(vouchers(m), 50);
    });

    test('mixed: 250 of rule_1 items + 60 of an unlisted shampoo still pays 50', () {
      final m = match([
        line('اكس اسبراي', a, 125),
        line('لوكس شاور جيل', b, 125),
        line('صانسيلك شامبو 350 + بلسم 350 عرض 2 اون 2', '6221155611604', 60),
      ], rules);
      expect(vouchers(m), greaterThanOrEqualTo(50), reason: unitsByRule(m).toString());
    });

    test('rule_1 items + unlisted line: each priced where it pays most', () {
      // 320 of rule_1 items -> rule_1 1 x 50; the unlisted 450 -> rule_3 100.
      final m = match([
        line('اكس اسبراي', a, 160),
        line('لوكس شاور جيل', b, 160),
        line('صانسيلك شامبو 350 + بلسم 350 عرض 2 اون 2', '6221155611604', 450),
      ], rules);
      expect(vouchers(m), greaterThanOrEqualTo(150), reason: unitsByRule(m).toString());
    });
  });

  group('review follow-ups', () {
    test('a line with no barcode but the full name of a rule_1 item stays with rule_1', () {
      // The fixture keeps barcodes only; give rule_1 two catalog names.
      const names = ['اكس اسبراي دارك تمبتيشن 150 مل', 'لوكس شاور جيل سوفت روز 500 مل'];
      final named = [
        for (final r in rules)
          r.id == 'rule_1'
              ? PromotionalRuleItem.fromMap({...r.toMap(), 'selectedProductNames': names})
              : r,
      ];
      final m = match([line(names[0], '', 160), line(names[1], '', 160)], named);
      expect(unitsByRule(m), {'rule_1': 1});
    });

    test('a competitor line with a ladder brand word is not accepted (server pool is company lines)', () {
      final l = line('شامبو منافس 400 مل', '', 400, target: false);
      expect(PromotionalRuleMatcher.linesAcceptedByGeneralSpendRule([l], rules), isEmpty);
      expect(
        vouchers(match([...receipt1110(), l], rules)),
        vouchers(match(receipt1110(), rules)),
      );
    });

    test('tie: when the extra ways pay the same, the first way is kept', () {
      // 320 of an unlisted shampoo: rule_1 1 x 50 or the 200 tier 1 x 50.
      final m = match([line('صانسيلك شامبو 350 + بلسم 350 عرض 2 اون 2', '6221155611604', 320)], rules);
      expect(vouchers(m), 50);
      expect(unitsByRule(m), {'rule_1': 1});
    });

    test('the cap is applied before the ways are compared', () {
      // Cap 2 on 1,110: the ladder (200 + 100) keeps both units; rule_1 x3
      // would be trimmed to 100. The capped ladder wins.
      final m = match(receipt1110(), rules, maxUnits: 2);
      expect(vouchers(m), 300);
    });

    test('1,110 carton inside a scan memo gives the same answer', () async {
      final outside = vouchers(match(receipt1110(), rules));
      final inside = await PromotionalMatchScope.run(() async {
        final first = vouchers(match(receipt1110(), rules));
        expect(vouchers(match(receipt1110(), rules)), first);
        return first;
      });
      expect(inside, outside);
      expect(inside, 300);
    });
  });

  group('what a company-wide rule accepts (no company bypass)', () {
    test('an unlisted line with a ladder brand word is accepted', () {
      final keys = PromotionalRuleMatcher.linesAcceptedByGeneralSpendRule(receipt1110(), rules);
      expect(keys, {PromotionalRuleMatcher.generalLineKey(receipt1110().single)});
    });
    test('a company line with no barcode and no brand word is not', () {
      final l = line('منتج جديد 120 جم', '', 400);
      expect(PromotionalRuleMatcher.linesAcceptedByGeneralSpendRule([l], rules), isEmpty);
    });
    test('a campaign with no narrow listed offer prices nothing extra', () {
      final ladderOnly = rules.where((r) => r.id != 'rule_1').toList();
      expect(PromotionalRuleMatcher.linesAcceptedByGeneralSpendRule(receipt1110(), ladderOnly), isEmpty);
    });
    test('rule_1 holds the carton line outside its list', () {
      final lines = receipt1110();
      final keys = PromotionalRuleMatcher.linesAcceptedByGeneralSpendRule(lines, rules);
      expect(PromotionalRuleMatcher.narrowRulesHoldingGeneralLines(lines, rules, keys), {'rule_1'});
    });
  });

  test('same answer inside a scan memo (guarded pricing has its own key)', () async {
    final outside = vouchers(match(receipt773(), rules));
    final inside = await PromotionalMatchScope.run(() async {
      final first = vouchers(match(receipt773(), rules));
      final second = vouchers(match(receipt773(), rules));
      expect(second, first);
      return first;
    });
    expect(inside, outside);
  });

  test('consuming ladders are unchanged (no extra pricing)', () {
    final m = PromotionalRuleMatcher.matchAllWithMultipliers(
      extractedProducts: receipt1110(),
      promotionalRules: rules,
      allowCampaignMultipliers: true,
      capSpendToAiTotal: false,
      spendLadderMode: 'consuming',
    );
    final before = unitsByRule(m);
    // The consuming path never enters the TAG-102 / TAG-127 comparison.
    expect(before.containsKey('rule_1'), isTrue, reason: before.toString());
  });
}
