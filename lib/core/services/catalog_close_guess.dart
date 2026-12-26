/// TAG-204 (AIR-103): the best guess for a receipt line that names no catalog
/// product by any rule of `catalog_barcode_fill.dart`.
///
/// The older rules each take ONE kind of slip (a cut word, a split word, one
/// letter off...). A till cut plus a misread letter, or two misread words, then
/// name nothing and a deserving receipt is refused. This last step adds up the
/// cost of every slip in the line and accepts a small total
/// ([kCloseGuessBudget]), whatever the mix.
///
/// It is not a similarity score over the whole name. What keeps other products
/// out:
/// * EVERY word of the line must be explained by a word of the name. A word
///   the name does not have (another flavour: «كراميل», another product:
///   «مورو», «ديلايت») refuses the product, however alike the rest is;
/// * the line must start with the product's own first word (the brand);
/// * numbers match exactly. Only a bare number that the till cut at the end of
///   a full-width line may miss its last digit («سنيكرز منتشيرز 15» for
///   150جم), and a piece count («2 ق») never matches the second half of
///   «8+2 قطع». One more digit read after the count («2 ق 2») is
///   dropped first ([withoutStrayDigit]);
/// * short words (3 letters or fewer) match exactly, except one letter of a
///   brand written as three or more initials, with one more word of the line
///   («مي دي ام شوكولاته» for «سي دي ام شوكولاته»). A last word cut to one
///   letter counts only when the rest of the line is the product's words but
///   for long vowels («جلكسي شوكولاته ب» for «جلاكسي شيكولاتة بالحليب»). Only
///   the last letter of a last word the till cut to two or three may be wrong,
///   after two of the product's own words.
///
/// functions/receipt_catalog.js has the same rules (closeGuessCost); both are
/// tested on test/fixtures/close_guess_parity.json. Change them together.
library;

/// Most the slips of one line may cost together. A wrong letter costs 1; a
/// long vowel (ا و ي ه) or two letters that differ in their dots only (ب ت ث
/// ن ي، ر ز، س ش) 0.5; two neighbours swapped 0.75.
const double kCloseGuessBudget = 2.25;

/// Products this much more expensive than the best one are not candidates.
/// Everything closer stays, so the caller refuses the line when the guess is
/// not clear between a product of the offer and another one.
const double kCloseGuessMargin = 1;

/// Shortest printed line whose last word may be cut to two letters.
const int kCloseGuessCutWidth = 17;

/// Shortest printed line whose last number may miss its last digit.
const int kCloseGuessCutNumberWidth = 16;

/// Shortest printed line whose last word may be cut to one letter, or to three
/// with the first one misread: a full-width line (17) that lost one letter in
/// the reading.
const int kCloseGuessShortCutWidth = 16;

/// Fewest letters of a brand written as initials («سي دي ام») that may have one
/// wrong letter.
const int kCloseGuessInitialsLength = 6;

const Set<String> _pieceWords = {'ق', 'قطع', 'قطعه'};
const Set<String> _units = {
  'جم', 'جرام', 'جرامات', 'جرا', 'جر', 'ج', 'g', 'gm', 'gr', 'grm', //
  'مل', 'ml', 'لتر', 'l',
};
/// One letter never stands for these: «جلاكسي شيكولاته م» is almost always
/// «ميلك», not «مينى».
const Set<String> _sizeWords = {'ميني', 'مينيز'};

const String _vowels = 'اويه';

/// Letters that differ in their dots only.
const List<String> _sameShape = ['بتثني', 'جحخ', 'دذ', 'رز', 'سش', 'صض', 'طظ', 'عغ', 'فق'];

/// Letter code to its group in [_sameShape] (1 and up).
final Map<int, int> _shapeOf = {
  for (int g = 0; g < _sameShape.length; g++)
    for (final u in _sameShape[g].codeUnits) u: g + 1,
};

final RegExp _numberAndUnit = RegExp(r'^(\d+)([^\d]*)$');

/// The words of one name or line, ready for [closeGuessCost].
class CloseGuessWords {
  final List<String> words;

  /// Whether the last word is a number printed with no unit.
  final bool endsWithBareNumber;

  const CloseGuessWords._(this.words, this.endsWithBareNumber);

  /// [normalized] are the words of `CatalogBarcodeFill.normalize`, numbers
  /// already split from the letters glued before them. Weight and volume units
  /// are dropped, and a piece count («2 ق», «2 قطعة») is one word, `2#`. A piece
  /// count right after another number («8+2 قطع») is `+2#`, which no line word
  /// equals unless it is printed the same way.
  factory CloseGuessWords.of(List<String> normalized) {
    final out = <String>[];
    var endsBare = false;
    for (int i = 0; i < normalized.length; i++) {
      final m = _numberAndUnit.firstMatch(normalized[i]);
      if (m == null) {
        out.add(normalized[i]);
        endsBare = false;
        continue;
      }
      final afterNumber = i > 0 && _startsWithDigit(normalized[i - 1]) ||
          i > 1 && _pieceWords.contains(normalized[i - 1]) && _startsWithDigit(normalized[i - 2]);
      var unit = m.group(2)!;
      endsBare = unit.isEmpty;
      if (unit.isEmpty && i + 1 < normalized.length) {
        final next = normalized[i + 1];
        if (_units.contains(next) || _pieceWords.contains(next)) {
          unit = next;
          endsBare = false;
          i++;
        }
      }
      if (_pieceWords.contains(unit)) {
        out.add('${afterNumber ? '+' : ''}${m.group(1)}#');
      } else {
        out.add(m.group(1)!);
        if (unit.isNotEmpty && !_units.contains(unit)) out.add(unit);
      }
    }
    return CloseGuessWords._(out, endsBare);
  }
}

bool _startsWithDigit(String w) => w.isNotEmpty && w.codeUnitAt(0) >= 0x30 && w.codeUnitAt(0) <= 0x39;

bool _hasDigit(String w) {
  for (final u in w.codeUnits) {
    if (u >= 0x30 && u <= 0x39) return true;
  }
  return false;
}

final Set<int> _vowelCodes = _vowels.codeUnits.toSet();

double _gap(int c) => _vowelCodes.contains(c) ? 0.5 : 1;

double _change(int a, int b) {
  if (a == b) return 0;
  if (_vowelCodes.contains(a) && _vowelCodes.contains(b)) return 0.5;
  final shape = _shapeOf[a];
  return shape != null && shape == _shapeOf[b] ? 0.5 : 1;
}

const double _tooFar = 99;

/// What it costs to read [name] as [read]. With [cut], the cheapest start of
/// [name] (two letters or more) instead of the whole word.
double _wordCost(String read, String name, {bool cut = false}) {
  final n = read.length, m = name.length;
  if (n - m > 4 || (!cut && m - n > 4)) return _tooFar;
  var before = List<double>.filled(m + 1, 0);
  var above = List<double>.filled(m + 1, 0);
  var row = List<double>.filled(m + 1, 0);
  for (int j = 1; j <= m; j++) {
    above[j] = above[j - 1] + _gap(name.codeUnitAt(j - 1));
  }
  for (int i = 1; i <= n; i++) {
    final r = read.codeUnitAt(i - 1);
    row[0] = above[0] + _gap(r);
    var least = row[0];
    for (int j = 1; j <= m; j++) {
      final t = name.codeUnitAt(j - 1);
      var v = above[j - 1] + _change(r, t);
      final drop = above[j] + _gap(r);
      final add = row[j - 1] + _gap(t);
      if (drop < v) v = drop;
      if (add < v) v = add;
      if (i > 1 && j > 1 && r == name.codeUnitAt(j - 2) && read.codeUnitAt(i - 2) == t) {
        final swap = before[j - 2] + 0.75;
        if (swap < v) v = swap;
      }
      row[j] = v;
      if (v < least) least = v;
    }
    // No word may cost more than 2 ([_wordLimit]); a swap looks one row back.
    if (least > 3) return _tooFar;
    final spare = before;
    before = above;
    above = row;
    row = spare;
  }
  if (!cut) return above[m];
  var best = _tooFar;
  for (int j = 2; j <= m; j++) {
    if (above[j] < best) best = above[j];
  }
  return best;
}

String _consonants(String w) =>
    String.fromCharCodes(w.codeUnits.where((c) => !_vowelCodes.contains(c)));

/// The same word but for long vowels («جلكسي» / «جلاكسي»).
bool _vowelsApart(String a, String b) => a == b || _consonants(a) == _consonants(b);

final RegExp _strayDigit = RegExp(r'([0-9٠-٩]\s*(?:ق|قطع|قطعة|قطعه))\s+[1-9١-٩]\s*$');

/// [line] without one more digit read after its piece count: «كوكيز 2 ق 2» is
/// «كوكيز 2 ق» (the next column of the receipt, or a digit the reading made
/// up). «2ق*5» and «2ق +1» are other packs and stay as they are.
String withoutStrayDigit(String line) => line.replaceFirstMapped(_strayDigit, (m) => m.group(1)!);

/// The most one word may cost, by the length of the shorter word.
double _wordLimit(int length) => length <= 3
    ? 0
    : length == 4
        ? 0.5
        : length <= 7
            ? 1
            : length <= 9
                ? 1.5
                : 2;

/// The most the start of a cut word may cost, by the letters left of it, or
/// null when the word is too short to be a cut word with a slip.
double _cutLimit(int length) => length >= 6
    ? 1
    : length == 5
        ? 0.5
        : 0;

/// The first three words as one («سيديام») when each has 3 letters or fewer and
/// they have [kCloseGuessInitialsLength] or more together, otherwise null.
String? _initials(List<String> words) {
  if (words.length < 3) return null;
  for (int i = 0; i < 3; i++) {
    if (words[i].length > 3 || _hasDigit(words[i])) return null;
  }
  final joined = '${words[0]}${words[1]}${words[2]}';
  return joined.length >= kCloseGuessInitialsLength ? joined : null;
}

String _withoutArticle(String w) => w.length > 4 && w.startsWith('ال') ? w.substring(2) : w;

/// What it costs to read the catalog name [name] as the receipt line [line], or
/// null when the line is not a close reading of it. [printedLength] is the
/// line's length on the paper; [common] are the words several brands share
/// (`CatalogVocabulary.common`).
double? closeGuessCost(
  CloseGuessWords line,
  CloseGuessWords name, {
  required int printedLength,
  required Set<String> common,
}) {
  final words = line.words;
  final cat = name.words;
  if (words.length < 2 || cat.isEmpty || _hasDigit(words.first)) return null;
  // «بسكويت كادبورى فينجرز»: the brand is the second word, so one more word
  // of the product itself must be on the line.
  final genericHead = common.contains(cat.first);
  final ownNeeded = genericHead ? 2 : 1;
  final used = List<bool>.filled(cat.length, false);
  double? best;

  // Every word of the name before [c] is on the line, so [c] is the next one.
  bool follows(int c) {
    for (int i = 0; i < used.length; i++) {
      if (used[i] != (i < c)) return false;
    }
    return true;
  }

  void go(int k, double cost, int own, int matched, bool vowelsOnly) {
    if (cost > kCloseGuessBudget || (best != null && cost >= best!)) return;
    if (k == words.length) {
      if (own >= ownNeeded && matched >= 2) best = cost;
      return;
    }
    final w = words[k];
    final last = k == words.length - 1;
    void take(int c, double extra,
        {bool isOwn = false, int nameWords = 1, int lineWords = 1, bool sameButVowels = false}) {
      used.fillRange(c, c + nameWords, true);
      go(k + lineWords, cost + extra, own + (isOwn ? 1 : 0), matched + nameWords, vowelsOnly && sameButVowels);
      used.fillRange(c, c + nameWords, false);
    }

    // A brand written as initials, exact or with one wrong letter. Every other
    // word still has to match, so the initials alone name nothing.
    if (k == 0 && words.length > 3) {
      final read = _initials(words), full = _initials(cat);
      if (read != null && full != null && read.length == full.length) {
        final slip = _wordCost(read, full);
        if (slip <= 1) {
          take(0, slip == 0 ? 0 : slip + 0.25, isOwn: true, nameWords: 3, lineWords: 3, sameButVowels: slip == 0);
        }
      }
    }

    if (_hasDigit(w)) {
      for (int c = 0; c < cat.length; c++) {
        if (used[c]) continue;
        // «2» may leave out the «قطعة» of «2 قطعة», never the other way.
        if (cat[c] == w || cat[c] == '$w#') {
          take(c, 0, sameButVowels: true);
        } else if (last &&
            line.endsWithBareNumber &&
            k >= 2 &&
            w.length >= 2 &&
            printedLength >= kCloseGuessCutNumberWidth &&
            cat[c].length == w.length + 1 &&
            !cat[c].endsWith('#') &&
            cat[c].startsWith(w)) {
          take(c, 0.5);
        }
      }
      return;
    }
    final next = last || _hasDigit(words[k + 1]) ? null : words[k + 1];
    for (int c = 0; c < cat.length; c++) {
      if (used[c] || _hasDigit(cat[c])) continue;
      if (k == 0 && c != 0 && !(genericHead && c == 1)) continue;
      final t = cat[c];
      final isOwn = t.length >= 3 && !common.contains(t);
      if (w == t) {
        take(c, 0, isOwn: isOwn, sameButVowels: true);
      } else {
        final read = _withoutArticle(w);
        final full = _withoutArticle(t);
        final cost1 = _wordCost(read, full);
        if (cost1 <= _wordLimit(read.length < full.length ? read.length : full.length)) {
          take(c, cost1, isOwn: isOwn, sameButVowels: _vowelsApart(read, full));
        }
        // The next word of the name, cut to one letter («جلكسي شوكولاته ب»;
        // only when nothing but long vowels differs before it) or to three with
        // the first one misread («توفيكس اكليرز شوف» for «توفى»).
        if (last &&
            own >= 1 &&
            matched >= 2 &&
            printedLength >= kCloseGuessShortCutWidth &&
            t.length > 3 &&
            follows(c)) {
          final head = w.codeUnitAt(0);
          if (w.length == 1 &&
              vowelsOnly &&
              !_sizeWords.contains(t) &&
              t.startsWith(w) &&
              !_vowelCodes.contains(head)) {
            take(c, 0.5);
          }
          if (w.length == 3 &&
              head != t.codeUnitAt(0) &&
              !_vowelCodes.contains(head) &&
              t.substring(1, 3) == w.substring(1)) {
            take(c, 1);
          }
        }
        // The till cut the last word to two or three letters and its last letter
        // was misread («مع» for «محشو», «توك» for «توفى»). Only after two of the
        // product's own words, so a brand and «شيكولاته» are not enough.
        if (last &&
            own >= 2 &&
            (read.length == 2 || read.length == 3) &&
            printedLength >= kCloseGuessCutWidth &&
            full.length > read.length &&
            full.startsWith(read.substring(0, read.length - 1)) &&
            !full.startsWith(read)) {
          take(c, 1);
        }
        // A cut word. The first word (the brand) is never a cut one.
        if (k > 0 && read.length < full.length) {
          if (read.length >= 3) {
            final cut = _wordCost(read, full, cut: true);
            if (cut <= _cutLimit(read.length)) take(c, cut + 0.1, isOwn: isOwn && read.length >= 4);
          } else if (last &&
              read.length == 2 &&
              printedLength >= kCloseGuessCutWidth &&
              full.startsWith(read)) {
            take(c, 0.5);
          }
        }
      }
      // Two neighbouring words of the name, printed as one or read as two.
      if (c + 1 < cat.length && !used[c + 1] && !_hasDigit(cat[c + 1])) {
        final both = '$t${cat[c + 1]}';
        if (w.length >= 6) {
          final glued = _wordCost(w, both);
          if (glued <= 1) take(c, glued + 0.25, isOwn: true, nameWords: 2);
        }
        if (next != null && both.length >= 6 && w.length + next.length >= 6) {
          final pair = _wordCost('$w$next', both);
          if (pair > 0 && pair <= 1) take(c, pair + 0.25, isOwn: true, nameWords: 2, lineWords: 2);
        }
      }
      // One word of the name, printed as two (whole, or cut at the line's end).
      if (next != null && w != t && t.length >= 5 && w.length + next.length >= 5) {
        final joined = '$w$next';
        final split = _wordCost(joined, t);
        if (split <= (joined.length >= 8 ? 1 : 0.5)) {
          take(c, split + 0.25, isOwn: isOwn, lineWords: 2);
        } else if (k + 2 == words.length && t.startsWith(joined)) {
          take(c, 0.5, lineWords: 2);
        }
      }
    }
  }

  go(0, 0, 0, 0, true);
  return best;
}
