// TAG-137: catalog enrichment by barcode must not store the name twice when
// the line already carries the catalog name, and must keep appending it
// otherwise (eligibility of lines with a short printed name unchanged).

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const catalog = 'شوكولاتة ديري ميلك 100 جم';

  test('a line printed with the catalog name keeps it once', () {
    expect(PromotionalRuleMatcher.catalogEnrichedName(catalog, catalog), catalog);
    // Spacing, case and punctuation differences still count as the same name.
    expect(
      PromotionalRuleMatcher.catalogEnrichedName('شوكولاتة  ديري-ميلك 100 جم', catalog),
      'شوكولاتة  ديري-ميلك 100 جم',
    );
  });

  test('a short printed name still gets the catalog name (TAG-126 case)', () {
    expect(
      PromotionalRuleMatcher.catalogEnrichedName('ديري ملك 100', catalog),
      'ديري ملك 100 $catalog',
    );
  });

  test('a catalog name that is only part of a word is still appended', () {
    expect(PromotionalRuleMatcher.catalogEnrichedName('اكسترا', 'اكس'), 'اكسترا اكس');
  });

  test('an empty catalog name changes nothing', () {
    expect(PromotionalRuleMatcher.catalogEnrichedName('صابون', '  '), 'صابون');
  });

  test('rule matching is the same for the doubled name and the single name', () {
    final rule = PromotionalRuleItem(
      id: 'rule_1',
      ruleTitle: 'شراء 1 ديري ميلك',
      triggerProduct: 'ديري ميلك',
      minQuantity: 1,
      rewardType: 'voucher',
      rewardValue: 'فواتشر 50',
      rewardAmount: 50.0,
    );
    ExtractedProductItem line(String name) => ExtractedProductItem(
          name: name,
          price: 60,
          quantity: 2,
          isTargetCompany: true,
          barcode: '6221155000017',
        );
    int units(String name) => PromotionalRuleMatcher.matchAllWithMultipliers(
          extractedProducts: [line(name)],
          promotionalRules: [rule],
          allowCampaignMultipliers: true,
        ).fold<int>(0, (s, r) => s + r.multiplier);

    final single = units(PromotionalRuleMatcher.catalogEnrichedName(catalog, catalog));
    expect(single, greaterThan(0));
    expect(single, units('$catalog $catalog'));
    // A short printed name with the catalog name appended still qualifies.
    expect(units(PromotionalRuleMatcher.catalogEnrichedName('ديري ملك', catalog)), single);
  });
}
