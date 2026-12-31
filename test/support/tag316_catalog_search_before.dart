// The campaign editor's product search as it was before TAG-316 (copied from
// create_event_screen.dart at 0c8e0b2). The test compares the new one to it.
import 'package:al_mraay/core/services/company_products_service.dart';

class CatalogSearchBefore {
  CatalogSearchBefore(this.brandsOf);
  final List<String> Function(String slug) brandsOf;

  String normalizeCatalogSearchText(String s) {
    var str = s.toLowerCase().trim();
    // Diacritics
    str = str.replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '');
    str = str.replaceAll(RegExp(r'[أإآ]'), 'ا');
    str = str.replaceAll(RegExp(r'[ىيیئ]'), 'ي');
    str = str.replaceAll(RegExp(r'[ةه]'), 'ه');
    str = str.replaceAll('ؤ', 'و');
    str = str.replaceAll('ك', 'ك');
    str = str.replaceAll('ک', 'ك');

    // Phonetic & POS Brand Aliases
    str = str.replaceAll(RegExp(r'\b(سيج|سجنال|signal)\b'), 'سيجنال');
    str = str.replaceAll(RegExp(r'\b(كلوس|كلوساب|closeup|close-up|close up)\b'), 'كلوس اب');
    str = str.replaceAll(RegExp(r'\b(تريزم|تريسم|تريزمي|tresemme|treseme)\b'), 'تريزيمي');
    str = str.replaceAll(RegExp(r'\b(ريكس|ركس|rexona)\b'), 'ريكسونا');
    str = str.replaceAll(RegExp(r'\b(axe)\b'), 'اكس');
    str = str.replaceAll(RegExp(r'\b(dove)\b'), 'دوف');
    str = str.replaceAll(RegExp(r'\b(clear)\b'), 'كلير');
    str = str.replaceAll(RegExp(r'\b(sunsilk|صنسلك|صانسيلك|صانسلك)\b'), 'صنسيلك');
    str = str.replaceAll(RegExp(r'\b(lux)\b'), 'لوكس');
    str = str.replaceAll(RegExp(r'\b(camay|كامي)\b'), 'كاماي');
    str = str.replaceAll(RegExp(r'\b(lifebuoy|لايف بوي)\b'), 'لايفبوي');
    str = str.replaceAll(RegExp(r'\b(vaseline)\b'), 'فازلين');
    str = str.replaceAll(RegExp(r'\b(knorr)\b'), 'كنور');
    str = str.replaceAll(RegExp(r'\b(lipton)\b'), 'ليبتون');
    return str;
  }

  bool _hasStandaloneAxeWord(List<String> tokens, String rawLower) {
    if (RegExp(r'\baxe\b', caseSensitive: false).hasMatch(rawLower)) return true;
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
    if (RegExp(r'\blux\b', caseSensitive: false).hasMatch(rawLower)) return true;
    return tokens.contains('لوكس');
  }

  bool productMatchesBrandName(String productName, String brand, {String? companySlug}) {
    final pNorm = normalizeCatalogSearchText(productName);
    final rawLower = productName.toLowerCase();
    final bNorm = normalizeCatalogSearchText(brand);
    final tokens = pNorm.split(RegExp(r'[\s,\-_/\\+*().:]+')).where((t) => t.isNotEmpty).toList();

    // 1. Fine Brands
    if (brand == 'فاين' || bNorm == 'فاين') {
      return tokens.contains('فاين') ||
          rawLower.contains(RegExp(r'\bfine\b')) ||
          pNorm.startsWith('حفاضات فاين') ||
          pNorm.startsWith('مناديل فاين');
    }
    if (brand == 'إيزي' || brand == 'ايزي' || bNorm == 'ايزي') {
      return tokens.contains('ايزي') ||
          tokens.contains('ايزى') ||
          tokens.contains('إيزي') ||
          rawLower.contains(RegExp(r'\beasy\b')) ||
          tokens.contains('سويت') ||
          pNorm.startsWith('عرض سويت') ||
          pNorm.startsWith('عرض 3ق سويت');
    }
    if (brand == 'سندريلا' || bNorm == 'سندريلا') {
      return tokens.contains('سندريلا') || rawLower.contains(RegExp(r'\bcinderella\b'));
    }

    // 2. Unilever Brands (with strict word boundaries)
    if (bNorm == 'سيجنال' || brand == 'سيجنال') {
      return tokens.contains('سيجنال') || tokens.contains('سجنال') || rawLower.contains(RegExp(r'\bsignal\b'));
    }
    if (bNorm.contains('كلوس') || brand == 'كلوس اب') {
      return tokens.contains('كلوس') || tokens.contains('كلوس اب') || rawLower.contains(RegExp(r'\bclose\s*up\b|\bcloseup\b'));
    }
    if (bNorm.contains('تريزيم') || brand == 'تريزيمي') {
      return tokens.contains('تريزيمي') || tokens.contains('تريزم') || tokens.contains('تريزمي') || rawLower.contains(RegExp(r'\btresemme\b|\btreseme\b'));
    }
    if (bNorm.contains('ريكسون') || brand == 'ريكسونا') {
      return tokens.contains('ريكسونا') || tokens.contains('ركسونا') || rawLower.contains(RegExp(r'\brexona\b'));
    }
    if (bNorm == 'دوف' || brand == 'دوف') {
      return tokens.contains('دوف') || rawLower.contains(RegExp(r'\bdove\b'));
    }
    if (bNorm == 'كلير' || brand == 'كلير') {
      return tokens.contains('كلير') || rawLower.contains(RegExp(r'\bclear\b'));
    }
    if (bNorm == 'لوكس' || brand == 'لوكس') {
      return _hasStandaloneLuxWord(tokens, rawLower);
    }
    if (bNorm == 'اكس' || brand == 'أكس' || brand == 'اكس') {
      return _hasStandaloneAxeWord(tokens, rawLower);
    }
    if (bNorm.contains('صنسيلك') || brand == 'صنسيلك') {
      return tokens.contains('صنسيلك') || tokens.contains('صانسيلك') || tokens.contains('صنسلك') || rawLower.contains(RegExp(r'\bsunsilk\b'));
    }
    if (bNorm.contains('كاما') || brand == 'كاماي') {
      return tokens.contains('كاماي') || tokens.contains('كامي') || rawLower.contains(RegExp(r'\bcamay\b'));
    }
    if (bNorm == 'فازلين' || brand == 'فازلين') {
      return tokens.contains('فازلين') || rawLower.contains(RegExp(r'\bvaseline\b'));
    }
    if (bNorm.contains('لايفبو') || brand == 'لايفبوي') {
      return tokens.contains('لايفبوي') || tokens.contains('لايف بوي') || rawLower.contains(RegExp(r'\blifebuoy\b'));
    }
    if (bNorm == 'كنور' || brand == 'كنور') {
      return tokens.contains('كنور') || rawLower.contains(RegExp(r'\bknorr\b'));
    }
    if (bNorm == 'ليبتون' || brand == 'ليبتون') {
      return tokens.contains('ليبتون') || rawLower.contains(RegExp(r'\blipton\b'));
    }

    // 3. Almarai Brands
    if (bNorm == 'المراعي' || brand == 'المراعي') {
      return tokens.contains('المراعي') || rawLower.contains(RegExp(r'\balmarai\b'));
    }
    if (bNorm == 'اليوم' || brand == 'اليوم') {
      return tokens.contains('اليوم') || rawLower.contains(RegExp(r'\balyoum\b'));
    }
    if (bNorm == 'لوزين' || brand == 'لوزين') {
      return tokens.contains('لوزين') || rawLower.contains(RegExp(r'\blusine\b'));
    }
    if (bNorm == 'سفن دايز' || brand == 'سفن دايز') {
      return tokens.contains('سفن دايز') || rawLower.contains(RegExp(r'\b7days\b'));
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
    return tokens.contains(bNorm) || rawLower.contains(RegExp(r'\b' + RegExp.escape(brand.toLowerCase()) + r'\b'));
  }

  Map<String, int> extractBrandCountsFromProducts(
    List<CompanyProductItem> products, {
    String? companySlug,
  }) {
    final Map<String, int> counts = {};
    if (products.isEmpty) return counts;

    final effectiveSlug = (companySlug ?? (products.firstOrNull?.companySlug ?? ''))
        .trim()
        .toLowerCase();
    final knownBrands = brandsOf(effectiveSlug);

    if (knownBrands.isNotEmpty) {
      for (final brand in knownBrands) {
        int qty = 0;
        for (final p in products) {
          if (productMatchesBrandName(p.productName, brand, companySlug: effectiveSlug)) {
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
        final norm = normalizeCatalogSearchText(p.productName);
        final tokens = norm.split(RegExp(r'[\s,\-_/\\+*().:]+')).where((t) => t.length >= 3).toList();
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

  List<CompanyProductItem> filterCompanyProducts({
    required List<CompanyProductItem> products,
    required String searchQuery,
    String? selectedBrand,
    String? companySlug,
  }) {
    final cleanQuery = searchQuery.trim();
    final normQuery = normalizeCatalogSearchText(cleanQuery);
    final queryTokens = normQuery.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    return products.where((p) {
      final pNorm = normalizeCatalogSearchText(p.productName);
      final rawLower = p.productName.toLowerCase();

      // 1. Brand filter chip check
      if (selectedBrand != null && selectedBrand.isNotEmpty) {
        if (!productMatchesBrandName(p.productName, selectedBrand, companySlug: companySlug)) {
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
      if (rawLower.contains(cleanQuery.toLowerCase()) || p.category.toLowerCase().contains(cleanQuery.toLowerCase()) || p.unitSize.toLowerCase().contains(cleanQuery.toLowerCase())) {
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
