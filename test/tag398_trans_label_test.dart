// TAG-398: "Trans:203" is the number 203. Same cases as
// functions/test/tag398_trans_label.test.js.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/receipt_deduplication_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the shared list of numbers', () {
    final cases = (jsonDecode(File('test/fixtures/receipt_number_labels.json').readAsStringSync())
        as Map<String, dynamic>)['cases'] as List;
    expect(cases.length, greaterThan(10));
    for (final c in cases) {
      expect(ReceiptDeduplicationHelper.normalizeReceiptNumber(c['raw'] as String), c['clean'], reason: '${c['raw']}');
    }
  });

  test('a reading with the label is kept as the number alone', () {
    String read(String number) =>
        AiReceiptAnalysisResult.fromJson({'receiptNumber': number}).receiptNumber;
    expect(read('Trans:203'), '203');
    expect(read('64/6/241/250926 + Trans: 109'), '64/6/241/250926 + 109');
    expect(
      ReceiptDeduplicationHelper.getDeterministicDocId(campaignId: 'E', receiptNumber: 'Trans:203'),
      'rcpt_E_203',
    );
  });
}
