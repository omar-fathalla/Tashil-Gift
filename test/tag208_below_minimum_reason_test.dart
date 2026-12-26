// TAG-208: receipt 76/1/243 counted 417 of 345 and was refused, because the
// reading's wrong «below the minimum» was written «للحد الأدنى» (no alef).
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _receipt243 =
    'لم يتم الوصول للحد الأدنى للإنفاق المطلوب (345 ج.م) لأصناف قسم الحلويات.';

List<String> _left(List<String> reasons, {bool reached = true}) =>
    AiReceiptService.reasonsAfterRuleMatch(reasons, reachedMinimum: reached);

void main() {
  test('the wrong reason goes once the total reached the minimum', () {
    expect(_left([_receipt243]), isEmpty);
  });

  test('it stays while the total is below the minimum', () {
    expect(_left([_receipt243], reached: false), [_receipt243]);
  });

  test('every way to write the minimum is the same reason', () {
    for (final reason in const [
      'الإنفاق أقل من 345 ج.م',
      'لم يبلغ الحد الأدنى',
      'إجمالي المشتريات لا يفي بالحد الأدنى للعرض',
      'لم يصل للحد الادنى',
      'المشتريات لم تصل لحد أدنى 345 ج.م',
      'الإجمالي 200 ج.م والحد الأدنى 345 ج.م',
    ]) {
      expect(_left([reason]), isEmpty, reason: reason);
    }
  });

  test('photo, fraud, date and branch reasons stay', () {
    const others = [
      'الصورة مقلوبة أو بها تدوير غير صحيح',
      'صورة ملتقطة من شاشة إلكترونية',
      'تاريخ الفاتورة خارج فترة العرض',
      'اشتباه في تلاعب أو تعديل يدوي للأرقام',
    ];
    expect(_left([...others, _receipt243]), others);
  });

  test('a sentence that also names another problem stays', () {
    for (final reason in const [
      'صورة الفاتورة غير واضحة ولم يتم الوصول للحد الأدنى',
      'الفرع غير معتمد ولم تصل المشتريات للحد الأدنى',
      'تم رصد 1 قطعة ولم تصل للحد الأدنى',
    ]) {
      expect(_left([reason]), [reason], reason: reason);
    }
  });

  test('a longer word that ends in the same letters is not the minimum', () {
    expect(AiReceiptService.isBelowMinimumComplaint('صنف واحد أدنى'), isFalse);
  });
}
