import '../../../core/utils/arabic_numbers_utils.dart';

/// What a gift's name says about a voucher, read the same way by every screen
/// that counts vouchers (TAG-197).
class VoucherText {
  const VoucherText._();

  static final _explicit = [
    RegExp(r'(?:فئة|بقيمة|قيمة|بمبلغ|قسيمة|فواتشر|فاوتشر|فوتشر|كوبون|كارت)\s*(\d+(?:\.\d+)?)'),
    RegExp(r'(\d+(?:\.\d+)?)\s*(?:ج\.?م|جنيه|ج|egp|le|pound)', caseSensitive: false),
  ];
  static final _numberAndUnit = RegExp(r'(\d+(?:\.\d+)?)\s*([a-zA-Z\u0600-\u06FF]*)');
  static const _sizeUnits = [
    'مل', 'ml', 'جم', 'gm', 'g', 'kg', 'كجم', 'كيلو', 'لتر', 'liter', 'l', 'سم', 'cm', 'حبة', 'قطعة', 'pcs', //
  ];

  /// The value written in [name] («فاوتشر ٥٠ جنيه» gives 50), or 0. Meant for a
  /// gift that is known to be a voucher; a product's size is not a value.
  static double valueIn(String name) {
    final text = name.toEnglishDigits().toLowerCase();
    double? value(String? s) {
      final v = double.tryParse(s ?? '');
      return v != null && v > 0 && v <= 50000 ? v : null;
    }

    for (final pattern in _explicit) {
      final v = value(pattern.firstMatch(text)?.group(1));
      if (v != null) return v;
    }
    for (final m in _numberAndUnit.allMatches(text)) {
      if (_sizeUnits.any((m.group(2) ?? '').startsWith)) continue;
      final v = value(m.group(1));
      if (v != null) return v;
    }
    return 0;
  }

  static bool isVoucher(String name) {
    final clean = name.toLowerCase();
    return const [
      'فواتشر', 'فاوتشر', 'فوتشر', 'قسيمة', 'قسائم', 'كارت مشتريات', 'كوبون', 'voucher', 'coupon', //
    ].any(clean.contains);
  }
}
