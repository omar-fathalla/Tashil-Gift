// TAG-151 (AIR-93): the Fathalla tills cut an item name at about 17-18
// characters, so the last word comes out as one or two letters («شوكو تر» for
// «شوكو تريت»), or split one word in two («تود اى» for «توداى»). The catalog
// fill must still give such a line its barcode, without opening the door to
// wrong matches.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

// Campaign «مهرجان السعاده» items as quoted in TAG-151 (17/12). The ticket
// shortens some names with «…»; the words after it are written out here as
// the ticket's own table implies.
const _mmTreat = 'ام اند ام شوكو تريت باج 82جم';
const _todaySouffle = 'توداى كيك سوفليه بصوص الشوكولاتة 1ق';
const _celebrations = 'سليبرشنز تشكيلة من الشوكولاتة 550g';
const _mmPeanut = 'ام اند امز فول سودانى مغطى بالشوكولاتة 150جم';
const _mcvities = 'مكفيتيز بسكويت مينيز بالشوكولاتة';
const _mmChoco150 = 'ام اند امز شيكولاتة 150جم';
const _oreo = 'اوريو بسكويت بطعم الشوكولاتة5ق+1 مجانا 48 جم';

ExtractedProductItem _line(String name, double price) =>
    ExtractedProductItem(name: name, price: price, quantity: 1, isTargetCompany: true, barcode: '');

PromotionalRuleItem _rule(String id, List<String> barcodes, List<String> names, {double minSpend = 375}) =>
    PromotionalRuleItem.fromMap({
      'id': id,
      'ruleTitle': 'اشتري ب $minSpend من الاصناف المختارة',
      'triggerProduct': 'الاصناف المختارة',
      'conditionType': 'by_spend',
      'minSpend': minSpend,
      'minQuantity': 1,
      'selectedBarcodes': barcodes,
      'selectedProductNames': names,
      'matchBrandWords': false,
      'rewardType': 'voucher',
      'rewardValue': '50',
      'rewardAmount': 50,
    });

bool _eligible(List<ExtractedProductItem> lines, List<PromotionalRuleItem> rules) =>
    PromotionalRuleMatcher.matchAllWithMultipliers(
      extractedProducts: lines,
      promotionalRules: rules,
      allowCampaignMultipliers: false,
      capSpendToAiTotal: false,
      spendLadderMode: 'exclusive',
    ).isNotEmpty;

void main() {
  group('TAG-151 the five lines of the ticket', () {
    test('a last word cut to one or two letters', () {
      expect(CatalogBarcodeFill.nameMatches('ام اند ام شوكو تر', _mmTreat), isTrue);
      expect(CatalogBarcodeFill.nameMatches('سليبرشنز تشكيلة م', _celebrations), isTrue);
      expect(CatalogBarcodeFill.nameMatches('ام اند امز فول سو', _mmPeanut), isTrue);
    });

    test('a last word cut to 3 letters or more (TAG-126 rule, kept)', () {
      expect(CatalogBarcodeFill.nameMatches('مكفيتيز بسكويت ميني', _mcvities), isTrue);
    });

    test('a word split in two by the till', () {
      expect(CatalogBarcodeFill.nameMatches('تود اى كيك سوفليه', _todaySouffle), isTrue);
      expect(CatalogBarcodeFill.nameMatches('تود ى كيك سوفليه', 'تودى كيك سوفليه'), isTrue);
    });
  });

  group('TAG-151 wrong matches stay out', () {
    test('another product of the same brand', () {
      expect(CatalogBarcodeFill.nameMatches('ام اند ام شوكو تر', _mmChoco150), isFalse);
      expect(CatalogBarcodeFill.nameMatches('ام اند امز فول سو', _mmChoco150), isFalse);
    });

    test('a cut word in the middle of the line', () {
      expect(CatalogBarcodeFill.nameMatches('ام اند ام تر شوكو باج', _mmTreat), isFalse);
      expect(CatalogBarcodeFill.nameMatches('سليبرشنز م تشكيلة الشوكولاتة', _celebrations), isFalse);
    });

    test('a short line was not cut by the till', () {
      // 16 characters: below the cut width, so «بس» is not taken as a cut.
      expect(CatalogBarcodeFill.nameMatches('لواكر جاردينا بس', 'لواكر جاردينا بسكويت ويفر بالبندق 125جم'), isFalse);
      expect(CatalogBarcodeFill.nameMatches('كيك تر', _mmTreat), isFalse);
      expect(CatalogBarcodeFill.nameMatches('شوكو تر', _mmTreat), isFalse);
    });

    test('one/two-letter cut needs every other word exact', () {
      // «امز» is one letter from «ام»: with a one-letter cut that is too much.
      expect(CatalogBarcodeFill.nameMatches('ام اند امز شوكو تر', _mmTreat), isFalse);
      // «تشكيله» → «تشكيلة» is only letter unification, so it stays exact.
      expect(CatalogBarcodeFill.nameMatches('سليبرشنز تشكيله م', _celebrations), isTrue);
      // A cut word of 3 letters elsewhere is not exact either.
      expect(CatalogBarcodeFill.nameMatches('سليبرشنز تشك م', _celebrations), isFalse);
    });

    test('the cut word must start a catalog word that is not taken', () {
      expect(CatalogBarcodeFill.nameMatches('سليبرشنز تشكيلة ك', _celebrations), isFalse);
      expect(CatalogBarcodeFill.nameMatches('ام اند ام شوكو تر', 'ام اند ام شوكو باج 82جم'), isFalse);
    });

    test('numbers are never cut or joined', () {
      expect(CatalogBarcodeFill.nameMatches('ام اند ام شوكو تريت 8', _mmTreat), isFalse);
      expect(CatalogBarcodeFill.nameMatches('ام اند ام شوكو تريت ٨٢جم', _mmTreat), isTrue);
      expect(CatalogBarcodeFill.nameMatches('ام اند ام شوكو تريت ٨٠جم', _mmTreat), isFalse);
      // TAG-153 (AIR-94): a unit written apart is the same number now.
      expect(CatalogBarcodeFill.nameMatches('ام اند ام شوكو تريت 82 جم', 'ام اند ام شوكو تريت 82جم'), isTrue);
      expect(CatalogBarcodeFill.nameMatches('ام اند ام شوكو تريت 80 جم', 'ام اند ام شوكو تريت 82جم'), isFalse);
    });

    test('a join leaves no room for another slip, and never with a short cut', () {
      // «سوفليا» is one letter off «سوفليه»: with the join that is a second slip.
      expect(CatalogBarcodeFill.nameMatches('تود اى كيك سوفليا', _todaySouffle), isFalse);
      expect(CatalogBarcodeFill.nameMatches('تود اى كيك سوفليه بص', _todaySouffle), isFalse);
      // The joined word must be a catalog word exactly, not a start.
      expect(CatalogBarcodeFill.nameMatches('تو دا كيك سوفليه', _todaySouffle), isFalse);
      // A price with its unit is not a product: «ج م» is never joined to «جم».
      expect(CatalogBarcodeFill.nameMatches('170 ج.م', 'زبادي المراعي 170 جم'), isFalse);
      // Two long words are never joined.
      expect(CatalogBarcodeFill.nameMatches('كيك سوف ليه', 'كيك سوفليه'), isFalse);
    });

    test('the Oreo line keeps working', () {
      expect(CatalogBarcodeFill.nameMatches('اوريو بسكويت بطعم', _oreo), isTrue);
    });
  });

  group('TAG-151 candidates and ties', () {
    const treatBag = '6111111111111';
    const choco150 = '6222222222222';
    const celeb550 = '6333333333333';
    const celeb300 = '6444444444444';

    test('the cut line reaches only the matching product', () {
      final found = CatalogBarcodeFill.candidates('ام اند ام شوكو تر', const [
        CatalogProductRef(name: _mmTreat, barcode: treatBag),
        CatalogProductRef(name: _mmChoco150, barcode: choco150),
      ]);
      expect(found, [treatBag]);
    });

    test('two products in different rules: no barcode (no guessing)', () {
      final found = CatalogBarcodeFill.candidates('سليبرشنز تشكيلة م', const [
        CatalogProductRef(name: _celebrations, barcode: celeb550),
        CatalogProductRef(name: 'سليبرشنز تشكيلة من الشوكولاتة 300g', barcode: celeb300),
      ]);
      expect(found, [celeb550, celeb300]..sort());
      final rules = {celeb550: {'r1'}, celeb300: {'r2'}};
      expect(CatalogBarcodeFill.choose(found, (b) => rules[b] ?? const {}), isNull);
      final same = {celeb550: {'r1'}, celeb300: {'r1'}};
      expect(CatalogBarcodeFill.choose(found, (b) => same[b] ?? const {}), isNotNull);
    });
  });

  group('TAG-151 receipt 266/6/220/171226 counts after the fill', () {
    const treatBag = '6111111111111';
    const other = '6555555555555';
    final rules = [
      _rule('r', const [treatBag, other], const [_mmTreat, 'سنيكرز 50جم'], minSpend: 300),
    ];
    final catalog = const [
      CatalogProductRef(name: _mmTreat, barcode: treatBag),
      CatalogProductRef(name: 'سنيكرز 50جم', barcode: other),
    ];
    final lines = [
      _line('ام اند ام شوكو تر', 97),
      _line('سنيكرز 50جم', 207),
    ];

    test('before the fill the cut line does not count', () {
      expect(_eligible(lines, rules), isFalse);
    });

    test('after the fill it counts', () async {
      final filled = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: lines,
        catalog: catalog,
        rules: rules,
      );
      expect(filled.first.barcode, treatBag);
      expect(filled.first.name, 'ام اند ام شوكو تر', reason: 'the name is never changed');
      expect(filled.first.barcodeSource, kBarcodeSourceCatalogFill);
      expect(_eligible(filled, rules), isTrue);
    });
  });

  group('TAG-151 parity with the matcher before the change', () {
    // Every product name in the repo's real receipt and rule fixtures and in
    // the Arabic string literals of the tests, judged as a receipt line
    // against every catalog name, with the old and the new matcher.
    final corpus = _corpus();

    test('the corpus is big enough to mean something', () {
      expect(corpus.lines.length, greaterThan(300));
      expect(corpus.catalog.length, greaterThan(300));
    });

    test('nothing the old matcher accepted is rejected now', () {
      final lost = <String>[];
      final gained = <String>[];
      // The old matcher takes a name only if it has the line's first word,
      // exact or one letter apart. Only those names are judged: the corpus
      // grows with every test, and all the pairs took many minutes.
      final namesWith = <String, List<String>>{};
      for (final c in corpus.catalog) {
        for (final w in _words(c).toSet()) {
          (namesWith[w] ??= []).add(c);
        }
      }
      final namesFor = <String, Set<String>>{};
      for (final l in corpus.lines) {
        final words = _words(l);
        if (words.length < 2) continue;
        final names = namesFor[words.first] ??= {
          for (final MapEntry(:key, :value) in namesWith.entries)
            if (key == words.first || CatalogBarcodeFill.oneLetterApart(words.first, key)) ...value,
        };
        for (final c in names) {
          final before = _legacyNameMatches(l, c);
          final after = CatalogBarcodeFill.nameMatches(l, c);
          if (before && !after) lost.add('$l  ⟶  $c');
          if (!before && after) gained.add('$l  ⟶  $c');
        }
      }
      // Printed for the review in the PR (rejected → accepted).
      // ignore: avoid_print
      print('TAG-151 parity: ${corpus.lines.length} lines x ${corpus.catalog.length} names, '
          'lost ${lost.length}, gained ${gained.length}');
      for (final g in gained) {
        // ignore: avoid_print
        print('  + $g');
      }
      expect(lost, isEmpty);
    });
  });
}

class _Corpus {
  final List<String> lines;
  final List<String> catalog;
  _Corpus(this.lines, this.catalog);
}

final RegExp _arabic = RegExp('[؀-ۿ]');

_Corpus _corpus() {
  final lines = <String>{};
  final catalog = <String>{};
  void walk(Object? x, {String? key}) {
    if (x is Map) {
      x.forEach((k, v) => walk(v, key: k.toString()));
    } else if (x is List) {
      for (final v in x) {
        walk(v, key: key);
      }
    } else if (x is String && _arabic.hasMatch(x) && x.length <= 80) {
      if (key == 'selectedProductNames' || key == 'catalogName') {
        catalog.add(x);
      } else if (key == 'name') {
        lines.add(x);
        catalog.add(x);
      }
    }
  }

  for (final f in Directory('test/fixtures').listSync().whereType<File>()) {
    if (!f.path.endsWith('.json')) continue;
    walk(jsonDecode(f.readAsStringSync()));
  }
  // Arabic literals in the tests: receipt lines and catalog names written by
  // earlier tickets (TAG-102, TAG-126, TAG-149 ...).
  final literal = RegExp(r"'([^'\n]{4,80})'");
  for (final f in Directory('test').listSync().whereType<File>()) {
    if (!f.path.endsWith('_test.dart') || f.path.contains('tag151_')) continue;
    for (final m in literal.allMatches(f.readAsStringSync())) {
      final s = m.group(1)!;
      if (!_arabic.hasMatch(s) || s.contains(r'$')) continue;
      lines.add(s);
      catalog.add(s);
    }
  }
  return _Corpus(lines.toList()..sort(), catalog.toList()..sort());
}

// ---------------------------------------------------------------------------
// CatalogBarcodeFill.nameMatches as it was on dev before TAG-151 (2.0.204),
// copied verbatim for the parity check.
// ---------------------------------------------------------------------------
final RegExp _digits = RegExp(r'\d');

List<String> _words(String value) =>
    CatalogBarcodeFill.normalize(value).split(' ').where((w) => w.isNotEmpty).toList();

Iterable<String> _swapOneVowel(String w) sync* {
  for (int i = 0; i < w.length; i++) {
    if (w[i] == 'و') yield '${w.substring(0, i)}ي${w.substring(i + 1)}';
    if (w[i] == 'ي') yield '${w.substring(0, i)}و${w.substring(i + 1)}';
  }
}

bool _legacyNameMatches(String lineName, String catalogName) {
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
        if (!used[c] &&
            (CatalogBarcodeFill.oneLetterApart(w, cat[c]) ||
                (k > 0 && CatalogBarcodeFill.vowelApart(w, cat[c])))) {
          found = c;
          foundFuzzy = true;
        }
      }
    }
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
