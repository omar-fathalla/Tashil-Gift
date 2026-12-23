// TAG-171: a barcode read with one digit too many is not trusted; the line
// goes by its name.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _barName = 'سويس فرو بار شيكولاته';
const _bar = '6224010205901';
const _premiumName = 'سويس فيرو بريميم';
const _premium = '6224010205659';

PromotionalRuleItem _rule(List<String> names, List<String> barcodes) => PromotionalRuleItem.fromMap({
      'id': 'r1',
      'conditionType': 'by_spend',
      'minSpend': 350,
      'selectedProductNames': names,
      'selectedBarcodes': barcodes,
      'matchBrandWords': false,
    });

ExtractedProductItem _line(String name, String barcode) =>
    ExtractedProductItem(name: name, price: 400, quantity: 1, isTargetCompany: true, barcode: barcode);

void main() {
  final rule = _rule([_barName, _premiumName], [_bar, _premium]);
  const catalog = [
    CatalogProductRef(name: _barName, barcode: _bar),
    CatalogProductRef(name: _premiumName, barcode: _premium),
  ];

  Future<ExtractedProductItem> fill(
    String name,
    String barcode, {
    List<CatalogProductRef> from = catalog,
    PromotionalRuleItem? forRule,
  }) async =>
      (await PromotionalRuleMatcher.fillMissingBarcodes(
        products: [_line(name, barcode)],
        catalog: from,
        rules: [forRule ?? rule],
      ))
          .single;

  test('one digit too many at the start, in the middle or at the end is corrected by the name', () async {
    for (final printed in ['96224010205901', '62240107205901', '62240102059013']) {
      expect(CatalogBarcodeFill.oneExtraDigitOf(printed, _bar), isTrue, reason: printed);
      expect(CatalogBarcodeFill.hasValidCheckDigit(printed), isFalse, reason: printed);
      // The full name, a word cut by the till, and the last word cut off.
      for (final name in [_barName, 'سويس فرو بار شيكو', 'سويس فرو بار']) {
        final out = await fill(name, printed);
        expect(out.barcode, _bar, reason: '$printed $name');
        expect(out.barcodeRead, printed);
        expect(out.barcodeSource, kBarcodeSourceCatalogDigitFix);
        expect(out.name, name);
        expect(PromotionalRuleMatcher.listedItemMatch(out, rule), isTrue);
      }
    }
  });

  test('the name of another item is not corrected and does not count', () async {
    for (final name in ['كيت كات شانكي 40جم', _premiumName]) {
      final out = await fill(name, '62240102059013');
      expect(out.barcode, '62240102059013', reason: name);
    }
    expect(PromotionalRuleMatcher.listedItemMatch(await fill('كيت كات شانكي 40جم', '62240102059013'), rule), isFalse);
  });

  test('receipt 8102: the item outside the campaign is not taken for the campaign item', () async {
    const inCampaign = 'صنف العرض الاول 100جم';
    const outside = 'صنف الرف التاني 200جم';
    final r = _rule([inCampaign], ['6229916800002']);
    for (final from in [
      const [CatalogProductRef(name: inCampaign, barcode: '6229916800002')],
      const [
        CatalogProductRef(name: inCampaign, barcode: '6229916800002'),
        CatalogProductRef(name: outside, barcode: '6229916800021'),
      ],
    ]) {
      final out = await fill(outside, '62299168000021', from: from, forRule: r);
      expect(PromotionalRuleMatcher.listedItemMatch(out, r), isFalse);
    }
    expect(PromotionalRuleMatcher.listedItemMatch(_line(inCampaign, '62299168000021'), r), isTrue);
  });

  test('a name of two products is not corrected', () async {
    const more = [
      ...catalog,
      CatalogProductRef(name: 'سويس فرو بار بندق', barcode: '6224010205918'),
    ];
    final r = _rule([_barName, 'سويس فرو بار بندق'], [_bar, '6224010205918']);
    expect((await fill('سويس فرو بار', '62240102059013', from: more, forRule: r)).barcode, '62240102059013');
  });

  test('a valid 14-digit code, letters, and two digits too many stay as read', () async {
    final valid = [
      for (int d = 0; d <= 9; d++)
        if (CatalogBarcodeFill.hasValidCheckDigit('$_bar$d')) '$_bar$d',
    ].single;
    expect(CatalogBarcodeFill.oneExtraDigitOf(valid, _bar), isTrue);
    for (final printed in [valid, '6224010205901A', '622401020590133', '62240102059']) {
      expect((await fill('سويس فرو بار شيكو', printed)).barcode, printed, reason: printed);
    }
  });

  test('the catalog name is added for the same code or its 12/13 variant only', () {
    const map = {_barName: _bar, 'صنف قصير': '622401', _premiumName: '622401020565'};
    expect(PromotionalRuleMatcher.catalogNameOfBarcode(_bar, map), _barName);
    expect(PromotionalRuleMatcher.catalogNameOfBarcode(_premium, map), _premiumName);
    expect(PromotionalRuleMatcher.catalogNameOfBarcode('${_bar}3', map), isNull);
    expect(PromotionalRuleMatcher.catalogNameOfBarcode('6224019999999', map), isNull);
    expect(PromotionalRuleMatcher.catalogNameOfBarcode('0$_bar', map), _barName);
    expect(PromotionalRuleMatcher.catalogNameOfBarcode('1$_bar', map), isNull);
    expect(PromotionalRuleMatcher.catalogNameOfBarcode('0$_bar', {_barName: '0$_bar'}), _barName);
  });
}
