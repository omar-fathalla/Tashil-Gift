// TAG-227: the server opened more chances on this device's misread receipt.
import 'package:al_mraay/core/services/receipt_deduplication_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the offer is read from its own key only', () {
    expect(ReceiptDeduplicationHelper.parseRecount({'recount': {'chancesEarned': 1}}), 1);
    for (final data in [null, 'x', <String, Object?>{}, {'recount': 1}, {'recount': {'chancesEarned': 0}}]) {
      expect(ReceiptDeduplicationHelper.parseRecount(data), 0, reason: '$data');
    }
    // An offer to count again is not a chance to play yet.
    expect(
      ReceiptDeduplicationHelper.parseResume({'receiptId': 'r', 'recount': {'chancesEarned': 1}}),
      isNull,
    );
  });

  test('a raised receipt goes on after the gift it already gave', () {
    const dup = ReceiptDuplicateCheckResult(
      isDuplicate: true,
      receiptNumber: '70/10/250/271226',
      locked: true,
      exactDocExists: true,
      recountFrom: 1,
    );
    final resume = ReceiptDeduplicationHelper.parseResume({
      'raised': true,
      'receiptId': 'rcpt_E_1',
      'partialResume': {
        'chancesLeft': 1,
        'giftsWon': ['هدية gold'],
        'branchId': 'fathalla_250',
        'branchName': 'الرحاب',
      },
    })!;
    final next = dup.resumedBy(resume);
    expect(next.resumable, isTrue);
    expect(next.resumeReceiptId, 'rcpt_E_1');
    expect(next.resumeChances, 1);
    expect(next.resumeGiftsWon, ['هدية gold'], reason: 'or the wheel repeats the first gift');
    expect(next.resumeBranchId, 'fathalla_250');
    expect(next.receiptNumber, dup.receiptNumber);
    expect(next.locked, isTrue);
    expect(next.recountFrom, 0, reason: 'never counted twice in one upload');
  });
}
