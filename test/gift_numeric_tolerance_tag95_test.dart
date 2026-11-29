import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/features/admin/domain/company_gift_model.dart';

/// TAG-95: a gift document with a text batchNumber ("DEV-1") used to throw a
/// TypeError and take the whole admin gifts catalog down (gray box).
void main() {
  group('GiftSupplyBatch.fromMap batchNumber tolerance', () {
    int parse(dynamic v) => GiftSupplyBatch.fromMap({'batchNumber': v}, fallbackIndex: 7).batchNumber;

    test('non-numeric text falls back to fallbackIndex', () => expect(parse('DEV-1'), 7));
    test('numeric text is parsed', () => expect(parse('3'), 3));
    test('double is truncated to int', () => expect(parse(2.0), 2));
    test('int is kept', () => expect(parse(4), 4));
    test('null falls back to fallbackIndex', () => expect(parse(null), 7));
    test('NaN text falls back', () => expect(parse('NaN'), 7));

    test('text quantity is parsed, garbage quantity is 0', () {
      expect(GiftSupplyBatch.fromMap({'quantity': '12'}).quantity, 12);
      expect(GiftSupplyBatch.fromMap({'quantity': 'x'}).quantity, 0);
    });
  });

  test('CompanyGiftModel.fromMap reads a seed-dev style doc without throwing', () {
    final gift = CompanyGiftModel.fromMap({
      'companySlug': 'devco-choco',
      'giftName': 'كارت مشتريات 100 جنيه (تجربة)',
      'giftType': 'voucher',
      'unitValue': '100',
      'totalQuantity': '50',
      'availableQuantity': 50,
      'orderIndex': 'abc',
      'lowStockThreshold': '5',
      'batches': [
        {'id': 'dev-gift-card-100-b1', 'batchNumber': 'DEV-1', 'quantity': 50},
        {'id': 'b2', 'batchNumber': '2', 'quantity': '10'},
      ],
    }, 'dev-gift-card-100');

    expect(gift.totalQuantity, 50);
    expect(gift.availableQuantity, 50);
    expect(gift.unitValue, 100.0);
    expect(gift.orderIndex, 0);
    expect(gift.lowStockThreshold, 5);
    expect(gift.batches.map((b) => b.batchNumber), [1, 2]);
    expect(gift.batches.map((b) => b.quantity), [50, 10]);
  });

  test('toMap still writes numbers', () {
    final gift = CompanyGiftModel.fromMap({
      'giftName': 'مج',
      'totalQuantity': '30',
      'batches': [{'batchNumber': 'DEV-1', 'quantity': 30}],
    }, 'g');
    final map = gift.toMap();
    expect(map['totalQuantity'], isA<int>());
    final batches = map['batches'] as List;
    expect((batches.first as Map)['batchNumber'], 1);
  });
}
