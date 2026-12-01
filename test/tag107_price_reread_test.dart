import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TAG-107: price re-read skipped after a slow first read', () {
    test('a normal first read keeps the re-read', () {
      expect(AiReceiptService.shouldPriceReRead(const Duration(seconds: 8)), isTrue);
      expect(AiReceiptService.shouldPriceReRead(const Duration(seconds: 24, milliseconds: 999)), isTrue);
    });

    test('a slow first read skips it', () {
      expect(AiReceiptService.shouldPriceReRead(AiReceiptService.priceReReadSkipAfter), isFalse);
      expect(AiReceiptService.shouldPriceReRead(const Duration(seconds: 38)), isFalse);
    });

    test('the skip line is under the per-call wait, so the re-read never stacks a full wait', () {
      expect(AiReceiptService.priceReReadSkipAfter < AiReceiptService.geminiCallTimeout, isTrue);
    });
  });
}
