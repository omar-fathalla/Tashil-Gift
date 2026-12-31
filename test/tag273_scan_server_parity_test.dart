// TAG-273: what the server will run, natively. The compiled twin is
// functions/test/tag273_scan_server_parity.test.js, on the same fixtures.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/product_set_membership.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/scan_server/scan_core.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync()) as Map<String, dynamic>;

Future<Map<String, dynamic>> _judge(Map<String, dynamic> input) async =>
    jsonDecode(await judgeReceipt(jsonEncode(input))) as Map<String, dynamic>;

void main() {
  for (final c in (_fixture('eligibility_parity.json')['cases'] as List).cast<Map<String, dynamic>>()) {
    test('decision: ${c['name']}', () async {
      final event = c['event'] as Map<String, dynamic>;
      final expected = c['expected'] as Map<String, dynamic>;
      final r = await _judge({
        'rules': event['promotionalRules'],
        'lines': c['receipt'],
        'allowMultipleChances': event['allowMultipleChances'],
        'spendLadderMode': event['spendLadderMode'],
      });
      expect(r['eligible'], expected['eligible']);
      if (expected['units'] != null) expect(r['units'], expected['units']);
      if (expected['pageValue'] != null) expect(r['value'], expected['pageValue']);
    });
  }

  final fill = _fixture('barcode_fill_parity.json');
  final catalog = (fill['catalog'] as List).cast<Map<String, dynamic>>();
  final rule = {
    'id': 'rule_1',
    'ruleTitle': 'rule_1',
    'triggerProduct': 'list',
    'conditionType': 'by_spend',
    'minSpend': 10,
    'minQuantity': 1,
    'selectedBarcodes': [for (final p in catalog) p['barcode']],
    'selectedProductNames': [for (final p in catalog) p['name']],
    'matchBrandWords': false,
    'rewardType': 'voucher',
    'rewardValue': '50',
  };
  for (final c in (fill['cases'] as List).cast<Map<String, dynamic>>()) {
    final read = c['line'] as Map<String, dynamic>;
    test('fill ${c['air']}: ${read['name']}', () async {
      final r = await _judge({
        'rules': [rule],
        'catalog': catalog,
        'lines': [
          {...read, 'quantity': 1, 'isTargetCompany': true},
        ],
      });
      final line = (r['lines'] as List).single as Map<String, dynamic>;
      expect({
        'barcode': line['barcode'] ?? '',
        'source': line['barcodeSource'] ?? '',
        'name': line['name'],
        'barcodeRead': line['barcodeRead'] ?? '',
        'nameRead': line['nameRead'] ?? '',
      }, {
        'name': read['name'],
        'barcodeRead': '',
        'nameRead': '',
        ...c['expect'] as Map<String, dynamic>,
      });
    });
  }

  for (final c in (_fixture('receipt_reading_parity.json')['cases'] as List).cast<Map<String, dynamic>>()) {
    test('reading: ${c['name']}', () async {
      expect(sha256.convert(utf8.encode(buildInstructions(jsonEncode(c)))).toString(), c['promptSha256'],
          reason: 'the text given to the reading changed');
      final got = jsonDecode(await judgeReading(jsonEncode(c))) as Map<String, dynamic>;
      final expected = c['expected'] as Map<String, dynamic>;
      expect({for (final k in expected.keys) k: got[k]}, expected);
      expect(got['readingRepair'], expected['readingRepair'], reason: 'TAG-313: only a broken answer is marked');
    });
  }

  test('the app still asks the callable for the members of a large rule', () async {
    // No Firebase app in a unit test, so the callable itself fails; the
    // server's loader would throw ProductSetUnavailableException instead.
    await expectLater(
      () => ProductSetMembership.loader('e1', const []),
      throwsA(isNot(isA<ProductSetUnavailableException>())),
    );
  });
}
