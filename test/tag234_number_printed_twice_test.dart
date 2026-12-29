// TAG-234: a till printed 337/7/268/271226 at 01:11 and again at 21:58.
import 'package:al_mraay/core/services/accepted_receipt_core.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/receipt_deduplication_helper.dart';
import 'package:al_mraay/core/utils/receipt_print_time.dart';
import 'package:al_mraay/core/utils/superseded_refusals.dart';
import 'package:al_mraay/features/validation/presentation/widgets/repeated_number_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _number = '337/7/268/271226';
const _ownId = 'rcpt_E_337_7_268_271226_t2158';

AiReceiptAnalysisResult _read(Object? time) => AiReceiptAnalysisResult.fromJson({
  'isValid': true,
  'receiptNumber': _number,
  'targetCompanyTotal': 348.5,
  'receiptDate': '27/12/2026',
  'receiptTime': ?time,
  'message': '',
});

void main() {
  test('the printed time is a 24-hour HH:MM or nothing', () {
    for (final MapEntry(key: raw, value: want) in {
      '21:58': '21:58',
      '21:58:09': '21:58',
      '٢١:٥٨': '21:58',
      '1:11': '01:11',
      '09:58 PM': '21:58',
      '12:05 AM': '00:05',
      '12:05 pm': '12:05',
      '9:58 م': '21:58',
      '27/12/2026 21:58:09': '21:58',
      '24:00': '',
      '21:60': '',
      '2158': '',
      '': '',
      null: '',
    }.entries) {
      expect(printedReceiptTime(raw), want, reason: '$raw');
    }
  });

  test('the time read is kept, sent to the server and saved', () {
    final read = _read('21:58:09');
    expect(AiReceiptAnalysisResult.fromJson(read.toJson()).receiptTime, '21:58');
    expect(read.copyWith(message: 'x').receiptTime, '21:58');
    expect(ReceiptDeduplicationHelper.paperHints(read)['receiptTime'], '21:58');
    expect(_core(read)['receipt_time'], '21:58');
  });

  test('no clear time: nothing is sent or saved, as before', () {
    for (final read in [_read(null), _read('غير واضح')]) {
      expect(ReceiptDeduplicationHelper.paperHints(read).containsKey('receiptTime'), isFalse);
      expect(_core(read).containsKey('receipt_time'), isFalse);
    }
  });

  test("the server's document is used, for a new receipt and for one uploaded again", () {
    ReceiptDuplicateCheckResult parse(Object? data) =>
        ReceiptDeduplicationHelper.parseAnswer(data, receiptNumber: _number, campaignId: 'E');
    final fresh = parse({'duplicate': false, 'receiptDocId': _ownId});
    expect((fresh.isDuplicate, fresh.receiptDocId), (false, _ownId));
    final again = parse({'duplicate': true, 'exactDocExists': true, 'receiptDocId': _ownId});
    expect((again.isDuplicate, again.receiptDocId), (true, _ownId));
    expect(parse({'duplicate': false}).receiptDocId, isNull);
    expect(parse({'duplicate': false, 'receiptDocId': 'a/b'}).receiptDocId, isNull);
  });

  test('a refused attempt of the other paper stays in the admin list', () {
    Map<String, dynamic> row(String id, String status, String? time) => {
      'id': id, 'status': status, 'is_valid': status == 'accepted', 'receipt_number': _number,
      'campaignId': 'E', 'branch_id': 'fathalla_268', 'receipt_time': time,
    };
    final shown = withoutSupersededRefusals([
      row('night', 'accepted', '01:11'),
      row('nightAgain', 'rejected', '01:12'),
      row('noTime', 'rejected', null),
      row('evening', 'rejected', '21:58'),
    ]);
    expect([for (final r in shown) r['id']], ['night', 'evening']);
  });

  testWidgets('only the second paper of a number carries the mark', (tester) async {
    for (final (id, marked) in [(_ownId, true), ('rcpt_E_337_7_268_271226', false), ('Zt2158', false)]) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: RepeatedNumberBadge(docId: id, isAr: true))));
      expect(find.text('رقم متكرر'), marked ? findsOneWidget : findsNothing, reason: id);
    }
  });
}

Map<String, dynamic> _core(AiReceiptAnalysisResult read) => acceptedReceiptCore(
  result: read,
  campaignId: 'E',
  companySlug: 'co',
  targetCompany: 'Co',
  retailChainName: '',
  chancesEarned: 1,
  allowMultipleChances: false,
  submittedByUid: 'u',
  branchFields: const {},
);
