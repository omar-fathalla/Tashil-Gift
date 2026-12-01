import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/gemini_cloud_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TAG-111: fast reads (incl. the last fallback) say receipt_fast; main and deep audit say receipt_deep', () {
    final t = AiReceiptService.scanModelTiersForTest('gemini-3.7-flash');
    // _fastModel, _fallbackModel1 and _fallbackModel2 are all fast-tier models.
    expect(t['fast'], CloudGenerativeModel.receiptFastTier);
    // _model (deep-audit fallback) and _deepAuditModel keep their own model.
    expect(t['main'], CloudGenerativeModel.receiptDeepTier);
    expect(t['deep'], CloudGenerativeModel.receiptDeepTier);
  });
}
