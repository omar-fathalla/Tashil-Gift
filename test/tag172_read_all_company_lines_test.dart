// TAG-172 (AIR-99): the reading lists every sponsor line, in the campaign or
// not, so the refusal can show what did not count; what counts stays the same.
import 'dart:io';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/utils/receipt_scan_checks.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

ExtractedProductItem line(String name, double price, String bc) =>
    ExtractedProductItem(
        name: name, price: price, quantity: 1, isTargetCompany: true, barcode: bc);

final rule = PromotionalRuleItem(
  id: 'r',
  ruleTitle: 'r',
  triggerProduct: '',
  minQuantity: 1,
  conditionType: 'by_spend',
  minSpend: 350,
  discountTolerance: 5,
  matchMode: 'OR',
  matchBrandWords: false,
  requiredBrands: const [],
  selectedBarcodes: const ['6224010205901'],
  selectedProductNames: const ['سويتو بسكويت كاكاو'],
  rewardType: 'voucher',
  rewardValue: '50',
  rewardAmount: 50,
);

double eligible(List<ExtractedProductItem> products) =>
    eligibleSpendAmount(products: products, rules: [rule])!;

void main() {
  final listed = line('سويتو بسكويت كاكاو', 212, '6224010205901');
  final unlisted = [
    line('سويتو ويفر بندق', 200, '6224010205659'),
    line('سويتو كيك فانيليا', 90, '6224010205666'),
  ];

  test('reading the unlisted sponsor lines does not change what counts', () {
    expect(eligible([listed]), 212);
    expect(eligible([listed, ...unlisted]), 212);
    for (final products in [
      [listed],
      [listed, ...unlisted],
    ]) {
      expect(
          PromotionalRuleMatcher.matchAllWithMultipliers(
              extractedProducts: products, promotionalRules: [rule]),
          isEmpty,
          reason: '212 is under 345 with or without the unlisted lines');
    }
  });

  test('a company total over the limit does not replace the eligible amount', () {
    // 212 eligible + 290 unlisted: the reading's total is 502, over 350.
    final result = AiReceiptAnalysisResult.fromJson({
      'isValid': true,
      'targetCompanyTotal': 502.0,
      'extractedProducts': [
        for (final p in [listed, ...unlisted])
          {
            'name': p.name,
            'price': p.price,
            'quantity': 1,
            'isTargetCompany': true,
            'barcode': p.barcode,
          },
      ],
    });
    expect(result.targetCompanyTotal, 502);
    expect(result.extractedProducts.length, 3);
    expect(
        PromotionalRuleMatcher.matchAllWithMultipliers(
            result: result, promotionalRules: [rule]),
        isEmpty);
  });

  test('a receipt that reaches the limit is still accepted', () {
    final reached = line('سويتو بسكويت كاكاو', 350, '6224010205901');
    expect(
        PromotionalRuleMatcher.matchAllWithMultipliers(
            extractedProducts: [reached, ...unlisted],
            promotionalRules: [rule]),
        isNotEmpty);
  });

  test('the unlisted lines are the ones the refusal shows', () {
    final shown = UncountedItems.of(
        products: [listed, ...unlisted], ruleGroups: [[rule]], catalogFailed: false);
    expect([for (final i in shown!.items) i.name],
        ['سويتو ويفر بندق', 'سويتو كيك فانيليا']);
  });

  test('no reading instruction limits the lines to the promotion', () {
    final src =
        File('lib/core/services/ai_receipt_service.dart').readAsStringSync();
    for (final old in [
      'الراعية المشروطة',
      r'شركة "$targetCompany" المشروطة',
      'المؤهلة من كلا البونين',
      'المؤهلة المشروطة',
      'الإجمالي المؤهل للحملة',
      'promoted products found',
    ]) {
      expect(src.contains(old), isFalse, reason: old);
    }
    // Both system instructions and both prompts; both response schemas.
    expect(r'$kAllCompanyLinesRuleAr'.allMatches(src).length, 4);
    expect(RegExp(r'description:\s+kAllCompanyLinesSchemaEn')
        .allMatches(src).length, 2);
    // The total is every company product, as both schemas say.
    expect(
        RegExp(r"'The total sum in EGP(/AED)? of ONLY the target company products found on the receipt\.'")
            .allMatches(src).length,
        2);
    // Other companies' lines stay out of the reading (AIR-35).
    expect(kAllCompanyLinesRuleAr, contains('وتجاوز أسطر الشركات الأخرى'));
    expect(kAllCompanyLinesSchemaEn, contains('Skip products of other companies'));
  });
}
