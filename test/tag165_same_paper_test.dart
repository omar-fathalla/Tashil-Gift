// TAG-165: one paper receipt read once as 18/13/250/211226 and once as 18.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/receipt_deduplication_helper.dart';
import 'package:al_mraay/core/utils/claim_retry.dart';
import 'package:al_mraay/core/utils/error_handler.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';

AiReceiptAnalysisResult _result({String date = '21/12/2026'}) =>
    AiReceiptAnalysisResult(
      isValid: true,
      receiptNumber: '18',
      targetCompanyTotal: 350,
      receiptDate: date,
      extractedProducts: [
        ExtractedProductItem(
          name: 'سمن 1 كجم',
          price: 175,
          quantity: 2,
          isTargetCompany: true,
          barcode: '6221155215987',
        ),
      ],
      storeChainDetected: 'فتح الله',
      branchDetected: 'بدر',
      isBranchMatched: true,
      message: '',
    );

void main() {
  test('hints carry the branch, day, total and lines, and no names', () {
    expect(ReceiptDeduplicationHelper.paperHints(_result(), branchId: 'fathalla_250'), {
      'branchId': 'fathalla_250',
      'receiptDate': '21/12/2026',
      'companyTotal': 350.0,
      'lines': [
        {'barcode': '6221155215987', 'price': 175.0, 'quantity': 2},
      ],
    });
  });

  test('a consuming campaign sends the total it will save', () {
    final h = ReceiptDeduplicationHelper.paperHints(_result(), companyTotal: 120);
    expect(h['companyTotal'], 120.0);
  });

  test('an uncertain branch or unread date is not sent', () {
    final h = ReceiptDeduplicationHelper.paperHints(_result(date: ' '), branchId: null);
    expect(h.containsKey('branchId'), isFalse);
    expect(h.containsKey('receiptDate'), isFalse);
  });

  test('duplicate_receipt is an error for the rep, never a finished claim', () async {
    final e = FirebaseFunctionsException(
      code: 'failed-precondition',
      message: 'refused',
      details: {'reason': 'duplicate_receipt'},
    );
    expect(AppErrorHandler.isAlreadyClaimedError(e), isFalse);
    expect(AppErrorHandler.claimEligibilityMessages['duplicate_receipt'], contains('رقم تاني'));
    await expectLater(runClaimWithSingleRetry(() async => throw e), throwsA(same(e)));
  });
}
