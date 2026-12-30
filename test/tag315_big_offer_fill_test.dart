// TAG-315 (AIR-111): how many products the barcode fill may look up in a
// set-backed rule before it gives up for the whole receipt.
import 'package:al_mraay/core/scan/product_set_membership.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/core/services/server_receipt_catalog.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

String _barcode(int i) => '62210000${i.toString().padLeft(5, '0')}';

/// A word no other number has.
String _word(int i) {
  const letters = 'بتجدرسشكلمن';
  var out = '';
  for (var n = i + 11 * 11 * 11; n > 0; n ~/= 11) {
    out += letters[n % 11];
  }
  return '$outكو';
}

void main() {
  final rule = PromotionalRuleItem.fromMap({
    'id': 'big',
    'triggerProduct': '',
    'conditionType': 'by_spend',
    'minSpend': 345,
    'rewardType': 'game_spin',
    'matchBrandWords': false,
    'productSetVersion': 'ps1',
    'productSetCount': 8000,
    'productSetBarcodeCount': 4000,
    'productSetNameCount': 4000,
    'productSetHash': 'h',
  }, eventId: 'ev1');

  /// Lines that ask for exactly [count] products: each line and its one
  /// candidate, and one line with two when [count] is odd.
  Future<({int filled, int lines, int? asked})> fill(int count, {int? most, bool fails = false}) async {
    final n = count ~/ 2;
    final catalog = [
      for (var i = 0; i < n; i++) CatalogProductRef(name: 'لواكر ${_word(i)} سادة', barcode: _barcode(i)),
      if (count.isOdd) CatalogProductRef(name: 'لواكر ${_word(0)} بندق', barcode: _barcode(9999)),
    ];
    final lines = [
      for (var i = 0; i < n; i++)
        ExtractedProductItem(name: 'لواكر ${_word(i)}', price: 10, quantity: 1, isTargetCompany: true),
    ];
    int? asked;
    ProductSetRules.loader = (eventId, sent) async {
      asked = sent.length;
      if (fails) throw Exception('offline');
      return {
        ProductSetRules.key('big', 'ps1'): ProductSetMembers(
          barcodes: [for (final l in sent) if (l['barcode']!.isNotEmpty) l['barcode']!],
        ),
      };
    };
    final out = await PromotionalRuleMatcher.fillMissingBarcodes(
      products: lines,
      catalog: catalog,
      rules: [rule],
      vocabulary: CatalogVocabulary.empty,
      setLookupLines: most,
    );
    return (filled: out.where((l) => l.barcode.isNotEmpty).length, lines: n, asked: asked);
  }

  tearDown(() => ProductSetRules.lookupLines = null);

  test('as before without the switch: 80 are looked up, 81 stop the receipt', () async {
    for (final count in [79, 80]) {
      final r = await fill(count);
      expect((r.asked, r.filled), (count, r.lines), reason: '$count');
    }
    final over = await fill(81);
    expect((over.asked, over.filled), (null, 0));
  });

  test('with it: up to 320, and 321 stop the receipt', () async {
    for (final count in [82, 81, 319, 320]) {
      final r = await fill(count, most: 320);
      expect((r.asked, r.filled), (count, r.lines), reason: '$count');
    }
    final over = await fill(321, most: 320);
    expect((over.asked, over.filled), (null, 0));
  });

  test('a lookup that fails fills nothing', () async {
    expect((await fill(200, most: 320, fails: true)).filled, 0);
  });

  test('the server says how many, with every receipt\'s catalog', () async {
    Future<int> after(Map<String, dynamic>? answer) async {
      await ServerReceiptCatalog(
        call: (_) async => answer ?? (throw Exception('offline')),
        attempts: 1,
      ).forLines('ev1', const []);
      return ProductSetRules.lookupLines;
    }

    expect(await after({'count': 1, 'setLookupLines': 320}), 320);
    expect((await fill(200)).filled, 100);
    expect(await after({'count': 1}), 80);
    expect(await after({'count': 1, 'setLookupLines': 100000}), 320);
    expect(await after({'count': 1, 'setLookupLines': 5}), 80);
    expect(await after({'count': 1, 'setLookupLines': 320}), 320);
    expect(await after(null), 80);
  });
}
