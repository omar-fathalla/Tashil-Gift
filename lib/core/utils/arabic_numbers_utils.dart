import 'package:flutter/services.dart';

import 'arabic_digits.dart';

export 'arabic_digits.dart';

/// A [TextInputFormatter] that automatically converts Eastern Arabic and Persian digits
/// to standard English digits in real-time as the user types.
///
/// Can optionally enforce digits-only or allow decimal numbers.
class ArabicToEnglishDigitsFormatter extends TextInputFormatter {
  final bool digitsOnly;
  final bool allowDecimal;

  const ArabicToEnglishDigitsFormatter({
    this.digitsOnly = false,
    this.allowDecimal = false,
  });

  /// Factory for strictly integer fields (e.g. quantities, codes, barcodes)
  const ArabicToEnglishDigitsFormatter.digitsOnly()
      : digitsOnly = true,
        allowDecimal = false;

  /// Factory for monetary / decimal fields (e.g. prices, minimum spend)
  const ArabicToEnglishDigitsFormatter.decimal()
      : digitsOnly = false,
        allowDecimal = true;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 1. Convert all Arabic/Persian digits to English digits
    String formatted = newValue.text.toEnglishDigits(convertDecimal: allowDecimal);

    // 2. Filter if restricted
    if (digitsOnly) {
      formatted = formatted.replaceAll(RegExp(r'[^0-9]'), '');
    } else if (allowDecimal) {
      formatted = formatted.replaceAll(RegExp(r'[^0-9.]'), '');
      // Ensure at most one decimal point
      final dotIndex = formatted.indexOf('.');
      if (dotIndex != -1) {
        final beforeDot = formatted.substring(0, dotIndex + 1);
        final afterDot = formatted.substring(dotIndex + 1).replaceAll('.', '');
        formatted = '$beforeDot$afterDot';
      }
    }

    // 3. Calculate cursor position safely
    int selectionOffset = newValue.selection.end;
    if (selectionOffset > formatted.length) {
      selectionOffset = formatted.length;
    } else if (selectionOffset < 0) {
      selectionOffset = 0;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: selectionOffset),
    );
  }
}
