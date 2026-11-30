// TAG-101: product-set rules on the client. The summary round-trips, toMap
// never writes the lists of a product-set rule, hydration uses only the
// server's line memberships, and the readers that count or group the whole
// list read the summary (never "whole company" when no line matched).
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/product_set_hydration.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

PromotionalRuleItem setRule({int barcodes = 3000, int listed = 3000}) => PromotionalRuleItem.fromMap({
      'id': 'r1',
      'ruleTitle': 'شراء 200 من يونيليفر',
      'triggerProduct': 'يونيليفر',
      'conditionType': 'by_spend',
      'minSpend': 200,
      'rewardValue': '50',
      'productSetVersion': 'pstest00000001',
      'productSetCount': barcodes + 10,
      'productSetBarcodeCount': barcodes,
      'productSetNameCount': 10,
      'productSetListedCount': listed,
      'productSetHash': 'abc',
      'productSetDigest': 'def',
      'productSetCoveredBrandTokens': ['دوف'],
      'productSetBrandHints': ['دوف', 'ريكسونا'],
      'productSetMentions': {'rollOn': true, 'spray': false},
      'hasItemScope': true,
    });

ExtractedProductItem line(String name, String barcode) =>
    ExtractedProductItem(name: name, price: 100, quantity: 1, isTargetCompany: true, barcode: barcode);

void main() {
  test('summary round-trips and the lists are never written for a product-set rule', () {
    final r = setRule().copyWith(selectedBarcodes: ['1'], selectedProductNames: ['x']);
    final map = r.toMap();
    expect(map.containsKey('selectedBarcodes'), isFalse);
    expect(map.containsKey('selectedProductNames'), isFalse);
    final back = PromotionalRuleItem.fromMap(map);
    expect(back.isProductSetBacked, isTrue);
    expect(back.productSetBrandHints, ['دوف', 'ريكسونا']);
    expect(back.productSetMentions['rollOn'], isTrue);
    expect(back.scopeBarcodeCount, 3000);
    expect(back.scopeListedCount, 3000);
    expect(back.hasListedItems, isTrue);
    expect(back.promptProductTerms, ['دوف', 'ريكسونا']);
  });

  test('inline rules are unchanged (zero diff)', () {
    final inline = PromotionalRuleItem.fromMap({'id': 'i', 'ruleTitle': 't', 'triggerProduct': 'x', 'rewardValue': '1', 'selectedBarcodes': ['1', '2']});
    expect(inline.isProductSetBacked, isFalse);
    expect(inline.toMap()['selectedBarcodes'], ['1', '2']);
    expect(inline.toMap().containsKey('productSetVersion'), isFalse);
    expect(inline.scopeBarcodeCount, 2);
  });

  test('hydration: only the server memberships, with the line\'s own barcode / name', () {
    final lines = [line('شامبو', '622115500001'), line('دوف صابون', ''), line('برّه', '111')];
    final hydrated = ProductSetHydration.hydrate([setRule()], lines, {
      'lines': [
        {'index': 0, 'rules': [{'ruleId': 'r1', 'barcode': true, 'name': false}]},
        {'index': 1, 'rules': [{'ruleId': 'r1', 'barcode': false, 'name': true}]},
        {'index': 9, 'rules': [{'ruleId': 'r1', 'barcode': true, 'name': true}]},
      ],
    });
    expect(hydrated.single.selectedBarcodes, ['622115500001']);
    expect(hydrated.single.selectedProductNames, ['دوف صابون']);
    expect(hydrated.single.productSetHydrated, isTrue);
    expect(hydrated.single.scopeBarcodeCount, 3000, reason: 'counts keep coming from the summary');
  });

  test('a product-set rule with no matched line never reads as company-wide by lack of scope', () {
    final empty = ProductSetHydration.hydrate([setRule()], [line('برّه', '111')], {'lines': []}).single;
    expect(empty.hasListedItems, isTrue);
    expect(PromotionalRuleMatcher.isBarcodeScopedSpendRule(empty), isFalse, reason: 'company-wide by its title (يونيليفر)');
    expect(PromotionalRuleMatcher.isBroadCompanyWideSpendRule(empty), isTrue);
    expect(PromotionalRuleMatcher.isBroadCompanyWideSpendRule(setRule(listed: 5)), isFalse);
    // The line's barcode is outside the set: no company bypass for it.
    expect(PromotionalRuleMatcher.companySpendBypassAllowed(line('برّه', '111'), empty), isFalse);
  });

  test('every request carries the productSets capability', () {
    expect(ProductSetHydration.clientCapabilities, {'productSets': 1});
    final req = ProductSetHydration.buildRequest('e1', [line(' a ', ' 12 ')]);
    expect(req['lines'], [{'name': ' a ', 'barcode': '12'}]);
  });
}
