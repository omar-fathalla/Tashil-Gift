import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:al_mraay/core/scan/product_set_membership.dart';
import 'package:al_mraay/core/scan/receipt_lines.dart';
import 'package:al_mraay/core/scan/scan_offer.dart';
import 'package:al_mraay/core/services/server_receipt_scan.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/promotional_rule.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-273, step 3: the app's side of the scan on the server.
void main() {
  final cases = ((jsonDecode(File('test/fixtures/receipt_reading_parity.json').readAsStringSync())
          as Map)['cases'] as List)
      .cast<Map<String, dynamic>>();
  final accepted = cases.first['expected'] as Map<String, dynamic>;

  group('the answer', () {
    for (final c in cases) {
      test('is taken as the server judged it: ${c['name']}', () {
        final sent = AiReceiptAnalysisResult.exact(c['expected'] as Map<String, dynamic>).toJson();
        final got = AiReceiptAnalysisResult.exact(jsonDecode(jsonEncode(sent)) as Map<String, dynamic>).toJson();
        expect(got, sent);
        final expected = c['expected'] as Map<String, dynamic>;
        expect({for (final k in expected.keys) k: sent[k]}, expected);
      });
    }

    test('an empty line keeps what the server put on it', () {
      final line = {
        'name': 'صنف', 'price': 33.33, 'quantity': 3, 'isTargetCompany': true, 'barcode': '6221000000014',
        'originalPrice': 40.0, 'discountAmount': 6.67, 'discountPercent': 16.7, 'totalPrice': 99.99,
        'isUnitNormalized': true, 'barcodeSource': 'catalog_name_fill', 'barcodeRead': '9160', 'nameRead': 'صن',
      };
      expect(ExtractedProductItem.exact(line).toJson(), line);
    });
  });

  test('a campaign document means the same to the server and to the app', () {
    final start = DateTime(2026, 12, 1), end = DateTime(2026, 12, 31);
    final docs = <Map<String, dynamic>>[
      {},
      {
        'targetCompany': 'شركة', 'minimumSpend': 350, 'requiredProducts': ['أ', 'ب'], 'customPrompt': 'نص',
        'promotionalRules': [
          {'id': 'r1', 'ruleTitle': 'r1', 'conditionType': 'by_spend', 'minSpend': 350, 'selectedBarcodes': ['1'], 'selectedProductNames': ['أ']},
        ],
        'retailChainName': 'فتح الله', 'branchIds': ['b1', 'b1', ' ', 'b2'], 'branchNames': ['سموحة', '', 'ميامي'],
        'isAllBranches': false, 'allowMultipleChances': true, 'multiplierBasis': 'spend', 'maxChancesPerReceipt': 3,
        'spendLadderMode': 'consuming', 'allowComplementaryReceipts': true,
      },
    ];
    for (final doc in docs) {
      final app = EventModel.fromFirestoreMap('e1', {
        ...doc,
        'startDate': Timestamp.fromDate(start),
        'endDate': Timestamp.fromDate(end),
      });
      final server = ScanOfferDoc('e1', {
        ...jsonDecode(jsonEncode(doc)) as Map<String, dynamic>,
        'startDate': start.millisecondsSinceEpoch,
        'endDate': end.millisecondsSinceEpoch,
      });
      Map<String, Object?> seen(ScanOffer o) => {
            'id': o.id, 'company': o.targetCompany, 'min': o.minimumSpend, 'products': o.requiredProducts,
            'prompt': o.customPrompt, 'start': o.startDate, 'end': o.endDate, 'chain': o.retailChainName,
            'ids': o.branchIds, 'names': o.branchNames, 'all': o.isAllBranches, 'multi': o.allowMultipleChances,
            'basis': o.multiplierBasis, 'max': o.maxChancesPerReceipt, 'ladder': o.spendLadderMode,
            'complementary': o.allowComplementaryReceipts, 'rules': [for (final r in o.promotionalRules) r.toMap()],
          };
      expect(seen(server), seen(app));
    }
  });

  group('the call', () {
    late List<Map<String, dynamic>> calls;
    ServerReceiptScan server(
      FutureOr<Map<String, dynamic>> Function(Map<String, dynamic> data) answer, {
      DateTime Function() now = DateTime.now,
    }) {
      calls = [];
      return ServerReceiptScan(now: now, call: (data, timeout) async {
        calls.add(data);
        return answer(data);
      });
    }

    Future<ServerScanAnswer?> scanNow(ServerReceiptScan s) => s.scan(
          eventIds: ['e1'],
          primaryId: 'e1',
          isMulti: false,
          photos: () async => [('image/jpeg', Uint8List.fromList([1, 2, 3]))],
        );
    // As on the page: the question comes first, with the page or the camera.
    Future<ServerScanAnswer?> scan(ServerReceiptScan s) async {
      await s.ask(['e1']);
      return scanNow(s);
    }
    final answer = {'on': true, 'scanId': 's1', 'result': accepted, 'members': {}, 'catalog_load': {'status': 'ok'}};
    bool asksStatus(Map<String, dynamic> d) => d['mode'] == 'status';
    FirebaseFunctionsException failed(String code) => FirebaseFunctionsException(message: code, code: code);

    test('off: the phone scans, and no photo is sent', () async {
      final s = server((_) => {'on': false});
      expect(await scan(s), isNull);
      expect(await scan(s), isNull);
      expect(calls, hasLength(1), reason: 'asked once, then remembered');
    });

    test('on: the answer, with the photo and one scan id', () async {
      final s = server((d) => asksStatus(d) ? {'on': true} : answer);
      final got = await scan(s);
      expect(got!.scanId, 's1');
      expect(got.scan.result.receiptNumber, accepted['receiptNumber']);
      expect(calls.last['images'], [{'mimeType': 'image/jpeg', 'data': 'AQID'}]);
      expect(calls.last['scanId'], hasLength(36));
    });

    test('switched off between the two calls: the phone scans', () async {
      final s = server((d) => {'on': asksStatus(d)});
      expect(await scan(s), isNull);
      expect(await scan(s), isNull);
      expect(calls.where((c) => !asksStatus(c)), hasLength(1));
    });

    test('a question that failed is asked again', () async {
      var down = true;
      final s = server((d) => down ? throw failed('unavailable') : asksStatus(d) ? {'on': true} : answer);
      expect(await scan(s), isNull);
      down = false;
      expect(await scan(s), isNotNull);
    });

    test('a lost answer is asked for once more with the same scan id', () async {
      var lost = true;
      final s = server((d) {
        if (asksStatus(d)) return {'on': true};
        if (lost) {
          lost = false;
          throw failed('internal');
        }
        return answer;
      });
      expect(await scan(s), isNotNull);
      final ids = [for (final c in calls) if (!asksStatus(c)) c['scanId']];
      expect(ids, hasLength(2));
      expect(ids.toSet(), hasLength(1));
    });

    test('a server that keeps failing leaves the scan to the phone', () async {
      final s = server((d) => asksStatus(d) ? {'on': true} : throw failed('internal'));
      expect(await scan(s), isNull);
      expect(calls, hasLength(3));
      final refused = server((d) => asksStatus(d) ? {'on': true} : throw failed('resource-exhausted'));
      expect(await scan(refused), isNull);
      expect(calls, hasLength(2), reason: 'no second try for a refusal');
    });

    test('the scan never waits for the question', () async {
      final asked = Completer<Map<String, dynamic>>();
      final s = server((d) => asksStatus(d) ? asked.future : answer);
      expect(await scanNow(s), isNull, reason: 'no answer yet: the phone scans');
      asked.complete({'on': true});
      await s.ask(['e1']);
      await Future<void>.delayed(Duration.zero);
      expect(await scanNow(s), isNotNull);
      expect(calls.where(asksStatus), hasLength(1));
    });

    test('an old answer is used at once and asked again in the background', () async {
      var on = true;
      var now = DateTime(2026, 12, 31, 10);
      final s = server((d) => asksStatus(d) ? {'on': on} : answer, now: () => now);
      await s.ask(['e1']);
      on = false;
      now = now.add(const Duration(minutes: 6));
      expect(await scanNow(s), isNotNull);
      await Future<void>.delayed(Duration.zero);
      expect(await scanNow(s), isNull);
      expect(calls.where(asksStatus), hasLength(2));
    });
  });

  test('members the server sent are not asked for again, unless the campaign was saved since', () async {
    PromotionalRuleItem rule(String version) => PromotionalRuleItem.fromMap({
          'id': 'r1', 'ruleTitle': 'r1', 'conditionType': 'by_spend', 'minSpend': 10,
          'productSetVersion': version, 'productSetCount': 900, 'productSetHash': 'h',
        }, eventId: 'e-remember');
    final lines = [ExtractedProductItem(name: 'صنف', price: 1, quantity: 1, isTargetCompany: true, barcode: '6221000000014')];
    var asked = 0;
    final before = ProductSetRules.loader;
    ProductSetRules.loader = (_, _) async {
      asked++;
      return const {};
    };
    addTearDown(() => ProductSetRules.loader = before);
    ProductSetRules.remember('e-remember', [rule('v1')], lines, {
      'r1': {'productSetVersion': 'v1', 'selectedBarcodes': ['6221000000014'], 'selectedProductNames': <String>[]},
    });
    final got = await ProductSetRules.hydrate([rule('v1')], lines);
    expect(got.single.selectedBarcodes, ['6221000000014']);
    expect(asked, 0);
    await ProductSetRules.hydrate([rule('v2')], lines);
    expect(asked, 1);
  });
}
