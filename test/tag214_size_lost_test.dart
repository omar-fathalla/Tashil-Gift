// TAG-214 (AIR-108): «بابلى شوكولاتة 12» + 110.00 is the 120 g bag, not in
// «مهرجان السعاده». When the reading drops the size, «بابلى شوكولاتة» must not
// count as the listed 156 g bag; other lines that lost their size still count.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _bubbly156 = CatalogProductRef(name: 'سي دي ام شوكولاتة اكياس بابلى 156جم', barcode: '7622202296147');
const _bubbly120 = CatalogProductRef(name: 'بابلى شوكولاتة 120 جرام', barcode: '7622202296999');
const _listed = [
  _bubbly156,
  CatalogProductRef(name: 'سي دي ام شوكولاتة اكياس فليك 145جم- حجم جديد', barcode: '7622202296550'),
  CatalogProductRef(name: 'سنيكرز منتشيرز 150جم', barcode: '5000159558914'),
  CatalogProductRef(name: 'مارس مينتشرز 150جم', barcode: '5000159558556'),
  CatalogProductRef(name: 'توينكز شكولاتة سوبر 10ج', barcode: '6223000557013'),
  CatalogProductRef(name: 'هوهوز كينج غير مغطى شوكولاته', barcode: '6223000550000'),
];

PromotionalRuleItem _rule(List<CatalogProductRef> items) => PromotionalRuleItem(
      id: 'rule_2',
      ruleTitle: 'اشتري ب 345',
      triggerProduct: 'أصناف',
      conditionType: 'by_spend',
      minSpend: 345,
      matchBrandWords: false,
      selectedProductNames: [for (final c in items) c.name],
      selectedBarcodes: [for (final c in items) c.barcode],
      rewardValue: 'هدية',
    );

Future<String> _fill(
  String name, {
  double price = 110,
  String barcode = '',
  List<CatalogProductRef> listed = _listed,
  List<CatalogProductRef>? catalog,
}) async =>
    (await PromotionalRuleMatcher.fillMissingBarcodes(
      products: [
        ExtractedProductItem(name: name, price: price, quantity: 1, isTargetCompany: true, barcode: barcode),
      ],
      rules: [_rule(listed)],
      catalog: catalog ?? listed,
    )).single.barcode;

void main() {
  test('193/1/212: the bubbly line that lost its size names no product', () async {
    for (final name in ['بابلى شوكولاتة', 'بابلي شوكولاته', 'بابلى شيكولاتة', 'با بلى شوكولاتة', 'بابلى شوكو']) {
      // Whatever the price: it never chooses the product.
      for (final price in [110.0, 199.0]) {
        expect(await _fill(name, price: price), '', reason: '$name @ $price');
      }
    }
  });

  test('the size was read as the barcode with the price: still refused', () async {
    expect(await _fill('بابلى شوكولاتة', barcode: '12110.00'), '12110.00');
    expect(await _fill('بابلى شوكولاتة', barcode: '110.00'), '110.00');
  });

  test('the 156 g bag still counts', () async {
    final code = _bubbly156.barcode;
    expect(await _fill('سي دي ام شوكولاتة اكياس بابلى 156جم'), code);
    expect(await _fill('سي دي ام بابلى'), code);
    expect(await _fill('بابلى شوكولاتة 156'), code);
    // Printed barcode.
    expect(await _fill('بابلى شوكولاتة', barcode: code), code);
    // Two listed bags, same rule: as before.
    expect(await _fill('سي دي ام شوكولاتة'), isNotEmpty);
  });

  test('a line that lost its size but names its brand still counts', () async {
    expect(await _fill('سنيكرز منتشيرز'), '5000159558914');
    expect(await _fill('سنيكر منتشيرز'), '5000159558914');
    expect(await _fill('مارس مينتشرز'), '5000159558556');
  });

  test('225/7/211: a brand spelled further off, matched by the close guess, still counts', () async {
    const wheat = CatalogProductRef(name: 'مكفتيز مينى بسكويت قمح 60جم', barcode: '6222024104876');
    const listed = [..._listed, wheat];
    expect(CatalogBarcodeFill.sameFirstWord('ماكفيتيز بسكويت', wheat.name), isFalse);
    expect(await _fill('ماكفيتيز بسكويت', price: 72, listed: listed), wheat.barcode);
    expect(await _fill('بابلى شوكولاتة', listed: listed), '');
  });

  test('a line that only lost its brand still counts', () async {
    expect(await _fill('شوكولاتة سوبر'), '6223000557013');
    expect(await _fill('شوكولاته سوبر'), '6223000557013');
  });

  test('where the 120 g bag is listed too the line counts as before', () async {
    expect(await _fill('بابلى شوكولاتة', listed: const [_bubbly156, _bubbly120]), isNotEmpty);
    // Only the 156 g one is listed: two rules, unclear, as before.
    expect(
      await _fill('بابلى شوكولاتة', listed: const [_bubbly156], catalog: const [_bubbly156, _bubbly120]),
      '',
    );
  });

  test('sizeLostAndBrandMissing', () {
    bool lost(String line, [String name = 'سي دي ام شوكولاتة اكياس بابلى 156جم']) =>
        CatalogBarcodeFill.sizeLostAndBrandMissing(line, name);
    expect(lost('بابلى شوكولاتة'), isTrue);
    expect(lost('بابلى شوكولاتة ١٢'), isFalse);
    expect(lost('سي دي ام شوكو'), isFalse);
    // The till had no room left for a size.
    expect(lost('بابلى شوكولاتة سادة'), isFalse);
    // A product with no size in its name.
    expect(lost('كينج هوهو', 'هوهوز كينج غير مغطى شوكولاته'), isFalse);
  });
}
