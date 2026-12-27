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
/// * TAG-151 (AIR-93), only when the rules above say no: (أ) the LAST word
///   may be cut to one or two letters when the line is at least
///   [kTruncatedLineMinLength] long, has 3 words or more and every other
///   word matches exactly («ام اند ام شوكو تر» for «... شوكو تريت»);
///   (ب) two neighbouring words, one of two letters or fewer, may be joined
///   when the joined word equals a catalog word exactly («تود اى» for
///   «توداى»); a joined line allows no other letter slip and no (أ) cut;
/// * TAG-153 (AIR-94), only when all the rules above say no: (ج) a word of
///   [kTypoMinLength] letters or more may have two neighbouring letters
///   swapped («توفكيس» for «توفيكس»), and a word of [kTwoTyposMinLength]
///   letters or more may be two letters off (still one such word per line);
///   a number may come without its weight or volume unit («200» for «200جم»),
///   never another number; (د) with the whole catalog known
///   ([CatalogVocabulary], [candidates] only): up to two words at the START
///   of the line may be extra when they are a brand of the catalog (first
///   word only, one letter slip allowed) or a common word used by several
///   brands (بسكويت، شوكولاته), and the rest of the line starts with the
///   catalog name's own first word («مكفتيز بسكويت جوي» for «جوي فادج
///   البندق 6ق»). A rest of one word only counts when the line is as long
///   as the till cut ([kTruncatedLineMinLength]);
/// * one candidate, or up to [kCatalogFillMaxCandidates] candidates that sit
///   in exactly the same offer rules; in both cases a candidate must be
///   listed in at least one rule. With several candidates the smallest
///   barcode is used, so the result is stable and the eligibility the same.
/// * TAG-158 (AIR-95): (أ) a product with NO barcode in the catalog can be
///   the match too ([candidates] with `includeNoBarcode`, key
///   [kNoBarcodeCandidatePrefix] + catalog name). It is tried only when the
///   products with a barcode give no fill, under the same [choose] guard
///   (listed in a rule, all candidates in the same rules); the line then takes
///   the catalog name (its only key), the name as read is kept in `nameRead`;
///   (ب) a number glued to the letters before it is split, on both
///   sides, only for a line that names no product by every rule above («1كجم2» = «1كجم 2»,
///   «مبيض1050جم» = «مبيض 1050جم»); numbers still match exactly;
///   (ج) for such a line too, the till-cut length ([kTruncatedLineMinLength])
///   is measured on the line as printed, symbols included («كوريل 1كجم 2*1 + م» is 18, not 16),
///   and a cut line may have one word with letters when 3 words or more
///   before the cut match exactly.
/// * TAG-167 (AIR-97), only for a line that names no product by EVERY rule
///   above, extended ones included ([candidates] with `extended`): two
///   neighbouring words of [kGluedWordMinLength] letters or more may be
///   printed as one word, on either side («فريروروشيه شيكولا» for «فريرو
///   روشيه شيكولاته 8ق 100جم», «مكفتيز بسكويت مينى» for «مكفتيزبسكويت
///   مينى»). The glued word must equal the two words joined exactly, the line
///   must have another word with 3 letters or more, and no letter slip is
///   allowed anywhere in the line ([gluedWordsMatch]).
/// * TAG-170 (AIR-98), only for a line that names no product by EVERY rule
///   above, the glued words included: the last word may be cut to exactly two
///   letters AND one other word may be one ا/و/ي apart («توينكز شوكولاتة سو»
///   for «توينكز شكولاتة سوبر 10ج»), see [cutWithVowelSlip]. The line must
///   name exactly ONE product of the whole catalog, or nothing is filled.
/// * TAG-202 (AIR-101), only for a line that names no product by EVERY rule
///   above: the till split one word in two AND cut the last word to exactly
///   two letters («هو هوز كينج غير مغ» for «هوهوز كينج غير مغطى شوكولاته»),
///   see [splitWordWithCut]. Again exactly ONE product of the whole catalog.
/// * TAG-203 (AIR-102), only for a line that names no product by EVERY rule
///   above: «ق» after a number is the till's short form of «قطعة» / «قطع»
///   («اونيرو كوكيز 2 ق» for «اونيرو كوكيز 2 قطعة - شوكولاتة»), never of
///   another word, and the number must be the same, see [pieceCountMatches].
/// * TAG-204 (AIR-103), only for a line that names no product by EVERY rule
///   above: the close guess of `catalog_close_guess.dart`, which adds up
///   several slips in one line ([guesses]). A guessed line is marked
///   [kBarcodeSourceCatalogGuess].
/// * TAG-223 (AIR-106), only for a line that names no product by EVERY step
///   above: the same steps on the name without the price the till glued to it
///   (`ExtractedProductItem.nameWithoutPrice`).
/// * TAG-214 (AIR-108), the only step that takes a match away: a short line
///   with no size that never names the product's brand is unclear, see
///   [sizeLostAndBrandMissing].
library;

import 'catalog_close_guess.dart';

/// Most candidates one line may have and still be filled (all in the same
/// rules).
const int kCatalogFillMaxCandidates = 30;

/// TAG-151 (AIR-93): the shortest line (normalized, spaces included) whose
/// last word may be a one- or two-letter cut. The Fathalla tills cut item
/// names at about 17-18 characters; the cut lines seen were 17 to 19 long.
const int kTruncatedLineMinLength = 17;

/// TAG-153 (AIR-94): the shortest word (both words) in which two
/// neighbouring letters may be swapped («توفكيس» for «توفيكس»). Shorter words
/// keep the TAG-126 one-letter rule only (4 letters), so «جوي» and «جوز» stay
/// apart.
const int kTypoMinLength = 5;

/// TAG-153 (AIR-94): the shortest word (both words) that may be two letters
/// off (insert, delete, change or a swap of neighbours count one each).
const int kTwoTyposMinLength = 8;

/// TAG-153 (AIR-94): how many extra brand / common words may lead the line.
const int kMaxExtraLeadingWords = 2;

/// TAG-167 (AIR-97): the shortest word that may be printed glued to its
/// neighbour («فريرو» + «روشيه»). Two letters or fewer are the TAG-151 join.
const int kGluedWordMinLength = 4;

/// TAG-170 (AIR-98): the shortest word (both words) that may be one vowel
/// apart in a line whose last word is cut to two letters.
const int kCutVowelMinLength = 5;

/// Marks a line whose barcode came from the catalog (audit on the receipt).
const String kBarcodeSourceCatalogFill = 'catalog_fill';

/// TAG-149 (AIR-92, rule ج): a line whose printed barcode was read one digit
/// off, corrected to its catalog barcode (audit on the receipt).
const String kBarcodeSourceCatalogDigitFix = 'catalog_digit_fix';

/// TAG-158 (AIR-95 أ): a line matched to a catalog product that has no
/// barcode; the line took the catalog name (audit on the receipt, the name as
/// read is in `nameRead`).
const String kBarcodeSourceCatalogNameFill = 'catalog_name_fill';

/// TAG-204 (AIR-103): a line matched by [CatalogBarcodeFill.guesses], so every
/// guess can be reviewed later on the receipts (the name as read is kept on the
/// line, or in `nameRead` when the product has no barcode).
const String kBarcodeSourceCatalogGuess = 'catalog_guess';

/// TAG-158 (AIR-95 أ): [CatalogBarcodeFill.candidates] key of a product with
/// no barcode: this prefix and the catalog name.
const String kNoBarcodeCandidatePrefix = 'name:';

/// One catalog product (name + barcode). Two products may share a name.
class CatalogProductRef {
  final String name;
  final String barcode;
  const CatalogProductRef({required this.name, required this.barcode});
}

/// TAG-153 (AIR-94, rule د): what the whole catalog says about its words.
///
/// * [brands]: the first word of every catalog name (the brand as the
///   catalog writes it: «مكفيتيز», «جوي», «اوريو»).
/// * [common]: a word with letters (3 or more, no digit) that is NOT the
///   first word in at least two names whose first words differ: a word
///   several brands share («بسكويت», «شوكولاته»), not a product's own word.
class CatalogVocabulary {
  final Set<String> brands;
  final Set<String> common;
  const CatalogVocabulary._(this.brands, this.common);

  static const CatalogVocabulary empty = CatalogVocabulary._({}, {});

  /// TAG-157: the vocabulary the server built from the WHOLE catalog
  /// (functions/receipt_catalog.js vocabularyOf), used when the app only holds
  /// the products a receipt's lines can name.
  factory CatalogVocabulary.fromSets(Iterable<String> brands, Iterable<String> common) =>
      CatalogVocabulary._(brands.toSet(), common.toSet());

  factory CatalogVocabulary.of(Iterable<String> names) {
    final brands = <String>{};
    final brandsUsing = <String, Set<String>>{};
    for (final name in names) {
      final words = CatalogBarcodeFill._words(name);
      if (words.isEmpty) continue;
      brands.add(words.first);
      for (final w in words.skip(1)) {
        if (w.length < 3 || CatalogBarcodeFill._digits.hasMatch(w)) continue;
        (brandsUsing[w] ??= <String>{}).add(words.first);
      }
    }
    final common = {
      for (final e in brandsUsing.entries)
        if (e.value.length >= 2) e.key,
    };
    return CatalogVocabulary._(brands, common);
  }
}

class CatalogBarcodeFill {
  CatalogBarcodeFill._();

  /// Letter unification only, as `norm` in functions/consuming_spend_ladder.js.
  /// Arabic-Indic digits become English digits first, so «١٢٥جم» is a number.
  static String normalize(String value) => englishDigits(value)
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[^؀-ۿa-zA-Z0-9]+'), ' ')
      // Tashkeel and tatweel are inside the Arabic block; drop them.
      .replaceAll(RegExp('[ً-ٰٟـ]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();

  /// [value] with Arabic-Indic digits as English digits.
  static String englishDigits(String value) {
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

  /// TAG-171 (AIR-100): the 14-digit reading [printed] is the 13-digit barcode
  /// [catalog] with one digit too many, anywhere in it.
  static bool oneExtraDigitOf(String printed, String catalog) {
    if (!RegExp(r'^\d{14}$').hasMatch(printed) || !RegExp(r'^\d{13}$').hasMatch(catalog)) return false;
    for (int i = 0; i < printed.length; i++) {
      if (printed.replaceRange(i, i + 1, '') == catalog) return true;
    }
    return false;
  }

  static final RegExp _anyNumber = RegExp(r'\d+(?:\.\d+)?');

  /// TAG-212 (AIR-105): whether [name] has a number that starts with the
  /// digits [cut] («94.5 جم» for «9»).
  static bool hasNumberStarting(String cut, String name) =>
      _anyNumber.allMatches(englishDigits(name)).any((m) => m.group(0)!.startsWith(cut));

  /// TAG-223 (AIR-106): whether both names start with the same word: equal,
  /// one letter or a typo apart, or printed glued to / split from the next.
  static bool sameFirstWord(String lineName, String catalogName) {
    final line = _words(lineName);
    final cat = _words(catalogName);
    if (line.isEmpty || cat.isEmpty) return false;
    final a = line.first;
    final b = cat.first;
    return a == b ||
        oneLetterApart(a, b) ||
        typoApart(a, b) ||
        (line.length > 1 && a + line[1] == b) ||
        (cat.length > 1 && b + cat[1] == a);
  }

  /// TAG-214 (AIR-108): the line may be another size of the product, and
  /// nothing on it says which: «بابلى شوكولاتة» is what is left of «بابلى
  /// شوكولاتة 12» + 110.00, the 120 g bag, when the reading drops the size,
  /// and it is not enough for «سي دي ام شوكولاتة اكياس بابلى 156جم». True when
  /// all of these hold:
  /// * the line has no digit, the catalog name has a size;
  /// * the line is short enough that the till had room for a size (a space and
  ///   a digit at least, see [kTruncatedLineMinLength]), so the size was
  ///   printed and lost, not cut;
  /// * no word of the line is the catalog name's first word (its brand),
  ///   exactly, one slip apart, or split / glued. The till prints the start of
  ///   the name, so the product's own line begins with it («سي دي ام
  ///   شوكولاتة»);
  /// * the words do not stand in the catalog name's order either. When they do,
  ///   the reading only dropped the brand: «شوكولاتة سوبر» for «توينكز
  ///   شكولاتة سوبر 10ج» stays a match.
  /// «سنيكرز منتشيرز» lost its size too, but it names its brand: still a match.
  /// Not for a line matched by [guesses]: a guess starts with the brand already.
  static bool sizeLostAndBrandMissing(String lineName, String catalogName) {
    if (_digits.hasMatch(englishDigits(lineName))) return false;
    if (!_digits.hasMatch(englishDigits(catalogName))) return false;
    if (printedLength(lineName) + 2 > kTruncatedLineMinLength) return false;
    final words = _words(lineName);
    for (int i = 0; i < words.length; i++) {
      if (sameFirstWord(words.sublist(i).join(' '), catalogName)) return false;
    }
    return !_inCatalogOrder(words, _words(catalogName));
  }

  /// Every word of [line] matches a later word of [cat] than the one before it
  /// (exactly, as a cut word, or one slip apart).
  static bool _inCatalogOrder(List<String> line, List<String> cat) {
    int at = 0;
    for (final w in line) {
      while (at < cat.length &&
          !(cat[at] == w ||
              (w.length >= 3 && cat[at].startsWith(w)) ||
              oneLetterApart(w, cat[at]) ||
              vowelApart(w, cat[at]) ||
              typoApart(w, cat[at]))) {
        at++;
      }
      if (at++ >= cat.length) return false;
    }
    return true;
  }

  /// Whether the receipt line [lineName] names the catalog product
  /// [catalogName] (rules in the library doc).
  ///
  /// The TAG-126/TAG-149 rules run first, unchanged, so a line they accept is
  /// always accepted. Only when they say no, the two TAG-151 (AIR-93) rules for
  /// a name the cashier cut or split are tried: [_shortCutLastWord] and
  /// [_mergedSplitWord]. Only when those say no too, the TAG-153 (AIR-94)
  /// rules: a typo in a long word or a number without its unit
  /// ([_typoOrBareNumber]), and, when [vocabulary] is given, extra brand /
  /// common words leading the line ([_extraLeadingWords]).
  ///
  /// TAG-158 (AIR-95 ب/ج): with [extended], and only when every rule above
  /// says no, the rules run again with the till-cut length measured on the
  /// printed line ([printedLength]) and the relaxed cut guard, first on the
  /// words as read, then with every number split from the letters glued
  /// before it ([splitGluedNumbers]) on both sides. Without [extended] the
  /// answer is exactly the TAG-153 one.
  static bool nameMatches(
    String lineName,
    String catalogName, {
    CatalogVocabulary? vocabulary,
    bool extended = false,
  }) {
    final line = _words(lineName);
    final cat = _words(catalogName);
    if (cat.isEmpty) return false;
    if (_rulesMatch(normalize(lineName).length, line, cat, vocabulary, false)) return true;
    if (!extended) return false;
    final printed = printedLength(lineName);
    if (_rulesMatch(printed, line, cat, vocabulary, true)) return true;
    final sl = splitGluedNumbers(line);
    final sc = splitGluedNumbers(cat);
    if (sl.length == line.length && sc.length == cat.length) return false;
    return _rulesMatch(printed, sl, sc, vocabulary, true);
  }

  static bool _rulesMatch(
    int printed,
    List<String> line,
    List<String> cat,
    CatalogVocabulary? vocabulary,
    bool relaxedCut,
  ) {
    if (_wordsMatch(line, cat)) return true;
    if (_shortCutLastWord(line, cat, printed, relaxedCut) || _mergedSplitWord(line, cat)) return true;
    final l = _bareNumbers(line);
    final c = _bareNumbers(cat);
    if (_typoOrBareNumber(l, c)) return true;
    return vocabulary != null && _extraLeadingWords(printed, l, c, vocabulary);
  }

  /// TAG-158 (AIR-95 ج): the length of the line as the till printed it, for
  /// the till-cut width ([kTruncatedLineMinLength]): digits and letters
  /// unified and spaces collapsed as in [normalize], but symbols such as «*»
  /// and «+» kept, since they took room on the paper. Never shorter than the
  /// normalized line.
  static int printedLength(String lineName) {
    final printed = englishDigits(lineName)
        .replaceAll(RegExp('[ً-ٰٟـ]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .length;
    final normalized = normalize(lineName).length;
    return printed > normalized ? printed : normalized;
  }

  /// TAG-158 (AIR-95 ب): [words] with every number split from the letters
  /// glued BEFORE it: «1كجم2» → «1كجم» «2», «مبيض1050جم» → «مبيض» «1050جم».
  /// A number followed by its unit («1050جم») stays one word.
  static List<String> splitGluedNumbers(List<String> words) {
    final out = <String>[];
    for (final w in words) {
      var start = 0;
      for (int i = 1; i < w.length; i++) {
        if (_isDigit(w.codeUnitAt(i)) && !_isDigit(w.codeUnitAt(i - 1))) {
          out.add(w.substring(start, i));
          start = i;
        }
      }
      out.add(w.substring(start));
    }
    return out;
  }

  static bool _isDigit(int unit) => unit >= 0x30 && unit <= 0x39;

  /// TAG-153 (AIR-94): the weight and volume units a number may come with.
  static const Set<String> _units = {
    'جم', 'جرام', 'جرامات', 'جر', 'ج', 'g', 'gm', 'gr', 'grm', //
    'مل', 'ml', 'لتر', 'l',
  };
  static final RegExp _numberWithUnit = RegExp(r'^(\d+(?:\.\d+)?)([^\d.]*)$');

  /// TAG-153 (AIR-94): numbers written without their unit, so «200»,
  /// «200جم» and «200 جم» all read «200». A unit word after a bare number is
  /// dropped (but a lone «ج» stays: «170 ج م» is a price, not a weight). A
  /// number with any other suffix («6ق») is kept as it is. 28, 280 and 2800
  /// stay different numbers.
  static List<String> _bareNumbers(List<String> words) {
    final out = <String>[];
    for (int i = 0; i < words.length; i++) {
      final w = words[i];
      final m = _numberWithUnit.firstMatch(w);
      if (m == null) {
        out.add(w);
        continue;
      }
      final unit = m.group(2)!;
      if (unit.isNotEmpty && !_units.contains(unit)) {
        out.add(w);
        continue;
      }
      out.add(m.group(1)!);
      if (unit.isEmpty && i + 1 < words.length && words[i + 1] != 'ج' && _units.contains(words[i + 1])) {
        i++;
      }
    }
    return out;
  }

  /// TAG-153 (AIR-94): [a] and [b] are at most [max] edits apart, where an
  /// insert, a delete, a change or a swap of two neighbouring letters count
  /// one each (optimal string alignment).
  static int _editsUpTo(String a, String b, int max) {
    if ((a.length - b.length).abs() > max) return max + 1;
    final d = List.generate(a.length + 1, (_) => List<int>.filled(b.length + 1, 0));
    for (int i = 0; i <= a.length; i++) {
      d[i][0] = i;
    }
    for (int j = 0; j <= b.length; j++) {
      d[0][j] = j;
    }
    for (int i = 1; i <= a.length; i++) {
      for (int j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        var v = d[i - 1][j] + 1;
        if (d[i][j - 1] + 1 < v) v = d[i][j - 1] + 1;
        if (d[i - 1][j - 1] + cost < v) v = d[i - 1][j - 1] + cost;
        if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1] && d[i - 2][j - 2] + 1 < v) {
          v = d[i - 2][j - 2] + 1;
        }
        d[i][j] = v;
      }
    }
    return d[a.length][b.length];
  }

  /// TAG-153 (AIR-94, rule ج): a typo the TAG-126/TAG-149 rules do not take,
  /// in a long word: two neighbouring letters swapped when both words are
  /// [kTypoMinLength] letters or more («توفكيس» / «توفيكس»), or two letters
  /// off when both are [kTwoTyposMinLength] or more. No digits. A leading
  /// «ال» is not counted in the length and is not a letter off, so
  /// «المحلة» / «الحملة» (4 letters each without it) never pass, and
  /// «الشوكولاته» / «شوكولاته» do.
  static bool typoApart(String a, String b) {
    if (a == b) return false;
    if (_digits.hasMatch(a) || _digits.hasMatch(b)) return false;
    a = _withoutArticle(a);
    b = _withoutArticle(b);
    final shorter = a.length < b.length ? a.length : b.length;
    if (a == b) return shorter >= kTypoMinLength;
    if (shorter < kTypoMinLength) return false;
    final max = shorter >= kTwoTyposMinLength ? 2 : 1;
    return _editsUpTo(a, b, max) <= max;
  }

  static String _withoutArticle(String w) =>
      w.length > 4 && w.startsWith('ال') ? w.substring(2) : w;

  /// TAG-153 (AIR-94, rule ج): the usual word rules on lines whose numbers
  /// lost their unit, with [typoApart] as one more kind of one-word slip.
  static bool _typoOrBareNumber(List<String> line, List<String> cat) =>
      _wordsMatch(line, cat, typos: true);

  /// TAG-153 (AIR-94, rule د): the till wrote the brand and a common word
  /// before the product's own name, and the catalog name has neither
  /// («مكفتيز بسكويت جوي» for «جوي فادج البندق 6ق»).
  ///
  /// Up to [kMaxExtraLeadingWords] words at the START of the line are
  /// dropped when each one is, in the whole catalog [v], a common word
  /// ([CatalogVocabulary.common], exactly) or, for the line's first word
  /// only, a brand ([CatalogVocabulary.brands], exactly or one letter /
  /// [typoApart] off). The words left must:
  /// * start with the catalog name's own first word, exactly, with letters,
  ///   3 letters or more, and not a common word;
  /// * match the catalog name by the usual rules ([_typoOrBareNumber]), with
  ///   no slip left when the brand was already a slip;
  /// * be two words or more, or one word when the line is as long as the till
  ///   cut ([kTruncatedLineMinLength]): the product's own name was cut off.
  /// Extra words in the middle or at the end (a flavour, a size) are never
  /// dropped.
  static bool _extraLeadingWords(int printed, List<String> line, List<String> cat, CatalogVocabulary v) {
    if (cat.isEmpty || line.length < 2) return false;
    final head = cat.first;
    if (head.length < 3 || _digits.hasMatch(head) || v.common.contains(head)) return false;
    for (int drop = 1; drop <= kMaxExtraLeadingWords && drop < line.length; drop++) {
      final rest = line.sublist(drop);
      if (rest.first != head) continue;
      bool slip = false;
      bool ok = true;
      for (int k = 0; k < drop && ok; k++) {
        final w = line[k];
        if (cat.contains(w)) {
          ok = false;
        } else if (v.common.contains(w)) {
          continue;
        } else if (k == 0 && v.brands.contains(w)) {
          continue;
        } else if (k == 0 &&
            v.brands.any((b) => b != head && (oneLetterApart(w, b) || typoApart(w, b)))) {
          slip = true;
        } else {
          ok = false;
        }
      }
      if (!ok) continue;
      if (rest.length == 1) {
        if (printed >= kTruncatedLineMinLength) return true;
        continue;
      }
      if (_wordsMatch(rest, cat, fuzzyBudget: slip ? 0 : 1, typos: true)) return true;
    }
    return false;
  }

  /// The TAG-126/TAG-149 word rules. [fuzzyBudget] is how many words may be
  /// one letter or one vowel apart (one by default).
  static bool _wordsMatch(List<String> line, List<String> cat, {int fuzzyBudget = 1, bool typos = false}) {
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
          if (!used[c] &&
              (oneLetterApart(w, cat[c]) ||
                  (k > 0 && vowelApart(w, cat[c])) ||
                  // TAG-153 (AIR-94): only in the TAG-153 pass.
                  (typos && typoApart(w, cat[c])))) {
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
      if (foundFuzzy && ++fuzzy > fuzzyBudget) return false;
      used[found] = true;
    }
    return true;
  }

  /// TAG-151 (AIR-93, rule أ): the cashier cut the LAST word to one or two
  /// letters («ام اند ام شوكو تر» for «... شوكو تريت»). Allowed only when:
  /// * the line is at least [kTruncatedLineMinLength] characters long, the
  ///   width at which the till cuts, so the cut is real;
  /// * it has 3 words or more (counting the cut one), two of them whole words
  ///   with letters, and every other word matches a catalog word exactly (no
  ///   cut, no letter or vowel apart);
  /// * the cut word has no digit and starts a longer catalog word with no
  ///   digit that no other line word took.
  /// * TAG-158 (AIR-95 ج): [printed] is the line's length as printed
  ///   ([printedLength], symbols included), and one word with letters is
  ///   enough when 3 words or more come before the cut, both only when
  ///   [relaxed] (the extended pass of [nameMatches]).
  static bool _shortCutLastWord(List<String> line, List<String> cat, int printed, bool relaxed) {
    if (line.length < 3) return false;
    final joined = line.join(' ').length;
    final width = relaxed && printed > joined ? printed : joined;
    if (width < kTruncatedLineMinLength) return false;
    final last = line.last;
    if (last.isEmpty || last.length > 2 || _digits.hasMatch(last)) return false;
    // Whole words with letters, not only a number and a unit: two, or (TAG-158,
    // relaxed) one with 3 words or more before the cut («كوريل 1كجم 2 1 م»).
    final before = line.length - 1;
    final letterWords = line.take(before).where((w) => !_digits.hasMatch(w)).length;
    if (letterWords < 2 && !(relaxed && letterWords >= 1 && before >= 3)) return false;
    final used = List<bool>.filled(cat.length, false);
    for (int k = 0; k < line.length - 1; k++) {
      final c = _firstUnused(cat, used, (x) => x == line[k]);
      if (c < 0) return false;
      used[c] = true;
    }
    return _firstUnused(
          cat,
          used,
          (x) => x.length > last.length && !_digits.hasMatch(x) && x.startsWith(last),
        ) >=
        0;
  }

  /// TAG-151 (AIR-93, rule ب): the till split one word in two («تود اى» for
  /// «توداى»). Two neighbouring words, one of them two letters or fewer and
  /// neither with a digit, joined without the space equal a catalog word of 4
  /// letters or more exactly, and the joined line keeps two words with
  /// letters (so «170 ج.م» never becomes «170 جم»). The joined line is then judged by the usual rules with no
  /// letter or vowel slip left (the join is the line's one allowance), and
  /// with no one/two-letter cut (rule أ is used with a join only in the last pass
  /// of [candidates], [splitWordWithCut]).
  static bool _mergedSplitWord(List<String> line, List<String> cat) {
    for (int i = 0; i + 1 < line.length; i++) {
      final a = line[i];
      final b = line[i + 1];
      if (a.length > 2 && b.length > 2) continue;
      if (_digits.hasMatch(a) || _digits.hasMatch(b)) continue;
      final joined = '$a$b';
      // A real word (4 letters or more), not a unit like «ج م» → «جم».
      if (joined.length < 4 || !cat.contains(joined)) continue;
      final merged = [...line.sublist(0, i), joined, ...line.sublist(i + 2)];
      if (merged.where((w) => !_digits.hasMatch(w)).length < 2) continue;
      if (_wordsMatch(merged, cat, fuzzyBudget: 0)) return true;
    }
    return false;
  }

  static bool _gluable(String w) => w.length >= kGluedWordMinLength && !_digits.hasMatch(w);

  /// TAG-167 (AIR-97): two neighbouring words, each [kGluedWordMinLength]
  /// letters or more with no digit, printed as one word by the till
  /// («فريروروشيه» for «فريرو روشيه») or by the catalog («مكفتيزبسكويت» for
  /// «مكفتيز بسكويت»). The two are joined on the side that has them apart and
  /// must equal the other side's word exactly. Then the usual word rules with
  /// NO letter or vowel slip left: a word cut to 3 letters or more still
  /// matches, a one/two-letter cut does not. The line must keep another word
  /// with 3 letters or more: a brand alone, or with a number only
  /// («فريروروشيه 100»), names no product.
  ///
  /// Used only by the last pass of [candidates].
  static bool gluedWordsMatch(String lineName, String catalogName) {
    final line = _bareNumbers(_words(lineName));
    final cat = _bareNumbers(_words(catalogName));
    bool hasOtherWord(List<String> words, int glued) {
      for (int k = 0; k < words.length; k++) {
        if (k != glued && words[k].length >= 3 && !_digits.hasMatch(words[k])) return true;
      }
      return false;
    }

    // The till glued two catalog words.
    for (int j = 0; j + 1 < cat.length; j++) {
      if (!_gluable(cat[j]) || !_gluable(cat[j + 1])) continue;
      final at = line.indexOf('${cat[j]}${cat[j + 1]}');
      if (at < 0 || !hasOtherWord(line, at)) continue;
      if (_wordsMatch(line, _joinAt(cat, j), fuzzyBudget: 0)) return true;
    }
    // The catalog glued two words of the line.
    for (int i = 0; i + 1 < line.length; i++) {
      if (!_gluable(line[i]) || !_gluable(line[i + 1])) continue;
      if (!cat.contains('${line[i]}${line[i + 1]}')) continue;
      final joined = _joinAt(line, i);
      if (!hasOtherWord(joined, i)) continue;
      if (_wordsMatch(joined, cat, fuzzyBudget: 0)) return true;
    }
    return false;
  }

  /// [words] with the words at [i] and [i] + 1 joined into one.
  static List<String> _joinAt(List<String> words, int i) =>
      [...words.sublist(0, i), '${words[i]}${words[i + 1]}', ...words.sublist(i + 2)];

  /// TAG-170 (AIR-98): the last word cut to two letters together with one
  /// vowel slip («توينكز شوكولاتة سو» for «توينكز شكولاتة سوبر 10ج»). Each of
  /// the two is accepted alone by the older rules, never both. Allowed only
  /// when:
  /// * the printed line ([printedLength]) is at least [kTruncatedLineMinLength]
  ///   long and has 3 words or more, two of them with letters before the cut;
  /// * the last word is exactly two letters with no digit (one letter starts
  ///   too many words);
  /// * exactly one word is [vowelApart] from its catalog word: not the first
  ///   word (the brand), [kCutVowelMinLength] letters or more on both sides,
  ///   no digit;
  /// * every other word matches a catalog word exactly.
  ///
  /// Matching order: the exact words take their catalog words first, then the
  /// vowel word, then the cut word, each from what is left, so the slip never
  /// takes a word another line word equals.
  ///
  /// The words are compared as read: numbers glued to letters are NOT split
  /// ([splitGluedNumbers]) and the one-word relaxation of AIR-95 ج does not
  /// apply, since the slip is already this line's allowance. Used only by the
  /// last pass of [candidates], which also asks for a single product.
  static bool cutWithVowelSlip(String lineName, String catalogName) {
    final line = _words(lineName);
    final cat = _words(catalogName);
    if (line.length < 3 || printedLength(lineName) < kTruncatedLineMinLength) return false;
    final last = line.last;
    if (last.length != 2 || _digits.hasMatch(last)) return false;
    final before = line.sublist(0, line.length - 1);
    if (before.where((w) => !_digits.hasMatch(w)).length < 2) return false;

    final used = List<bool>.filled(cat.length, false);
    int slip = -1;
    for (int k = 0; k < before.length; k++) {
      final c = _firstUnused(cat, used, (x) => x == before[k]);
      if (c >= 0) {
        used[c] = true;
      } else if (k == 0 || slip >= 0) {
        return false;
      } else {
        slip = k;
      }
    }
    if (slip < 0) return false;
    bool maySlip(String w) => w.length >= kCutVowelMinLength && !_digits.hasMatch(w);
    final word = before[slip];
    if (!maySlip(word)) return false;
    // Any unused word one vowel apart that still leaves one for the cut.
    for (int c = 0; c < cat.length; c++) {
      if (used[c] || !maySlip(cat[c]) || !vowelApart(word, cat[c])) continue;
      used[c] = true;
      final cut = _firstUnused(
        cat,
        used,
        (x) => x.length > last.length && !_digits.hasMatch(x) && x.startsWith(last),
      );
      if (cut >= 0) return true;
      used[c] = false;
    }
    return false;
  }

  /// TAG-202 (AIR-101): one word split in two by the till together with a last
  /// word cut to two letters («هو هوز كينج غير مغ» for «هوهوز كينج غير مغطى
  /// شوكولاته»). Each of the two is accepted alone by the TAG-151 rules, never
  /// both. Allowed only when:
  /// * two neighbouring words, one of them two letters or fewer and neither
  ///   with a digit, joined equal a catalog word of 4 letters or more exactly
  ///   (as [_mergedSplitWord]); the cut word is never part of the join;
  /// * the last word is exactly two letters with no digit (one letter starts
  ///   too many words);
  /// * the joined line passes [_shortCutLastWord] with none of the TAG-158
  ///   relaxation: [kTruncatedLineMinLength] long after the join, 3 words or
  ///   more, two of them with letters before the cut, and every word before
  ///   the cut matches a catalog word exactly.
  ///
  /// Used only by the last pass of [candidates], which also asks for a single
  /// product.
  static bool splitWordWithCut(String lineName, String catalogName) {
    final line = _words(lineName);
    final cat = _words(catalogName);
    if (line.length < 4 || line.last.length != 2) return false;
    // i + 1 stops before the last word: the cut word is never joined.
    for (int i = 0; i + 2 < line.length; i++) {
      final a = line[i];
      final b = line[i + 1];
      if (a.length > 2 && b.length > 2) continue;
      if (_digits.hasMatch(a) || _digits.hasMatch(b)) continue;
      final joined = '$a$b';
      if (joined.length < 4 || !cat.contains(joined)) continue;
      final merged = _joinAt(line, i);
      if (_shortCutLastWord(merged, cat, 0, false)) return true;
    }
    return false;
  }

  /// TAG-203 (AIR-102): a number and «ق», glued or apart, at [i] of [words]:
  /// the number and how many words it takes, or null. With [full] the piece
  /// word must be «قطعه» or «قطع» (the catalog side), else «ق» (the line).
  static (String, int)? _pieceCount(List<String> words, int i, {required bool full}) {
    bool isPiece(String w) => full ? (w == 'قطعه' || w == 'قطع') : w == 'ق';
    final m = RegExp(r'^(\d+)(.*)$').firstMatch(words[i]);
    if (m == null) return null;
    final unit = m.group(2)!;
    if (isPiece(unit)) return (m.group(1)!, 1);
    if (unit.isEmpty && i + 1 < words.length && isPiece(words[i + 1])) return (m.group(1)!, 2);
    return null;
  }

  static final RegExp _bareNumber = RegExp(r'^\d+$');

  /// «2ق+»: a count with an offer cut after it.
  static final RegExp _countWithOffer = RegExp(r'\d\s*ق\s*\+');

  /// [words] with every piece count of one kind ([_pieceCount]) as one word,
  /// «2#», which no other word can equal. A bare number right before the count
  /// is part of an offer («8+2 قطع»), so it stays in the word: «8+2#» is not
  /// «2#».
  static List<String> _withPieceCounts(List<String> words, {required bool full}) {
    final out = <String>[];
    for (int i = 0; i < words.length; i++) {
      final count = _pieceCount(words, i, full: full);
      if (count == null) {
        out.add(words[i]);
        continue;
      }
      final offer = i > 0 && _bareNumber.hasMatch(words[i - 1]);
      out.add(offer ? '${out.removeLast()}+${count.$1}#' : '${count.$1}#');
      i += count.$2 - 1;
    }
    return out;
  }

  /// TAG-203 (AIR-102): the till wrote «قطعة» as «ق» after its number
  /// («اونيرو كوكيز 2 ق» for «اونيرو كوكيز 2 قطعة - شوكولاتة»). Allowed only
  /// when:
  /// * the line has a number followed by «ق» («2 ق» or «2ق»), and the catalog
  ///   name has the SAME number followed by «قطعة» or «قطع»; a «ق» with no
  ///   number before it, or any other cut word, is not touched;
  /// * no «+» follows the count on the line: «اوريو بسكويت 2ق+» is an offer
  ///   pack («2ق+1 مجانا»), another product; and a count that ends an offer
  ///   («8+2 قطع») equals only the same offer;
  /// * every other word of the line matches a catalog word exactly, with no
  ///   cut and no letter slip, and two of them are words of 3 letters or more
  ///   with no digit (a brand alone names no product).
  ///
  /// The line often has no flavour, so several products may match; [choose]
  /// then asks that all of them are listed in the same rules. Used only by the
  /// last pass of [candidates].
  static bool pieceCountMatches(String lineName, String catalogName) {
    if (_countWithOffer.hasMatch(englishDigits(lineName))) return false;
    final line = _withPieceCounts(_words(lineName), full: false);
    if (!line.any((w) => w.endsWith('#'))) return false;
    if (line.where((w) => w.length >= 3 && !_digits.hasMatch(w)).length < 2) return false;
    final cat = _withPieceCounts(_words(catalogName), full: true);
    final used = List<bool>.filled(cat.length, false);
    for (final w in line) {
      final c = _firstUnused(cat, used, (x) => x == w);
      if (c < 0) return false;
      used[c] = true;
    }
    return true;
  }

  static int _firstUnused(List<String> cat, List<bool> used, bool Function(String) test) {
    for (int c = 0; c < cat.length; c++) {
      if (!used[c] && test(cat[c])) return c;
    }
    return -1;
  }

  /// Distinct barcodes of the catalog products that [lineName] names.
  ///
  /// TAG-153 (AIR-94): the catalog's own words ([CatalogVocabulary]) let a
  /// line lead with an extra brand or common word; pass [vocabulary] when
  /// calling for many lines of the same catalog, so it is built once.
  ///
  /// TAG-158 (AIR-95 أ): with [includeNoBarcode], a matching product that has
  /// no barcode is returned too, as [kNoBarcodeCandidatePrefix] + its name
  /// (sorted after every barcode). The vocabulary is built from the products
  /// with a barcode only, as on the server. With [extended] (AIR-95 ب/ج) and
  /// no candidate by the older rules, the extended rules of [nameMatches] are
  /// tried on the whole catalog. TAG-167 (AIR-97): only when those give none
  /// either, [gluedWordsMatch] is tried on the whole catalog. TAG-170 (AIR-98):
  /// last of all [cutWithVowelSlip], kept only when it gives a single
  /// candidate. TAG-202 (AIR-101): then [splitWordWithCut], under the same
  /// single-candidate condition, and last TAG-203 (AIR-102):
  /// [pieceCountMatches], which may give several (flavours of one item). The
  /// single-candidate condition is counted here, on the returned keys: two rows with the
  /// same barcode are one candidate, a product with no barcode counts as its
  /// own. So a caller that asks for [extended] without [includeNoBarcode]
  /// would not see the no-barcode products in that count.
  static List<String> candidates(
    String lineName,
    Iterable<CatalogProductRef> catalog, {
    CatalogVocabulary? vocabulary,
    bool includeNoBarcode = false,
    bool extended = false,
  }) {
    final items = catalog is List<CatalogProductRef> ? catalog : catalog.toList();
    final vocab = vocabulary ??
        CatalogVocabulary.of([
          for (final c in items)
            if (c.barcode.trim().isNotEmpty) c.name,
        ]);
    List<String> pass(bool Function(String catalogName) matches) {
      final out = <String>{};
      for (final item in items) {
        final barcode = item.barcode.trim();
        final name = item.name.trim();
        if (name.isEmpty) continue;
        if (barcode.isEmpty && !includeNoBarcode) continue;
        if (matches(item.name)) {
          out.add(barcode.isNotEmpty ? barcode : '$kNoBarcodeCandidatePrefix$name');
        }
      }
      return out.toList()..sort();
    }

    final first = pass((name) => nameMatches(lineName, name, vocabulary: vocab));
    // TAG-158 (AIR-95 ب/ج): the extended rules only for a line that names no
    // product at all by the TAG-153 rules, so a line that had candidates keeps
    // exactly the same ones.
    if (first.isNotEmpty || !extended) return first;
    final second = pass((name) => nameMatches(lineName, name, vocabulary: vocab, extended: true));
    // TAG-167 (AIR-97): glued words, for the same reason only when the whole
    // line still names nothing.
    if (second.isNotEmpty) return second;
    final glued = pass((name) => gluedWordsMatch(lineName, name));
    if (glued.isNotEmpty) return glued;
    // TAG-170 (AIR-98): a cut word with a vowel slip, for one product only.
    final cut = pass((name) => cutWithVowelSlip(lineName, name));
    if (cut.isNotEmpty) return cut.length == 1 ? cut : const [];
    // TAG-202 (AIR-101): a split word with a cut word, for one product only.
    final split = pass((name) => splitWordWithCut(lineName, name));
    if (split.isNotEmpty) return split.length == 1 ? split : const [];
    // TAG-203 (AIR-102): «2 ق» for «2 قطعة».
    return pass((name) => pieceCountMatches(lineName, name));
  }

  /// TAG-204 (AIR-103): the products [lineName] is a close reading of, as
  /// [candidates] keys (products with no barcode included). Ask only for a line
  /// with no [candidates] at all.
  ///
  /// The cheapest product and every other one within [kCloseGuessMargin] of it
  /// are returned, so [choose] refuses the line when the guess is not clear
  /// between a product of the offer and one outside it.
  static List<String> guesses(
    String lineName,
    Iterable<CatalogProductRef> catalog, {
    required CatalogVocabulary vocabulary,
  }) {
    // An offer pack («3ق +») is another product, as in [pieceCountMatches].
    if (_countWithOffer.hasMatch(englishDigits(lineName))) return const [];
    final read = withoutStrayDigit(lineName);
    final line = CloseGuessWords.of(splitGluedNumbers(_words(read)));
    final printed = printedLength(read);
    final costs = <String, double>{};
    var best = double.infinity;
    for (final item in catalog) {
      final name = item.name.trim();
      if (name.isEmpty) continue;
      final cost = closeGuessCost(
        line,
        CloseGuessWords.of(splitGluedNumbers(_words(name))),
        printedLength: printed,
        common: vocabulary.common,
      );
      if (cost == null) continue;
      final barcode = item.barcode.trim();
      final key = barcode.isNotEmpty ? barcode : '$kNoBarcodeCandidatePrefix$name';
      final before = costs[key];
      if (before == null || cost < before) costs[key] = cost;
      if (cost < best) best = cost;
    }
    return [
      for (final e in costs.entries)
        if (e.value <= best + kCloseGuessMargin) e.key,
    ]..sort();
  }

  /// TAG-158: the catalog name in a no-barcode [candidates] key, or null for a
  /// barcode.
  static String? noBarcodeName(String candidate) => candidate.startsWith(kNoBarcodeCandidatePrefix)
      ? candidate.substring(kNoBarcodeCandidatePrefix.length)
      : null;

  /// The barcode to give a line with [candidates], or null.
  ///
  /// [rulesListing] returns, for one barcode, the ids of the offer rules that
  /// list it. A candidate listed in no rule is never used, and several
  /// candidates must be listed in exactly the same rules. The first candidate
  /// (smallest barcode, or a no-barcode key only when no barcode is left) is
  /// returned.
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
