// TAG-177: the company total follows the company lines. A long receipt was
// read with 1652.50 while its lines add up to 1308.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:flutter_test/flutter_test.dart';

ExtractedProductItem line(double price, {int quantity = 1, bool company = true, double? originalPrice}) =>
    ExtractedProductItem(
      name: 'صنف',
      price: price,
      quantity: quantity,
      isTargetCompany: company,
      originalPrice: originalPrice,
    );

double total(List<ExtractedProductItem> products, double read, {bool alwaysFromLines = false}) =>
    AiReceiptService.companyTotalFromLines(
      products: products,
      readTotal: read,
      alwaysFromLines: alwaysFromLines,
    );

void main() {
  final lines1308 = [line(500), line(204, quantity: 2), line(400), line(90, company: false)];

  test('a read total above the lines becomes their sum', () {
    for (final read in [1652.50, 1598.50, 1605.0]) {
      expect(total(lines1308, read), 1308);
    }
  });

  test('a corrected total misses a 1400 minimum and gives one chance at 800', () {
    expect(total(lines1308, 1652.50) >= 1400, isFalse);
    expect((total(lines1308, 1652.50) / 800).floor(), 1);
    expect((1652.50 / 800).floor(), 2);
  });

  test('a read total below the lines is raised as before', () {
    expect(total(lines1308, 1200), 1308);
    expect(total([line(100), line(0)], 80), 100);
  });

  test('no company line: the read total stays', () {
    expect(total([], 700), 700);
    expect(total([line(90, company: false)], 700), 700);
  });

  test('a company line with no price keeps the read total', () {
    expect(total([line(500), line(0)], 700), 700);
    expect(total([line(500), line(0, originalPrice: 200)], 700), 700);
    expect(total([line(500), line(100, quantity: 0)], 700), 700);
  });

  test('a rounding tail does not drop a total under its limit', () {
    final thirds = [line(400 / 3, quantity: 3), line(1000 / 7, quantity: 7)];
    expect(total(thirds, 1400), greaterThanOrEqualTo(1400));
    expect(total([line(399.997)], 400), 400);
  });

  test('companies whose guard removes other brands always follow the lines', () {
    // Clorox was taken out of an ADCO receipt; the unpriced line must not
    // bring its amount back.
    final adco = [line(169), line(0), line(200, company: false)];
    expect(total(adco, 369, alwaysFromLines: true), 169);
    expect(total(adco, 369), 369);
    expect(total([line(200, company: false)], 200, alwaysFromLines: true), 0);
  });
}
