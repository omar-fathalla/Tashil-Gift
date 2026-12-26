// TAG-202 (AIR-101): receipt 118/4/248 («مهرجان السعاده», 26/12/2026) had
// «هو هوز كينج غير مغ». The campaign lists «هوهوز كينج غير مغطى شوكولاته», but
// the till split the first word and cut the last one to two letters, so the
// line got no barcode and a qualifying receipt was refused.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogProductRef _p(String name, String barcode) => CatalogProductRef(name: name, barcode: barcode);

const _line = 'هو هوز كينج غير مغ';
final _hohos = _p('هوهوز كينج غير مغطى شوكولاته', '6223000556498');
final _catalog = [
  _hohos,
  _p('هوهوز ميكس شيكولاته', '6223000556504'),
  _p('توينكز شكولاتة سوبر 10ج', '6223000557013'),
];

List<String> _pick(String line, {List<CatalogProductRef>? catalog, bool extended = true}) =>
    CatalogBarcodeFill.candidates(line, catalog ?? _catalog, extended: extended, includeNoBarcode: true);

bool _matches(String line, [String? name]) => CatalogBarcodeFill.splitWordWithCut(line, name ?? _hohos.name);

void main() {
  group('accepted', () {
    test('the receipt line names the product', () => expect(_pick(_line), ['6223000556498']));

    test('the short part may come second, or the split may be in the middle', () {
      expect(_pick('هوهو ز كينج غير مغ'), ['6223000556498']);
      expect(_pick('هوهوز كي نج غير مغ'), ['6223000556498']);
    });

    test('a product with no barcode', () {
      expect(_pick(_line, catalog: [_p(_hohos.name, '')]), ['name:${_hohos.name}']);
    });

    test('two catalog rows with the same barcode are one candidate', () {
      expect(_pick(_line, catalog: [_hohos, _p('هوهوز كينج غير مغطى', '6223000556498')]), ['6223000556498']);
    });
  });

  group('refused', () {
    test('another product of the brand, or another cut', () {
      expect(_pick('هو هوز كيك غير مغ'), isEmpty);
      expect(_pick('هو هوز كينج غير بر'), isEmpty);
    });

    test('a one-letter cut', () {
      expect(_matches('هو هوز كينج شوكولاته م'), isFalse);
      expect(_matches('هو هوز كينج شوكولاته مغ'), isTrue);
    });

    test('a line shorter than the till cut after the join', () {
      // «هوهوز كينج غير مغ» is exactly 17; «توداي كيك ما» is 12.
      expect('هوهوز كينج غير مغ'.length, kTruncatedLineMinLength);
      expect(_matches('هو هوز كينج مغ'), isFalse);
      expect(_matches('تود اى كيك ما', 'توداى كيك مانجو'), isFalse);
      // 17 only with the space the till added: 16 after the join.
      expect('هو هوز كيك غير مغ'.length, kTruncatedLineMinLength);
      expect(_matches('هو هوز كيك غير مغ', 'هوهوز كيك غير مغطى'), isFalse);
    });

    test('any other letter slip', () {
      expect(_matches('هو هوز كنج غير مغ'), isFalse);
      expect(_matches('هو هوس كينج غير مغ'), isFalse);
    });

    test('two splits, a split of two long parts, or a digit in the split', () {
      expect(_matches('هو هوز كي نج غير مغ'), isFalse);
      expect(_matches('شوكو لاته كينج غير مغ'), isFalse);
      expect(_matches('هوهوز 10 جم كينج غير مغ', 'هوهوز 10جم كينج غير مغطى'), isFalse);
    });

    test('the cut word is never part of the join', () {
      expect(_matches('هوهوز كينج غير مغ طى'), isFalse);
    });

    test('two products: two barcodes, or a barcode and a no-barcode one', () {
      expect(_pick(_line, catalog: [_hohos, _p('هوهوز كينج غير مغلف', '6223000556511')]), isEmpty);
      expect(_pick(_line, catalog: [_hohos, _p('هوهوز كينج غير مغلف', '')]), isEmpty);
    });
  });

  group('only for a line that names nothing otherwise', () {
    test('a line with candidates by the older rules keeps exactly those', () {
      final other = _p('هو هوز كينج غير مغلف', '6223000556528');
      expect(_matches(_line), isTrue);
      expect(_pick(_line, catalog: [_hohos, other]), ['6223000556528']);
    });

    test('off unless extended is asked (digit fix, target-company check)', () {
      expect(_pick(_line, extended: false), isEmpty);
      expect(CatalogBarcodeFill.nameMatches(_line, _hohos.name, extended: true), isFalse);
    });
  });

  group('fillMissingBarcodes', () {
    PromotionalRuleItem rule(List<CatalogProductRef> items) => PromotionalRuleItem(
      id: 'rule_2',
      ruleTitle: 'اشتري ب 350',
      triggerProduct: 'أصناف',
      conditionType: 'by_spend',
      minSpend: 350,
      matchBrandWords: false,
      selectedProductNames: [for (final c in items) c.name],
      selectedBarcodes: [for (final c in items) c.barcode],
      rewardValue: 'هدية',
    );
    Future<ExtractedProductItem> fill(List<CatalogProductRef> listed, List<CatalogProductRef> catalog) async =>
        (await PromotionalRuleMatcher.fillMissingBarcodes(
          products: [ExtractedProductItem(name: _line, price: 110, quantity: 30, isTargetCompany: true)],
          rules: [rule(listed)],
          catalog: catalog,
        )).single;

    test('the line gets the listed barcode', () async {
      final line = await fill(_catalog, _catalog);
      expect(line.barcode, '6223000556498');
      expect(line.barcodeSource, kBarcodeSourceCatalogFill);
      expect(line.name, _line);
    });

    test('a product that is in the catalog but not in the campaign is not counted', () async {
      expect((await fill([_catalog[1]], _catalog)).barcode, isEmpty);
    });

    // TAG-204 (AIR-103): this rule still names neither, but the close guess that
    // runs after it does when both are in the same rules.
    test('two products: a close guess, only when both are in the same rule', () async {
      final two = [_hohos, _p('هوهوز كينج غير مغلف', '6223000556511')];
      expect((await fill(two, two)).barcodeSource, kBarcodeSourceCatalogGuess);
      expect((await fill([_hohos], two)).barcode, isEmpty);
    });
  });
}
