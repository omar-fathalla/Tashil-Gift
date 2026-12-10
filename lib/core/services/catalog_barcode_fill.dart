/// TAG-126 (AIR-91): fill the barcode of a receipt line that was read without
/// one, from the campaign company's own catalog, before the offer rules judge
/// the receipt.
///
/// Since TAG-102 a rule that lists products accepts a line only by barcode or
/// by the exact catalog name. A line read with no barcode and a cut or
/// misspelled name (for example «لواكر جاردينيا بسك» for «لواكر جاردينا
/// بسكويت ويفر بالبندق 125جم») then never counts, and a qualifying receipt is
/// rejected. This step gives such a line the barcode of its catalog product
/// when the match is safe:
///
/// * lines with no barcode; the name is never changed. TAG-149 (AIR-92 ج):
///   also a line whose printed barcode has an INVALID check digit, is in no
///   rule, and is one digit off the valid barcode of the single product its
///   name matches; the printed code is kept in `barcodeRead`. A valid printed
///   barcode is never changed;
/// * TAG-149 (AIR-92 أ/ب): after the first word, a word of 3 letters or more
///   may differ by one ا/و/ي added or dropped, or one و↔ي swap (also before a
///   cut); still one fuzzy word per line;
/// * letters are unified only (أ/إ/آ، ة/ه، ى/ي), as `norm` on the server;
/// * every word of the line must match a word of the catalog name: exactly,
///   as the start of a cut word (3 letters or more), or with one letter
///   different in one word only; the first word exactly or with one letter;
///   numbers exactly; the line needs at least two words;
/// * one candidate, or up to [kCatalogFillMaxCandidates] candidates that sit
///   in exactly the same offer rules; in both cases a candidate must be
///   listed in at least one rule. With several candidates the smallest
///   barcode is used, so the result is stable and the eligibility the same.
library;

/// Most candidates one line may have and still be filled (all in the same
/// rules).
const int kCatalogFillMaxCandidates = 30;

/// Marks a line whose barcode came from the catalog (audit on the receipt).
const String kBarcodeSourceCatalogFill = 'catalog_fill';

/// TAG-149 (AIR-92, rule ج): a line whose printed barcode was read one digit
/// off, corrected to its catalog barcode (audit on the receipt).
const String kBarcodeSourceCatalogDigitFix = 'catalog_digit_fix';

/// One catalog product (name + barcode). Two products may share a name.
class CatalogProductRef {
  final String name;
  final String barcode;
  const CatalogProductRef({required this.name, required this.barcode});
}

class CatalogBarcodeFill {
  CatalogBarcodeFill._();

  /// Letter unification only, as `norm` in functions/consuming_spend_ladder.js.
  /// Arabic-Indic digits become English digits first, so «١٢٥جم» is a number.
  static String normalize(String value) => _englishDigits(value)
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[^؀-ۿa-zA-Z0-9]+'), ' ')
      // Tashkeel and tatweel are inside the Arabic block; drop them.
      .replaceAll(RegExp('[ً-ٰٟـ]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();

  static String _englishDigits(String value) {
    final b = StringBuffer();
    for (final unit in value.runes) {
      if (unit >= 0x0660 && unit <= 0x0669) {
        b.writeCharCode(0x30 + unit - 0x0660);
      } else if (unit >= 0x06F0 && unit <= 0x06F9) {
        b.writeCharCode(0x30 + unit - 0x06F0);
      } else {
        b.writeCharCode(unit);
      }
    }
    return b.toString();
  }

  static List<String> _words(String value) =>
      normalize(value).split(' ').where((w) => w.isNotEmpty).toList();

  static final RegExp _digits = RegExp(r'\d');

  /// True when [a] and [b] differ by exactly one letter (one insert, delete
  /// or change). Both must be 4 letters or more.
  static bool oneLetterApart(String a, String b) {
    if (a == b) return false;
    if (a.length < 4 || b.length < 4) return false;
    if ((a.length - b.length).abs() > 1) return false;
    int i = 0, j = 0, edits = 0;
    while (i < a.length && j < b.length) {
      if (a[i] == b[j]) {
        i++;
        j++;
        continue;
      }
      if (++edits > 1) return false;
      if (a.length > b.length) {
        i++;
      } else if (b.length > a.length) {
        j++;
      } else {
        i++;
        j++;
      }
    }
    edits += (a.length - i) + (b.length - j);
    return edits == 1;
  }

  /// TAG-149 (AIR-92): the long-vowel letters. ا covers أ/إ/آ and ي covers ى
  /// after [normalize].
  static const Set<String> _vowels = {'ا', 'و', 'ي'};

  /// TAG-149 (AIR-92, rules أ and ب): [a] and [b] are the same word written
  /// with one long vowel more or less (فيرو / فرو), or with و in place of ي
  /// or the other way round (شوكو / شيكو). No other letter may differ. Both
  /// words need 3 letters or more and no digit.
  static bool vowelApart(String a, String b) {
    if (a == b) return false;
    if (a.length < 3 || b.length < 3) return false;
    if (_digits.hasMatch(a) || _digits.hasMatch(b)) return false;
    if (a.length == b.length) {
      int diff = -1;
      for (int i = 0; i < a.length; i++) {
        if (a[i] == b[i]) continue;
        if (diff >= 0) return false;
        diff = i;
      }
      if (diff < 0) return false;
      final pair = {a[diff], b[diff]};
      return pair.length == 2 && pair.contains('و') && pair.contains('ي');
    }
    if ((a.length - b.length).abs() != 1) return false;
    final long = a.length > b.length ? a : b;
    final short = a.length > b.length ? b : a;
    for (int i = 0; i < long.length; i++) {
      if (!_vowels.contains(long[i])) continue;
      if (long.substring(0, i) + long.substring(i + 1) == short) return true;
    }
    return false;
  }

  /// [w] with one و turned into ي or one ي into و (every way), for a cut word
  /// whose spelling differs before the cut (شوكو for شيكولاته).
  static Iterable<String> _swapOneVowel(String w) sync* {
    for (int i = 0; i < w.length; i++) {
      if (w[i] == 'و') yield '${w.substring(0, i)}ي${w.substring(i + 1)}';
      if (w[i] == 'ي') yield '${w.substring(0, i)}و${w.substring(i + 1)}';
    }
  }

  /// GS1 check digit (EAN-8, UPC-A, EAN-13, GTIN-14) is right. A misread of
  /// one digit always breaks it, so a valid code is never «corrected».
  static bool hasValidCheckDigit(String code) {
    if (!const {8, 12, 13, 14}.contains(code.length)) return false;
    if (!RegExp(r'^\d+$').hasMatch(code)) return false;
    var sum = 0;
    // From the right, skipping the check digit: weights 3, 1, 3, 1...
    for (int i = code.length - 2, w = 3; i >= 0; i--, w = 4 - w) {
      sum += (code.codeUnitAt(i) - 0x30) * w;
    }
    final check = (10 - sum % 10) % 10;
    return check == code.codeUnitAt(code.length - 1) - 0x30;
  }

  /// True when the printed barcodes [a] and [b] have the same length and
  /// differ in exactly one digit.
  static bool oneDigitApart(String a, String b) {
    if (a.length != b.length || a.length < 8) return false;
    if (!RegExp(r'^\d+$').hasMatch(a) || !RegExp(r'^\d+$').hasMatch(b)) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i] && ++diff > 1) return false;
    }
    return diff == 1;
  }

  /// Whether the receipt line [lineName] names the catalog product
  /// [catalogName] (rules in the library doc).
  static bool nameMatches(String lineName, String catalogName) {
    final line = _words(lineName);
    final cat = _words(catalogName);
    if (line.length < 2 || cat.isEmpty) return false;
    final used = List<bool>.filled(cat.length, false);
    int fuzzy = 0;
    for (int k = 0; k < line.length; k++) {
      final w = line[k];
      final isNumber = _digits.hasMatch(w);
      int found = -1;
      bool foundFuzzy = false;
      // Exact first, then a cut word, then one letter apart.
      for (int c = 0; c < cat.length && found < 0; c++) {
        if (!used[c] && cat[c] == w) found = c;
      }
      if (found < 0 && !isNumber && k > 0 && w.length >= 3) {
        for (int c = 0; c < cat.length && found < 0; c++) {
          if (!used[c] && !_digits.hasMatch(cat[c]) && cat[c].startsWith(w)) found = c;
        }
      }
      if (found < 0 && !isNumber) {
        for (int c = 0; c < cat.length && found < 0; c++) {
          // TAG-149: the vowel rules never touch the first word (the brand).
          if (!used[c] && (oneLetterApart(w, cat[c]) || (k > 0 && vowelApart(w, cat[c])))) {
            found = c;
            foundFuzzy = true;
          }
        }
      }
      // TAG-149 (AIR-92, rule ب): a cut word spelled with و for ي (or the
      // other way round) before the cut: «شوكو» for «شيكولاته».
      if (found < 0 && !isNumber && k > 0 && w.length >= 3) {
        for (final v in _swapOneVowel(w)) {
          for (int c = 0; c < cat.length && found < 0; c++) {
            if (!used[c] && !_digits.hasMatch(cat[c]) && cat[c].startsWith(v)) {
              found = c;
              foundFuzzy = true;
            }
          }
          if (found >= 0) break;
        }
      }
      if (found < 0) return false;
      if (foundFuzzy && ++fuzzy > 1) return false;
      used[found] = true;
    }
    return true;
  }

  /// Distinct barcodes of the catalog products that [lineName] names.
  static List<String> candidates(String lineName, Iterable<CatalogProductRef> catalog) {
    final out = <String>{};
    for (final item in catalog) {
      final barcode = item.barcode.trim();
      if (barcode.isEmpty || item.name.trim().isEmpty) continue;
      if (nameMatches(lineName, item.name)) out.add(barcode);
    }
    final list = out.toList()..sort();
    return list;
  }

  /// The barcode to give a line with [candidates], or null.
  ///
  /// [rulesListing] returns, for one barcode, the ids of the offer rules that
  /// list it. A candidate listed in no rule is never used, and several
  /// candidates must be listed in exactly the same rules.
  static String? choose(
    List<String> candidates,
    Set<String> Function(String barcode) rulesListing,
  ) {
    if (candidates.isEmpty || candidates.length > kCatalogFillMaxCandidates) return null;
    Set<String>? first;
    for (final barcode in candidates) {
      final rules = rulesListing(barcode);
      if (rules.isEmpty) return null;
      if (first == null) {
        first = rules;
      } else if (first.length != rules.length || !first.containsAll(rules)) {
        return null;
      }
    }
    return candidates.first;
  }
}
