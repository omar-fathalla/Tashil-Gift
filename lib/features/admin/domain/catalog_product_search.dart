import 'dart:async';

import '../../../core/services/company_products_service.dart';

/// TAG-316: the product search of the campaign editor (the two pickers and the
/// rule's product list).
///
/// Unifying a product name takes about 20 replacements. It used to run for
/// every product on every typed letter, and once more per brand when a dialog
/// opened, which is slow with thousands of products. Each name is now worked
/// out once and remembered; what matches is exactly the same as before.
class CatalogProductSearch {
  final Map<String, _NameText> _names = {};
  final Map<String, String> _brandNorm = {};
  final Map<String, RegExp> _brandWord = {};

  /// Forgets the names of the catalog that was loaded before.
  void clear() => _names.clear();

  static final Map<String, RegExp> _patterns = {};
  static RegExp _re(String pattern) => _patterns[pattern] ??= RegExp(pattern);

  _NameText _text(String name) {
    final known = _names[name];
    if (known != null) return known;
    final norm = normalize(name);
    return _names[name] = _NameText(
      norm,
      name.toLowerCase(),
      norm.split(_re(r'[\s,\-_/\\+*().:]+')).where((t) => t.isNotEmpty).toList(growable: false),
    );
  }

  /// The unified form of a product name, worked out once per name.
  String normalizedName(String productName) => _text(productName).norm;

  static String normalize(String s) {
    var str = s.toLowerCase().trim();
    // Diacritics
    str = str.replaceAll(_re(r'[\u064B-\u0652\u0640]'), '');
    str = str.replaceAll(_re(r'[أإآ]'), 'ا');
    str = str.replaceAll(_re(r'[ىيیئ]'), 'ي');
    str = str.replaceAll(_re(r'[ةه]'), 'ه');
    str = str.replaceAll('ؤ', 'و');
    str = str.replaceAll('ك', 'ك');
    str = str.replaceAll('ک', 'ك');

    // Phonetic & POS Brand Aliases
    str = str.replaceAll(_re(r'\b(سيج|سجنال|signal)\b'), 'سيجنال');
    str = str.replaceAll(_re(r'\b(كلوس|كلوساب|closeup|close-up|close up)\b'), 'كلوس اب');
    str = str.replaceAll(_re(r'\b(تريزم|تريسم|تريزمي|tresemme|treseme)\b'), 'تريزيمي');
    str = str.replaceAll(_re(r'\b(ريكس|ركس|rexona)\b'), 'ريكسونا');
    str = str.replaceAll(_re(r'\b(axe)\b'), 'اكس');
    str = str.replaceAll(_re(r'\b(dove)\b'), 'دوف');
    str = str.replaceAll(_re(r'\b(clear)\b'), 'كلير');
    str = str.replaceAll(_re(r'\b(sunsilk|صنسلك|صانسيلك|صانسلك)\b'), 'صنسيلك');
    str = str.replaceAll(_re(r'\b(lux)\b'), 'لوكس');
    str = str.replaceAll(_re(r'\b(camay|كامي)\b'), 'كاماي');
    str = str.replaceAll(_re(r'\b(lifebuoy|لايف بوي)\b'), 'لايفبوي');
    str = str.replaceAll(_re(r'\b(vaseline)\b'), 'فازلين');
    str = str.replaceAll(_re(r'\b(knorr)\b'), 'كنور');
    str = str.replaceAll(_re(r'\b(lipton)\b'), 'ليبتون');
    return str;
  }

  bool _hasStandaloneAxeWord(List<String> tokens, String rawLower) {
    if (_re(r'\baxe\b').hasMatch(rawLower)) return true;
    for (int i = 0; i < tokens.length; i++) {
      final t = tokens[i];
      if (t == 'اكس' || t == 'أكس' || t == 'آكس') {
        if (i + 1 < tokens.length) {
          final next = tokens[i + 1].toLowerCase();
          if (next == 'لارج' || next == 'large') {
            continue; // Extra Large size, not Axe deodorant
          }
        }
        return true;
      }
    }
    return false;
  }

  bool _hasStandaloneLuxWord(List<String> tokens, String rawLower) {
    if (rawLower.contains('deluxe') || tokens.contains('ديلوكس')) return false;
    if (_re(r'\blux\b').hasMatch(rawLower)) return true;
    return tokens.contains('لوكس');
  }

  bool matchesBrand(String productName, String brand) {
    final text = _text(productName);
    final rawLower = text.rawLower;
    final pNorm = text.norm;
    final tokens = text.tokens;
    final bNorm = _brandNorm[brand] ??= normalize(brand);

    // 1. Fine Brands
    if (brand == 'فاين' || bNorm == 'فاين') {
      return tokens.contains('فاين') ||
          rawLower.contains(_re(r'\bfine\b')) ||
          pNorm.startsWith('حفاضات فاين') ||
          pNorm.startsWith('مناديل فاين');
    }
    if (brand == 'إيزي' || brand == 'ايزي' || bNorm == 'ايزي') {
      return tokens.contains('ايزي') ||
          tokens.contains('ايزى') ||
          tokens.contains('إيزي') ||
          rawLower.contains(_re(r'\beasy\b')) ||
          tokens.contains('سويت') ||
          pNorm.startsWith('عرض سويت') ||
          pNorm.startsWith('عرض 3ق سويت');
    }
    if (brand == 'سندريلا' || bNorm == 'سندريلا') {
      return tokens.contains('سندريلا') || rawLower.contains(_re(r'\bcinderella\b'));
    }

    // 2. Unilever Brands (with strict word boundaries)
    if (bNorm == 'سيجنال' || brand == 'سيجنال') {
      return tokens.contains('سيجنال') || tokens.contains('سجنال') || rawLower.contains(_re(r'\bsignal\b'));
    }
    if (bNorm.contains('كلوس') || brand == 'كلوس اب') {
      return tokens.contains('كلوس') || tokens.contains('كلوس اب') || rawLower.contains(_re(r'\bclose\s*up\b|\bcloseup\b'));
    }
    if (bNorm.contains('تريزيم') || brand == 'تريزيمي') {
      return tokens.contains('تريزيمي') || tokens.contains('تريزم') || tokens.contains('تريزمي') || rawLower.contains(_re(r'\btresemme\b|\btreseme\b'));
    }
    if (bNorm.contains('ريكسون') || brand == 'ريكسونا') {
      return tokens.contains('ريكسونا') || tokens.contains('ركسونا') || rawLower.contains(_re(r'\brexona\b'));
    }
    if (bNorm == 'دوف' || brand == 'دوف') {
      return tokens.contains('دوف') || rawLower.contains(_re(r'\bdove\b'));
    }
    if (bNorm == 'كلير' || brand == 'كلير') {
      return tokens.contains('كلير') || rawLower.contains(_re(r'\bclear\b'));
    }
    if (bNorm == 'لوكس' || brand == 'لوكس') {
      return _hasStandaloneLuxWord(tokens, rawLower);
    }
    if (bNorm == 'اكس' || brand == 'أكس' || brand == 'اكس') {
      return _hasStandaloneAxeWord(tokens, rawLower);
    }
    if (bNorm.contains('صنسيلك') || brand == 'صنسيلك') {
      return tokens.contains('صنسيلك') || tokens.contains('صانسيلك') || tokens.contains('صنسلك') || rawLower.contains(_re(r'\bsunsilk\b'));
    }
    if (bNorm.contains('كاما') || brand == 'كاماي') {
      return tokens.contains('كاماي') || tokens.contains('كامي') || rawLower.contains(_re(r'\bcamay\b'));
    }
    if (bNorm == 'فازلين' || brand == 'فازلين') {
      return tokens.contains('فازلين') || rawLower.contains(_re(r'\bvaseline\b'));
    }
    if (bNorm.contains('لايفبو') || brand == 'لايفبوي') {
      return tokens.contains('لايفبوي') || tokens.contains('لايف بوي') || rawLower.contains(_re(r'\blifebuoy\b'));
    }
    if (bNorm == 'كنور' || brand == 'كنور') {
      return tokens.contains('كنور') || rawLower.contains(_re(r'\bknorr\b'));
    }
    if (bNorm == 'ليبتون' || brand == 'ليبتون') {
      return tokens.contains('ليبتون') || rawLower.contains(_re(r'\blipton\b'));
    }

    // 3. Almarai Brands
    if (bNorm == 'المراعي' || brand == 'المراعي') {
      return tokens.contains('المراعي') || rawLower.contains(_re(r'\balmarai\b'));
    }
    if (bNorm == 'اليوم' || brand == 'اليوم') {
      return tokens.contains('اليوم') || rawLower.contains(_re(r'\balyoum\b'));
    }
    if (bNorm == 'لوزين' || brand == 'لوزين') {
      return tokens.contains('لوزين') || rawLower.contains(_re(r'\blusine\b'));
    }
    if (bNorm == 'سفن دايز' || brand == 'سفن دايز') {
      return tokens.contains('سفن دايز') || rawLower.contains(_re(r'\b7days\b'));
    }

    // 4. Nestle Brands & Sub-Brands (AIR-84)
    if (bNorm == 'نسكافيه جولد' || brand == 'نسكافيه جولد') {
      final hasCoffee = tokens.contains('نسكافيه') || tokens.contains('نسكافية') || rawLower.contains('nescafe') || tokens.contains('نسله') || tokens.contains('نستله');
      final hasGold = tokens.contains('جولد') || rawLower.contains('gold');
      return hasCoffee && hasGold;
    }
    if (bNorm == 'نسكافيه' || brand == 'نسكافيه') {
      final hasCoffee = tokens.contains('نسكافيه') || tokens.contains('نسكافية') || rawLower.contains('nescafe');
      final hasGold = tokens.contains('جولد') || rawLower.contains('gold');
      return hasCoffee && !hasGold;
    }
    if (bNorm == 'كيت كات' || brand == 'كيت كات') {
      return tokens.contains('كيت') || rawLower.contains('kitkat');
    }

    // Dynamic brand or fallback token check
    return tokens.contains(bNorm) || rawLower.contains(_brandWord[brand] ??= RegExp(r'\b' + RegExp.escape(brand.toLowerCase()) + r'\b'));
  }

  /// Products per brand. Without [knownBrands], the most common first words.
  Map<String, int> brandCounts(List<CompanyProductItem> products, {required List<String> knownBrands}) {
    final Map<String, int> counts = {};
    if (products.isEmpty) return counts;

    if (knownBrands.isNotEmpty) {
      for (final brand in knownBrands) {
        int qty = 0;
        for (final p in products) {
          if (matchesBrand(p.productName, brand)) {
            qty++;
          }
        }
        if (qty > 0) {
          counts[brand] = qty;
        }
      }
    } else {
      // Dynamic Brand Auto-Discovery for arbitrary companies:
      // Group products by their first significant Arabic/English word
      final Map<String, int> wordFrequencies = {};
      for (final p in products) {
        final tokens = _text(p.productName).tokens.where((t) => t.length >= 3);
        if (tokens.isNotEmpty) {
          final firstWord = tokens.first;
          if (!['عرض', 'كرتونة', 'علبة', 'باكو', 'قطعة', 'طقم', 'كيس'].contains(firstWord)) {
            wordFrequencies[firstWord] = (wordFrequencies[firstWord] ?? 0) + 1;
          }
        }
      }

      final candidateBrands = wordFrequencies.entries
          .where((e) => e.value >= 2)
          .toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      for (final candidate in candidateBrands.take(8)) {
        counts[candidate.key] = candidate.value;
      }
    }

    return counts;
  }

  /// Products matching the search text and the picked brand chip.
  List<CompanyProductItem> filter({
    required List<CompanyProductItem> products,
    required String searchQuery,
    String? selectedBrand,
  }) {
    final cleanQuery = searchQuery.trim();
    final lowerQuery = cleanQuery.toLowerCase();
    final normQuery = normalize(cleanQuery);
    final queryTokens = normQuery.split(_re(r'\s+')).where((t) => t.isNotEmpty).toList();

    return products.where((p) {
      final text = _text(p.productName);
      final pNorm = text.norm;
      final rawLower = text.rawLower;

      // 1. Brand filter chip check
      if (selectedBrand != null && selectedBrand.isNotEmpty) {
        if (!matchesBrand(p.productName, selectedBrand)) {
          return false;
        }
      }

      // 2. Query filter
      if (cleanQuery.isEmpty) return true;

      // Direct barcode match
      if (p.barcode.isNotEmpty && p.barcode.contains(cleanQuery)) {
        return true;
      }

      // Special shorthand for "سج" -> matches "سيجنال" or "سجنال" or "signal"
      if (cleanQuery == 'سج' || cleanQuery == 'سجنال' || cleanQuery == 'سيجنال') {
        if (pNorm.contains('سيجنال') || p.productName.contains('سجنال') || rawLower.contains('signal')) {
          return true;
        }
      }

      // Special shorthand for "كلوس" -> matches "كلوس اب" or "closeup"
      if (cleanQuery == 'كلوس' || cleanQuery == 'كلوس اب') {
        if (pNorm.contains('كلوس اب') || p.productName.contains('كلوس') || rawLower.contains('closeup')) {
          return true;
        }
      }

      // Shorthand for "فاي" or "فاين"
      if (cleanQuery == 'فاي' || cleanQuery == 'فاين') {
        if (pNorm.contains('فاين') || rawLower.contains('fine')) {
          return true;
        }
      }

      // Shorthand for "ايز" or "ايزي"
      if (cleanQuery == 'ايز' || cleanQuery == 'ايزي' || cleanQuery == 'إيزي') {
        if (pNorm.contains('ايزي') || pNorm.contains('ايزى') || rawLower.contains('easy')) {
          return true;
        }
      }

      // Shorthand for "سندر" or "سندريلا"
      if (cleanQuery == 'سندر' || cleanQuery == 'سندريلا') {
        if (pNorm.contains('سندريلا') || rawLower.contains('cinderella')) {
          return true;
        }
      }

      // Substring match in raw name or category or unit size
      if (rawLower.contains(lowerQuery) || p.category.toLowerCase().contains(lowerQuery) || p.unitSize.toLowerCase().contains(lowerQuery)) {
        return true;
      }

      // All search tokens must be found in either normalized name or raw name or barcode
      if (queryTokens.isNotEmpty) {
        final allTokensMatch = queryTokens.every((token) {
          if (pNorm.contains(token) || rawLower.contains(token) || p.barcode.contains(token)) return true;
          if (token.length >= 3 && (pNorm.startsWith(token) || rawLower.startsWith(token))) return true;
          return false;
        });
        if (allTokensMatch) return true;
      }

      return false;
    }).toList();
  }
}

class _NameText {
  final String norm;
  final String rawLower;
  final List<String> tokens;
  const _NameText(this.norm, this.rawLower, this.tokens);
}

/// Runs the last call only, [wait] after typing stops. [cancel] when the
/// dialog closes, so nothing touches a closed dialog.
class SearchDelay {
  SearchDelay([this.wait = const Duration(milliseconds: 150)]);
  final Duration wait;
  Timer? _timer;

  void run(void Function() action) {
    _timer?.cancel();
    _timer = Timer(wait, action);
  }

  void cancel() => _timer?.cancel();
}
