/// Extension on [String] to seamlessly handle and convert Eastern Arabic numerals
/// (٠ ١ ٢ ٣ ٤ ٥ ٦ ٧ ٨ ٩) and Persian numerals (۰ ۱ ۲ ۳ ۴ ۵ ۶ ۷ ۸ ۹)
/// to standard Western English digits (0 1 2 3 4 5 6 7 8 9).
extension ArabicNumbersExtension on String {
  /// Converts Eastern Arabic and Persian numerals to standard Western digits.
  /// Also converts Arabic decimal separator (٫) or Arabic comma (،) when needed.
  String toEnglishDigits({bool convertDecimal = true}) {
    const arabicEastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];

    String result = this;
    for (int i = 0; i < 10; i++) {
      result = result.replaceAll(arabicEastern[i], english[i]);
      result = result.replaceAll(persian[i], english[i]);
    }

    if (convertDecimal) {
      result = result.replaceAll('٫', '.').replaceAll('،', '.');
    }

    return result;
  }

  /// Parses the string to an [int] safely after converting any Arabic/Persian digits.
  int? toIntOrNull() {
    final clean = toEnglishDigits().trim();
    return int.tryParse(clean);
  }

  /// Parses the string to a [double] safely after converting any Arabic/Persian digits.
  double? toDoubleOrNull() {
    final clean = toEnglishDigits().trim();
    return double.tryParse(clean);
  }
}

/// Static utilities for numeral normalization across the app
class ArabicNumbersUtils {
  static String convertEasternToArabicDigits(String input, {bool convertDecimal = true}) {
    return input.toEnglishDigits(convertDecimal: convertDecimal);
  }
}
