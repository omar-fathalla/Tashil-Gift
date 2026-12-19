// TAG-157: the receipt page gets the catalog products a receipt's lines can
// name from the server (resolveReceiptCatalog) instead of reading the whole
// company catalog. The app's fill rules then run on that short list with the
// whole catalog's vocabulary and give the same barcode.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/core/services/server_receipt_catalog.dart';

const _whole = [
  ['جوي فادج البندق 6ق', '6221000000011'],
  ['لواكر جاردينا بسكويت ويفر بالبندق 125جم', '6221000000028'],
  ['جوي بسكويت فانيليا', '6221000000097'],
  ['مكفتيز دايجستف', '6221000000103'],
  ['بيبسي 1 لتر', '6221000000073'],
];

void main() {
  test('price check: only target priced lines go to the server, flags come back', () async {
    Map<String, dynamic>? sent;
    final catalog = ServerReceiptCatalog(
      call: (data) async {
        sent = data;
        return {
          'flags': [
            {'index': 0, 'name': 'دوف شامبو', 'price': 40, 'ref': 150, 'by': 'name'},
          ],
        };
      },
    );
    final flags = await catalog.priceFlags('e1', [
      ExtractedProductItem(name: 'دوف شامبو', price: 40, quantity: 1, isTargetCompany: true),
      ExtractedProductItem(name: 'بيبسي', price: 20, quantity: 1, isTargetCompany: false),
      ExtractedProductItem(name: 'كنور', price: 0, quantity: 1, isTargetCompany: true),
    ]);
    expect(sent!['mode'], 'prices');
    expect((sent!['lines'] as List).length, 1);
    expect(flags!.single.referencePrice, 150);
    expect(flags.single.matchedBy, 'name');

    var calls = 0;
    final none = ServerReceiptCatalog(call: (data) async {
      calls++;
      return {};
    });
    expect(await none.priceFlags('e1', [
      ExtractedProductItem(name: 'بيبسي', price: 20, quantity: 1, isTargetCompany: false),
    ]), isEmpty);
    expect(calls, 0);

    final down = ServerReceiptCatalog(
      call: (data) async => throw Exception('[firebase_functions/unavailable]'),
    );
    expect(await down.priceFlags('e1', [
      ExtractedProductItem(name: 'دوف شامبو', price: 40, quantity: 1, isTargetCompany: true),
    ]), isNull);
  });

  test('parses products, size and vocabulary', () async {
    final catalog = ServerReceiptCatalog(
      call: (data) async => {
        'count': 385,
        'version': '40@3',
        'items': [
          {'id': 'a1', 'productName': 'جوي فادج البندق 6ق', 'barcode': '6221000000011', 'referencePrice': 12.5},
        ],
        'vocabulary': {
          'brands': ['جوي', 'مكفتيز'],
          'common': ['بسكويت'],
        },
      },
    );
    final res = await catalog.forLines('e1', ServerReceiptCatalog.linesOf(const []));
    expect(res.status, 'ok');
    expect(res.count, 385);
    expect(res.refs.single.barcode, '6221000000011');
    expect(res.barcodeMap, {'جوي فادج البندق 6ق': '6221000000011'});
    expect(res.items.single.referencePrice, 12.5);
    expect(res.vocabulary.brands, {'جوي', 'مكفتيز'});
    expect(res.toDiagnostics()['source'], kCatalogSourceServer);
  });

  test('a slow call is tried again, a refused one is not', () async {
    var calls = 0;
    final slow = ServerReceiptCatalog(
      timeout: const Duration(milliseconds: 20),
      call: (data) {
        calls++;
        if (calls == 1) return Completer<Map<String, dynamic>>().future;
        return Future.value({'count': 1, 'items': const []});
      },
    );
    final ok = await slow.summary('e1');
    expect(ok.status, 'ok');
    expect(ok.attempts, 2);

    var refused = 0;
    final closed = ServerReceiptCatalog(call: (data) async {
      refused++;
      throw Exception('[firebase_functions/failed-precondition] الحملة غير نشطة حالياً.');
    });
    final res = await closed.summary('e2');
    expect(res.isOk, isFalse);
    expect(refused, 1);
  });

  test('the short list with the whole vocabulary gives the whole catalog answer', () {
    final whole = [for (final e in _whole) CatalogProductRef(name: e[0], barcode: e[1])];
    final vocab = CatalogVocabulary.of(whole.map((c) => c.name));
    // What the server returns for this line: the Joy products only.
    final short = whole.where((c) => c.name.startsWith('جوي')).toList();
    const line = 'مكفتيز بسكويت جوي فادج';
    final fromWhole = CatalogBarcodeFill.candidates(line, whole, vocabulary: vocab);
    final fromShort = CatalogBarcodeFill.candidates(
      line,
      short,
      vocabulary: CatalogVocabulary.fromSets(vocab.brands, vocab.common),
    );
    expect(fromWhole, ['6221000000011']);
    expect(fromShort, fromWhole);
    // Without the whole vocabulary «مكفتيز» is no brand and the line is missed.
    expect(CatalogBarcodeFill.candidates(line, short), isEmpty);
  });
}
