// TAG-160: «المبلغ المؤهل» for set-backed and «all company except» rules, and
// the company lines no rule counted in «التفاصيل».
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/product_set_membership.dart';
import 'package:al_mraay/core/utils/receipt_scan_checks.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

ExtractedProductItem line(String name, double price,
        {String bc = '', bool company = true}) =>
    ExtractedProductItem(
        name: name,
        price: price,
        quantity: 1,
        isTargetCompany: company,
        barcode: bc);

PromotionalRuleItem setBackedRule() => PromotionalRuleItem(
      id: 'rule_1',
      ruleTitle: 'عرض أديكو',
      triggerProduct: '',
      minQuantity: 1,
      conditionType: 'by_spend',
      minSpend: 340,
      discountTolerance: 10,
      matchMode: 'OR',
      matchBrandWords: false,
      rewardType: 'voucher',
      rewardValue: 'فاوتشر 50',
      rewardAmount: 50,
      productSet: const ProductSetSummary(
          version: 'v1', barcodeCount: 332, nameCount: 385, eventId: 'adeco'),
    );

// The real Stanley receipt (customer 245707): company 375, eligible 65.
final stanley = [
  line('فيبا 3 كجم 1 رواي', 37, bc: '6223000000011'),
  line('ديفا سائل الاستحم', 310),
  line('كلوريل 1 لتر', 28, bc: '6223000000028'),
  line('بيبسي 1 لتر', 20, company: false),
];

List<PromotionalRuleItem> hydrated() => ProductSetMembership.apply(
      [setBackedRule()],
      {
        ProductSetMembership.key('rule_1', 'v1'): const ProductSetMembers(
          barcodes: ['6223000000011', '6223000000028'],
          names: [],
        ),
      },
    );

void main() {
  group('set-backed rule (TAG-160)', () {
    test('after hydration: eligible 65, not the company total 375', () {
      expect(
          eligibleSpendAmount(products: stanley, rules: hydrated()), 65);
      expect(
          eligibleSpendAmountForCampaigns(
              products: stanley, ruleGroups: [hydrated()]),
          65);
    });

    test('before hydration the screen keeps no rules: no chip, no guess', () {
      expect(
          eligibleSpendAmountForCampaigns(
              products: stanley, ruleGroups: const []),
          isNull);
    });

    test('chips: 375/330 green but «المبلغ المؤهل 65/330» red', () {
      final eligible = eligibleSpendAmountForCampaigns(
          products: stanley, ruleGroups: [hydrated()]);
      final chips = spendCheckChips(
          companyTotal: 375,
          eligible: eligible,
          minimumSpend: 330,
          currency: 'ج.م');
      expect(chips.map((c) => c.labelAr), ['الحد الأدنى', 'المبلغ المؤهل']);
      expect(chips[0].met, isTrue);
      expect(chips[0].value, '375/330 ج.م');
      expect(chips[1].met, isFalse);
      expect(chips[1].value, '65/330 ج.م');
      expect(chips.every((c) => c.met), isFalse,
          reason: 'never an all-green rejection');
    });

    test('chips follow the country currency and use English digits', () {
      final chips = spendCheckChips(
          companyTotal: 375.5, eligible: 65, minimumSpend: 330, currency: 'SAR');
      expect(chips[0].value, '375.5/330 SAR');
      expect(chips[1].value, '65/330 SAR');
    });

    test('unmatched lines: only the company line no rule counts', () {
      final lines = unmatchedCompanyLines(
          products: stanley, ruleGroups: [hydrated()]);
      expect(lines.map((p) => p.name), ['ديفا سائل الاستحم']);
      final reasons =
          unmatchedLineReasons(lines, isArabic: true, currency: 'ج.م');
      expect(reasons.single, contains('«ديفا سائل الاستحم» 310 ج.م'));
      final en = unmatchedLineReasons(lines, isArabic: false, currency: 'EGP');
      expect(en.single, startsWith('"ديفا سائل الاستحم" 310 EGP'));
    });

    test('the main reason stays first and visible in the first 5 rows', () {
      final main = ['شروط العرض غير مكتملة', 'سبب 2', 'سبب 3', 'سبب 4', 'سبب 5'];
      final many = [
        for (var i = 0; i < 6; i++) line('صنف $i', 10.0 + i),
      ];
      final unmatched =
          unmatchedLineReasons(many, isArabic: true, currency: 'ج.م');
      expect(unmatched, hasLength(3), reason: '2 lines + one summary row');
      expect(unmatched.last, contains('وكمان 4'));
      final rows = withUnmatchedReasons(main, unmatched);
      expect(rows.first, main.first);
      expect(rows.take(5).toList().sublist(1, 4), unmatched);
    });

    test('no spend rule: no unmatched lines', () {
      expect(
          unmatchedCompanyLines(products: stanley, ruleGroups: const []),
          isEmpty);
    });
  });

  group('«all company except» rule (TAG-128)', () {
    final special = PromotionalRuleItem(
      id: 'axe',
      ruleTitle: 'عرض أكس',
      triggerProduct: '',
      minQuantity: 1,
      conditionType: 'by_spend',
      minSpend: 200,
      matchMode: 'OR',
      matchBrandWords: false,
      selectedBarcodes: const ['111'],
      selectedProductNames: const ['اكس سبراي'],
      rewardType: 'voucher',
      rewardValue: '50',
      rewardAmount: 50,
    );
    final ladder = PromotionalRuleItem(
      id: 'ladder',
      ruleTitle: 'كل الشركة ما عدا أكس',
      triggerProduct: '',
      minQuantity: 1,
      conditionType: 'by_spend',
      minSpend: 300,
      matchMode: 'OR',
      matchBrandWords: false,
      rewardType: 'voucher',
      rewardValue: '50',
      rewardAmount: 50,
      productScope: const ProductScope(
          excludeRuleIds: ['axe'], brandWords: ['يونيليفر']),
    );

    test('counts the company lines outside the excluded rule (not 0)', () {
      final lines = [
        line('دوف شامبو', 120),
        line('كنور مكعبات', 80),
        line('اكس سبراي', 150, bc: '111'),
      ];
      // ladder = 200 (dove + knorr), special = 150 (axe): best = 200.
      expect(eligibleSpendAmount(products: lines, rules: [special, ladder]),
          200);
      expect(
          isEligibleSpendLine(lines[0], ladder, [special, ladder]), isTrue);
      expect(
          isEligibleSpendLine(lines[2], ladder, [special, ladder]), isFalse);
      expect(
          unmatchedCompanyLines(
              products: lines, ruleGroups: [[special, ladder]]),
          isEmpty);
    });

    test('each campaign keeps its own excluded rule ids', () {
      final lines = [line('دوف شامبو', 120)];
      // Grouped: the ladder finds «axe» in its own campaign -> 120.
      expect(
          eligibleSpendAmountForCampaigns(
              products: lines,
              ruleGroups: [
                [special, ladder]
              ]),
          120);
      // A ladder whose excluded rule is in another campaign fails closed.
      expect(
          eligibleSpendAmountForCampaigns(
              products: lines,
              ruleGroups: [
                [ladder],
                [special]
              ]),
          0);
    });
  });
}
