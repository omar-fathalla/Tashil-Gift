/// What the reading returned: the receipt and its lines.
///
/// TAG-273: no Flutter and no Firebase in `lib/core/scan/` and in what it
/// imports, so the same code runs in the app and, compiled to JavaScript, on
/// the server (tool/scan_server/). test/tag273_scan_core_is_pure_test.dart
/// fails when that is broken.
library;

import '../services/catalog_barcode_fill.dart';
import '../utils/receipt_numbers.dart';
import '../utils/receipt_print_time.dart';

class ExtractedProductItem {
  final String name;
  final double price;
  final int quantity;
  final bool isTargetCompany;
  final String barcode;
  final double? originalPrice;
  final double discountAmount;
  final double discountPercent;

  /// Where [barcode] came from when it was not read off the receipt
  /// (`catalog_fill`, TAG-126). Empty for a barcode read from the line.
  final String barcodeSource;

  /// TAG-149 (AIR-92 ج): the barcode as printed/read, kept when [barcode] was
  /// corrected (`catalog_digit_fix`) or was the cut size and the price
  /// (TAG-212) so the receipt can be reviewed.
  final String barcodeRead;

  /// TAG-158 (AIR-95 أ): the name as read, kept when [name] was replaced by
  /// the catalog name of a product with no barcode (`catalog_name_fill`).
  final String nameRead;

  ExtractedProductItem({
    required this.name,
    required this.price,
    required this.quantity,
    required this.isTargetCompany,
    this.barcode = '',
    this.originalPrice,
    this.discountAmount = 0.0,
    this.discountPercent = 0.0,
    this.barcodeSource = '',
    this.barcodeRead = '',
    this.nameRead = '',
  });

  double get totalPrice => price * quantity;

  static final RegExp _priceCode = RegExp(r'^(\d+)[.,](\d{2})$');

  /// TAG-223 (AIR-106): the same number read without its «.00». Shorter than
  /// any real barcode (8 digits).
  static final RegExp _wholePriceCode = RegExp(r'^\d{4,7}$');

  /// The unit prices printed for this line: before the discount, then after.
  Iterable<(String, String)> get _printedPrices sync* {
    for (final printed in {originalPrice ?? price, price}) {
      if (printed <= 0) continue;
      final parts = printed.toStringAsFixed(2).split('.');
      yield (parts[0], parts[1]);
    }
  }

  /// TAG-212 (AIR-105): the till cut the size off the name and glued what was
  /// left of it to the price («كيت كات مينتشرز 9» + 160.00 = 9160.00), and that
  /// number was read as the barcode. The digits before the price (empty when
  /// the number is just the price), or null when the number does not end with
  /// this line's own printed price: then it is left as read.
  ///
  /// TAG-223 (AIR-106): also without the «.00» (15225), only with digits
  /// before a price that has no piastres.
  String? get sizeGluedToPrice {
    final read = barcode.trim();
    final code = _priceCode.firstMatch(read);
    if (code == null) {
      return _wholePriceCode.hasMatch(read) ? _sizeBeforeWholePrice(read) : null;
    }
    final whole = code.group(1)!;
    for (final (pounds, piastres) in _printedPrices) {
      if (code.group(2) == piastres && whole.endsWith(pounds)) {
        return whole.substring(0, whole.length - pounds.length);
      }
    }
    return null;
  }

  /// The digits before the price in a number read without «.00», or null.
  String? _sizeBeforeWholePrice(String digits) {
    for (final (pounds, piastres) in _printedPrices) {
      if (piastres == '00' && digits.length > pounds.length && digits.endsWith(pounds)) {
        return digits.substring(0, digits.length - pounds.length);
      }
    }
    return null;
  }

  static final RegExp _numberAtEnd = RegExp(r'^(.*[^\d.,\s])\s*?(\d+)(?:[.,](\d{2}))?$');

  /// TAG-223 (AIR-106): the name without the till's price column, when the
  /// reading copied it to the end of the name, and the digits of the cut size
  /// before it («سنيكرز منتشيرز 15225.00» = «سنيكرز منتشيرز», «15»). Null
  /// when the number may belong to the name; the saved name never changes.
  ///
  /// The price only tells which digits are not the name. It never chooses the
  /// product: that stays with the name, the barcode or the close guess, and
  /// the size digits must still agree.
  ///
  /// The till cuts names at [kTruncatedLineMinLength] characters, so:
  /// * a name that already fills it has no room for a size: a number with two
  ///   decimals after it («.00»), or the line's own price, is the price;
  /// * a shorter name had room for a size. Its number is taken apart only
  ///   when size digits stand before the full price (9160, 15225.00), or when
  ///   the name with two size digits or more is exactly the cut width and what
  ///   follows starts the price («سنيكرز منتشيرز 15» + the 2 of 225).
  ///   «بابلى شوكولاتة 120» is left as read: it is the 120 g bag.
  ({String name, String size})? get nameWithoutPrice {
    final m = _numberAtEnd.firstMatch(CatalogBarcodeFill.englishDigits(name).trim());
    if (m == null) return null;
    final base = m.group(1)!;
    final digits = m.group(2)!;
    final decimals = m.group(3);
    final width = CatalogBarcodeFill.printedLength(base);
    // A size needs a space and a digit at least.
    final noRoomForSize = width + 2 > kTruncatedLineMinLength;
    if (decimals != null) {
      if (noRoomForSize) {
        // «.00» is never a size («2.25» may be one), so it goes even when the
        // price of the line itself was misread as less. A number below what
        // was paid is no price of this line («ارز مصرى ك 5.00» at 175).
        final isPrice = _printedPrices.contains((digits, decimals)) ||
            decimals == '00' && double.parse(digits) >= price;
        return isPrice ? (name: base, size: '') : null;
      }
      for (final (pounds, piastres) in _printedPrices) {
        if (decimals == piastres && digits.length > pounds.length && digits.endsWith(pounds)) {
          return (name: base, size: digits.substring(0, digits.length - pounds.length));
        }
      }
      return null;
    }
    if (noRoomForSize) {
      return _printedPrices.contains((digits, '00')) ? (name: base, size: '') : null;
    }
    if (digits.length >= 4) {
      final size = _sizeBeforeWholePrice(digits);
      if (size != null) return (name: base, size: size);
    }
    final sizeLength = kTruncatedLineMinLength - width - 1;
    if (sizeLength >= 2 && digits.length > sizeLength) {
      final rest = digits.substring(sizeLength);
      if (_printedPrices.any((p) => p.$1.startsWith(rest))) {
        return (name: base, size: digits.substring(0, sizeLength));
      }
    }
    return null;
  }

  /// Line figures for a saved product map. [primary] is the net. [grossNote]
  /// is set only when the printed gross is different, so the two are not
  /// shown as the same number.
  static ({String primary, String? grossNote}) lineTotalLabel(
    Map<String, dynamic> json, {
    required bool arabic,
  }) {
    final item = ExtractedProductItem.fromJson(json);
    final gross = item.actualLineSpend;
    final net = item.netEligibleLineSpend;
    String money(double value) =>
        value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2);
    if ((gross - net).abs() <= 0.49) {
      return (primary: money(net), grossNote: null);
    }
    return (
      primary: money(net),
      grossNote: arabic
          ? 'قبل الخصم ${money(gross)}'
          : 'gross ${money(gross)}',
    );
  }

  /// The actual monetary spend paid on this receipt line item.
  /// Strictly prevents artificial spend inflation from physical bundle piece counts (AIR-37).
  double get actualLineSpend {
    if (totalPrice > 0) return totalPrice;
    final q = quantity > 0 ? quantity : 1;
    final p = price > 0 ? price : (originalPrice ?? 0.0);
    return p * q;
  }

  /// Net line for a consuming ladder. A price that already equals
  /// original minus discount is left alone so a net unit is not reduced twice.
  double get netEligibleLineSpend {
    final qty = quantity > 0 ? quantity : 1;
    final line = actualLineSpend;
    if (discountAmount <= 0) return line;
    final original = originalPrice;
    if (original != null &&
        original > price &&
        (price + discountAmount - original).abs() < 1.5) {
      return line;
    }
    if (discountAmount >= price && discountAmount < line) {
      return (line - discountAmount).clamp(0.0, double.infinity);
    }
    if (discountAmount < price) {
      return ((price - discountAmount) * qty).clamp(0.0, double.infinity);
    }
    return line;
  }

  bool get hasDiscount =>
      discountAmount > 0 ||
      discountPercent > 0 ||
      (originalPrice != null && originalPrice! > price);

  /// Exactly what [toJson] wrote: no reading rule runs again (TAG-273).
  factory ExtractedProductItem.exact(Map<String, dynamic> j) => ExtractedProductItem(
        name: '${j['name']}',
        price: (j['price'] as num).toDouble(),
        quantity: (j['quantity'] as num).toInt(),
        isTargetCompany: j['isTargetCompany'] == true,
        barcode: '${j['barcode'] ?? ''}',
        originalPrice: (j['originalPrice'] as num?)?.toDouble(),
        discountAmount: (j['discountAmount'] as num?)?.toDouble() ?? 0,
        discountPercent: (j['discountPercent'] as num?)?.toDouble() ?? 0,
        barcodeSource: '${j['barcodeSource'] ?? ''}',
        barcodeRead: '${j['barcodeRead'] ?? ''}',
        nameRead: '${j['nameRead'] ?? ''}',
      );

  factory ExtractedProductItem.fromJson(
    Map<String, dynamic> json, {
    String? targetCompany,
    Iterable<String>? targetBrands,
  }) {
    final name = json['name']?.toString().trim() ?? '';
    int quantity = (json['quantity'] as num?)?.toInt() ?? 1;
    if (quantity <= 0) quantity = 1;

    double rawPrice = (json['price'] as num?)?.toDouble() ?? 0.0;
    double? rawOriginalPrice = (json['originalPrice'] as num?)?.toDouble();
    double rawDiscount = (json['discountAmount'] as num?)?.toDouble() ?? 0.0;
    double rawDiscountPercent =
        (json['discountPercent'] as num?)?.toDouble() ?? 0.0;
    final double? rawTotalLine =
        (json['totalPrice'] as num?)?.toDouble() ??
        (json['totalLinePrice'] as num?)?.toDouble();

    final bool isAlreadyNormalized = json['isUnitNormalized'] == true;

    // Mathematical Consistency & Vertical Column Shift Auto-Healing (AIR-26):
    // If rawTotalLine is provided and equals rawPrice (e.g. Total 134.00 and Price 134.00),
    // but quantity was extracted as > 1 (e.g. quantity = 3 due to reading row above 10.00 / 3.33 / 3):
    // The physical quantity MUST be 1 piece!
    if (quantity > 1 &&
        rawTotalLine != null &&
        rawTotalLine > 0 &&
        rawPrice > 0) {
      if ((rawTotalLine - rawPrice).abs() < 1.5 &&
          (rawOriginalPrice == null || rawOriginalPrice <= rawPrice * 1.25)) {
        quantity = 1;
      } else {
        final double ratio = rawTotalLine / rawPrice;
        final int calculatedQty = ratio.round();
        if (calculatedQty >= 1 &&
            (calculatedQty * rawPrice - rawTotalLine).abs() < 1.5 &&
            calculatedQty != quantity) {
          quantity = calculatedQty;
        }
      }
    }

    // Auto-heal / enforce per-unit price:
    if (quantity > 1 && !isAlreadyNormalized) {
      final bool isAlreadyUnitPrice =
          rawTotalLine != null &&
          rawTotalLine > 0 &&
          (rawPrice * quantity - rawTotalLine).abs() < 1.5;

      if (!isAlreadyUnitPrice) {
        // 1. If rawPrice & rawOriginalPrice were both returned as total line amounts (e.g. 198 and 230 for 2 units)
        if (rawOriginalPrice != null && rawOriginalPrice > 0) {
          if ((rawPrice + rawDiscount - rawOriginalPrice).abs() < 1.5 &&
              rawPrice > 50) {
            rawPrice = rawPrice / quantity;
            rawOriginalPrice = rawOriginalPrice / quantity;
            if (rawDiscount > 0) rawDiscount = rawDiscount / quantity;
          } else if (rawPrice >= rawOriginalPrice * 1.5) {
            rawPrice = rawPrice / quantity;
          } else if (rawOriginalPrice >= 1.8 * rawPrice &&
              rawOriginalPrice > 50) {
            rawOriginalPrice = rawOriginalPrice / quantity;
          }
        } else if (rawTotalLine != null &&
            rawTotalLine > 0 &&
            (rawPrice == rawTotalLine || rawPrice >= rawTotalLine * 0.95)) {
          rawPrice = rawPrice / quantity;
        }

        // 2. If discountAmount was returned as total line discount (e.g. 32 EGP for 2 items)
        if (rawDiscount >= rawPrice && rawDiscount > 0) {
          rawDiscount = rawDiscount / quantity;
        }
      }
    }

    if (rawOriginalPrice != null && rawOriginalPrice <= 0) {
      rawOriginalPrice = null;
    }

    final nameLower = name.toLowerCase();
    final bool hasExplicitIsTarget =
        json.containsKey('isTargetCompany') && json['isTargetCompany'] != null;
    bool isTarget = json['isTargetCompany'] == true;

    // AIR-79: Clorox is strictly excluded for ADCO (ADCO brand is Clorel / كلوريل)
    final isAdco = targetCompany != null &&
        (targetCompany.contains('ادكو') ||
            targetCompany.contains('إدكو') ||
            targetCompany.toLowerCase().contains('adco'));
    final isCloroxName = nameLower.contains('كلوركس') || nameLower.contains('clorox');
    if (isAdco && isCloroxName) {
      isTarget = false;
    }

    // AIR-80: Shoman & Al-Dorra Umbrella Brand Governance and Competitor Sauce Isolation Guard
    final isShomanTenant = targetCompany != null &&
        (targetCompany.contains('شومان') ||
            targetCompany.toLowerCase().contains('shoman') ||
            targetCompany.toLowerCase().contains('shouman'));
    final isDorraTenant = targetCompany != null &&
        (targetCompany.contains('الدرة') ||
            targetCompany.contains('الدره') ||
            targetCompany.contains('درة') ||
            targetCompany.contains('دره') ||
            targetCompany.toLowerCase().contains('dorra') ||
            targetCompany.toLowerCase().contains('durra'));
    final hasDorraBrand = RegExp(
      r'(^|\s)(الدرة|الدره|درة|دره|د\s*ر\s*[هة]|dorra|durra)(\s|$)',
      caseSensitive: false,
    ).hasMatch(nameLower);
    final hasSeyidogluBrand = nameLower.contains('سيد اوغلو') ||
        nameLower.contains('سيد أوغلو') ||
        nameLower.contains('اوغلو') ||
        nameLower.contains('seyidoglu');
    final hasShomanBrand = nameLower.contains('شومان') ||
        nameLower.contains('shoman') ||
        nameLower.contains('shouman');
    final hasAuthorizedShomanDorraBrand =
        hasShomanBrand || hasDorraBrand || hasSeyidogluBrand;

    final hasCompetitorSauceBrand = nameLower.contains('هاينز') ||
        nameLower.contains('heinz') ||
        nameLower.contains('قودي') ||
        nameLower.contains('goody') ||
        nameLower.contains('هارفست') ||
        nameLower.contains('harvest') ||
        nameLower.contains('فاين فودز') ||
        nameLower.contains('كنور') ||
        nameLower.contains('امريكانا') ||
        nameLower.contains('أمريكانا');

    final isAgriculturalCornOrSpice = nameLower.contains('شوشة') ||
        nameLower.contains('شوشه') ||
        nameLower.contains('فشار') ||
        nameLower.contains('حبوب') ||
        nameLower.contains('عطارة') ||
        nameLower.contains('عطاره') ||
        nameLower.contains('بهارات') ||
        nameLower.contains('بذور') ||
        nameLower.contains('فلفل ص') ||
        nameLower.contains('باودر') ||
        nameLower.contains('كمون') ||
        nameLower.contains('فانيليا') ||
        nameLower.contains('دريم') ||
        nameLower.contains('شوكولاتة') ||
        nameLower.contains('شوكولاته') ||
        nameLower.contains('كاكاو') ||
        (nameLower.contains('ذرة') &&
            !nameLower.contains('صلصة') &&
            !nameLower.contains('كاتشب') &&
            !nameLower.contains('صوص') &&
            !nameLower.contains('مربى') &&
            !nameLower.contains('معجون') &&
            !nameLower.contains('خل') &&
            !nameLower.contains('مايونيز') &&
            !nameLower.contains('طحينة') &&
            !nameLower.contains('حلاوة'));

    final isIndependentGrainOrRice = nameLower.contains('فراعنة') ||
        nameLower.contains('الفراعنة') ||
        nameLower.contains('الساعة') ||
        nameLower.contains('الساعه') ||
        nameLower.contains('ريحانة') ||
        nameLower.contains('ريحانه') ||
        nameLower.contains('ارز') ||
        nameLower.contains('أرز');

    if (isShomanTenant || isDorraTenant) {
      if (hasCompetitorSauceBrand || isAgriculturalCornOrSpice || isIndependentGrainOrRice) {
        isTarget = false;
      } else if (hasAuthorizedShomanDorraBrand) {
        isTarget = true;
      }
    }

    // Only auto-infer if isTargetCompany was not explicitly set to false
    if (!hasExplicitIsTarget &&
        !(isAdco && isCloroxName) &&
        !isAgriculturalCornOrSpice &&
        !isIndependentGrainOrRice) {
      if (targetCompany != null && targetCompany.trim().isNotEmpty) {
        if (nameLower.contains(targetCompany.trim().toLowerCase())) {
          isTarget = true;
        }
      }
      if (!isTarget && targetBrands != null && targetBrands.isNotEmpty) {
        for (final tb in targetBrands) {
          final tbLower = tb.trim().toLowerCase();
          if (tbLower.isNotEmpty && nameLower.contains(tbLower)) {
            isTarget = true;
            break;
          }
        }
      }
      if (!isTarget) {
        if (nameLower.contains('تريزيم') ||
            nameLower.contains('تريزم') ||
            nameLower.contains('tresem') ||
            nameLower.contains('كلير') ||
            nameLower.contains('clear') ||
            nameLower.contains('أكس') ||
            nameLower.contains('اكس') ||
            nameLower.contains('axe') ||
            nameLower.contains('ريكسونا') ||
            nameLower.contains('rexona') ||
            nameLower.contains('صنسيلك') ||
            nameLower.contains('صنسلك') ||
            nameLower.contains('sunsilk') ||
            nameLower.contains('دوف') ||
            nameLower.contains('dove') ||
            nameLower.contains('لايفبوي') ||
            nameLower.contains('lifebuoy') ||
            nameLower.contains('لوكس') ||
            nameLower.contains('lux') ||
            nameLower.contains('سيجنال') ||
            nameLower.contains('signal') ||
            nameLower.contains('كلوز اب') ||
            nameLower.contains('close up') ||
            nameLower.contains('فازلين') ||
            nameLower.contains('vaseline') ||
            nameLower.contains('المراعي') ||
            nameLower.contains('almarai') ||
            nameLower.contains('الضحى') ||
            nameLower.contains('doha')) {
          isTarget = true;
        }
      }
    }

    return ExtractedProductItem(
      name: name,
      price: rawPrice,
      quantity: quantity,
      isTargetCompany: isTarget,
      barcode: json['barcode']?.toString().trim() ?? '',
      originalPrice: rawOriginalPrice,
      discountAmount: rawDiscount,
      discountPercent: rawDiscountPercent,
      barcodeSource: json['barcodeSource']?.toString().trim() ?? '',
      barcodeRead: json['barcodeRead']?.toString().trim() ?? '',
      nameRead: json['nameRead']?.toString().trim() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'price': price,
      'quantity': quantity,
      'isTargetCompany': isTargetCompany,
      'barcode': barcode,
      if (originalPrice != null) 'originalPrice': originalPrice,
      'discountAmount': discountAmount,
      'discountPercent': discountPercent,
      'totalPrice': totalPrice,
      'isUnitNormalized': true,
      if (barcodeSource.isNotEmpty) 'barcodeSource': barcodeSource,
      if (barcodeRead.isNotEmpty) 'barcodeRead': barcodeRead,
      if (nameRead.isNotEmpty) 'nameRead': nameRead,
    };
  }

  ExtractedProductItem copyWith({
    String? name,
    double? price,
    int? quantity,
    bool? isTargetCompany,
    String? barcode,
    double? originalPrice,
    double? discountAmount,
    double? discountPercent,
    String? barcodeSource,
    String? barcodeRead,
    String? nameRead,
  }) {
    return ExtractedProductItem(
      name: name ?? this.name,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      isTargetCompany: isTargetCompany ?? this.isTargetCompany,
      barcode: barcode ?? this.barcode,
      originalPrice: originalPrice ?? this.originalPrice,
      discountAmount: discountAmount ?? this.discountAmount,
      discountPercent: discountPercent ?? this.discountPercent,
      barcodeSource: barcodeSource ?? this.barcodeSource,
      barcodeRead: barcodeRead ?? this.barcodeRead,
      nameRead: nameRead ?? this.nameRead,
    );
  }
}

class AiReceiptAnalysisResult {
  final bool isValid;
  final String receiptNumber;
  final double targetCompanyTotal;
  final String receiptDate;

  /// Printed time as 24-hour "HH:MM", '' when it was not clear (TAG-234).
  final String receiptTime;
  final List<ExtractedProductItem> extractedProducts;
  final String storeChainDetected;
  final String branchDetected;
  final bool isBranchMatched;
  final String message;
  final List<String> unfulfilledConditions;
  final int durationMs;
  final double durationSeconds;
  final String kpiRating;
  final String kpiColorHex;
  final int chancesEarned;
  final String matchedRuleId;
  final List<String> matchedRuleIds;
  final String matchedRuleTitle;
  final String matchedRewardValue;
  final double matchedRewardAmount;
  final String matchedRewardType;
  final bool isHandwritten;
  final bool isThermalPosReceipt;
  final bool isTampered;
  final bool isScreenCapture;
  final int fraudRiskScore;
  final List<String> fraudReasons;
  final String storeId;
  final String posNumber;
  final String taxNumber;
  final String commercialReg;
  final String hotline;
  final String branchAddress;
  final String pipelineTierUsed;
  final int aiDurationMs;
  final int dartDurationMs;

  /// How a broken answer was read (TAG-313): `repaired`, `repair_failed`
  /// (its fields only, no lines), or '' for a sound answer.
  final String readingRepair;

  AiReceiptAnalysisResult({
    required this.isValid,
    required this.receiptNumber,
    required this.targetCompanyTotal,
    this.receiptDate = '',
    this.receiptTime = '',
    this.extractedProducts = const [],
    this.storeChainDetected = '',
    this.branchDetected = '',
    this.isBranchMatched = true,
    required this.message,
    this.unfulfilledConditions = const [],
    this.durationMs = 0,
    this.durationSeconds = 0.0,
    String? kpiRating,
    String? kpiColorHex,
    this.chancesEarned = 1,
    this.matchedRuleId = '',
    this.matchedRuleIds = const [],
    this.matchedRuleTitle = '',
    this.matchedRewardValue = '',
    this.matchedRewardAmount = 0.0,
    this.matchedRewardType = '',
    this.isHandwritten = false,
    this.isThermalPosReceipt = true,
    this.isTampered = false,
    this.isScreenCapture = false,
    this.fraudRiskScore = 0,
    this.fraudReasons = const [],
    this.storeId = '',
    this.posNumber = '',
    this.taxNumber = '',
    this.commercialReg = '',
    this.hotline = '',
    this.branchAddress = '',
    this.pipelineTierUsed = 'fast_tier',
    this.aiDurationMs = 0,
    this.dartDurationMs = 0,
    this.readingRepair = '',
  }) : kpiRating =
           kpiRating ??
           calculateKpiRating(
             durationSeconds > 0 ? durationSeconds : (durationMs / 1000.0),
           ),
       kpiColorHex =
           kpiColorHex ??
           calculateKpiColor(
             durationSeconds > 0 ? durationSeconds : (durationMs / 1000.0),
           );

  static String calculateKpiRating(double seconds) {
    if (seconds <= 0.0) return '⚡ فائق السرعة (Ultra Fast)';
    if (seconds < 2.0) return '⚡ فائق السرعة (Ultra Fast)';
    if (seconds <= 3.5) return '🟢 ممتاز (Excellent)';
    if (seconds <= 5.0) return '🟡 مقبول (Acceptable)';
    return '🔴 بطيء (Slow)';
  }

  static String calculateKpiColor(double seconds) {
    if (seconds <= 0.0) return '#00C853';
    if (seconds < 2.0) return '#00C853';
    if (seconds <= 3.5) return '#2E7D32';
    if (seconds <= 5.0) return '#F57F17';
    return '#D50000';
  }

  /// Exactly what [toJson] wrote: a result judged on the server (TAG-273).
  factory AiReceiptAnalysisResult.exact(Map<String, dynamic> j) => AiReceiptAnalysisResult(
        isValid: j['isValid'] == true,
        receiptNumber: '${j['receiptNumber'] ?? ''}',
        targetCompanyTotal: (j['targetCompanyTotal'] as num?)?.toDouble() ?? 0,
        receiptDate: '${j['receiptDate'] ?? ''}',
        receiptTime: '${j['receiptTime'] ?? ''}',
        extractedProducts: [
          for (final p in (j['extractedProducts'] as List?) ?? const [])
            ExtractedProductItem.exact(Map<String, dynamic>.from(p as Map)),
        ],
        storeChainDetected: '${j['storeChainDetected'] ?? ''}',
        branchDetected: '${j['branchDetected'] ?? ''}',
        isBranchMatched: j['isBranchMatched'] == true,
        message: '${j['message'] ?? ''}',
        unfulfilledConditions: [for (final x in (j['unfulfilledConditions'] as List?) ?? const []) '$x'],
        durationMs: (j['durationMs'] as num?)?.toInt() ?? 0,
        durationSeconds: (j['durationSeconds'] as num?)?.toDouble() ?? 0,
        kpiRating: '${j['kpiRating'] ?? ''}',
        kpiColorHex: '${j['kpiColorHex'] ?? ''}',
        chancesEarned: (j['chancesEarned'] as num?)?.toInt() ?? 0,
        matchedRuleId: '${j['matchedRuleId'] ?? ''}',
        matchedRuleIds: [for (final x in (j['matchedRuleIds'] as List?) ?? const []) '$x'],
        matchedRuleTitle: '${j['matchedRuleTitle'] ?? ''}',
        matchedRewardValue: '${j['matchedRewardValue'] ?? ''}',
        matchedRewardAmount: (j['matchedRewardAmount'] as num?)?.toDouble() ?? 0,
        matchedRewardType: '${j['matchedRewardType'] ?? ''}',
        isHandwritten: j['isHandwritten'] == true,
        isThermalPosReceipt: j['isThermalPosReceipt'] == true,
        isTampered: j['isTampered'] == true,
        isScreenCapture: j['isScreenCapture'] == true,
        fraudRiskScore: (j['fraudRiskScore'] as num?)?.toInt() ?? 0,
        fraudReasons: [for (final x in (j['fraudReasons'] as List?) ?? const []) '$x'],
        storeId: '${j['storeId'] ?? ''}',
        posNumber: '${j['posNumber'] ?? ''}',
        taxNumber: '${j['taxNumber'] ?? ''}',
        commercialReg: '${j['commercialReg'] ?? ''}',
        hotline: '${j['hotline'] ?? ''}',
        branchAddress: '${j['branchAddress'] ?? ''}',
        pipelineTierUsed: '${j['pipelineTierUsed'] ?? ''}',
        aiDurationMs: (j['aiDurationMs'] as num?)?.toInt() ?? 0,
        dartDurationMs: (j['dartDurationMs'] as num?)?.toInt() ?? 0,
        readingRepair: '${j['readingRepair'] ?? ''}',
      );

  factory AiReceiptAnalysisResult.fromJson(
    Map<String, dynamic> json, {
    int durationMs = 0,
    String? targetCompany,
    Iterable<String>? targetBrands,
  }) {
    final productsRaw = json['extractedProducts'];
    List<ExtractedProductItem> productsList = [];
    if (productsRaw is List) {
      productsList = productsRaw
          .map(
            (item) => ExtractedProductItem.fromJson(
              Map<String, dynamic>.from(item),
              targetCompany: targetCompany,
              targetBrands: targetBrands,
            ),
          )
          .toList();
    }

    final unfulfilledRaw = json['unfulfilledConditions'];
    List<String> unfulfilledList = [];
    if (unfulfilledRaw is List) {
      unfulfilledList = unfulfilledRaw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    final bool isHandwritten = json['isHandwritten'] == true;
    final bool isThermalPosReceipt =
        json['isThermalPosReceipt'] ?? (!isHandwritten);
    final bool isTampered = json['isTampered'] == true;
    final bool isScreenCapture = json['isScreenCapture'] == true;
    final int fraudRiskScore =
        (json['fraudRiskScore'] as num?)?.toInt() ?? (isHandwritten ? 100 : 0);

    final fraudReasonsRaw = json['fraudReasons'];
    List<String> fraudReasonsList = [];
    if (fraudReasonsRaw is List) {
      fraudReasonsList = fraudReasonsRaw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (isHandwritten &&
        !fraudReasonsList.any(
          (r) => r.contains('يدوياً') || r.contains('خط اليد'),
        )) {
      fraudReasonsList.add(
        'فاتورة محررة يدوياً وغير مطبوعة إلكترونياً من الكاشير',
      );
    }

    final int rawDurationMs = json['durationMs'] is num
        ? (json['durationMs'] as num).toInt()
        : durationMs;
    final double rawDurationSec = json['durationSeconds'] is num
        ? (json['durationSeconds'] as num).toDouble()
        : (rawDurationMs / 1000.0);

    final matchedIdsRaw = json['matchedRuleIds'];
    List<String> parsedRuleIds = [];
    if (matchedIdsRaw is List) {
      parsedRuleIds = matchedIdsRaw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    final primaryRuleId = json['matchedRuleId']?.toString().trim() ?? '';
    if (primaryRuleId.isNotEmpty && !parsedRuleIds.contains(primaryRuleId)) {
      parsedRuleIds.insert(0, primaryRuleId);
    }

    return AiReceiptAnalysisResult(
      isValid: json['isValid'] ?? false,
      // TAG-398: "Trans:203" is saved and checked as 203.
      receiptNumber: ReceiptNumbers.withoutLabel(json['receiptNumber']?.toString() ?? ''),
      targetCompanyTotal:
          (json['targetCompanyTotal'] as num?)?.toDouble() ?? 0.0,
      receiptDate: json['receiptDate']?.toString() ?? '',
      receiptTime: printedReceiptTime(json['receiptTime']),
      extractedProducts: productsList,
      storeChainDetected: json['storeChainDetected']?.toString() ?? json['store_chain_detected']?.toString() ?? '',
      branchDetected: json['branchDetected']?.toString() ?? json['branch_detected']?.toString() ?? '',
      isBranchMatched: json['isBranchMatched'] ?? true,
      message: json['message']?.toString() ?? '',
      unfulfilledConditions: unfulfilledList,
      durationMs: rawDurationMs,
      durationSeconds: rawDurationSec,
      kpiRating: json['kpiRating']?.toString(),
      kpiColorHex: json['kpiColorHex']?.toString(),
      chancesEarned: (json['chancesEarned'] as num?)?.toInt() ?? 1,
      matchedRuleId: primaryRuleId,
      matchedRuleIds: parsedRuleIds,
      matchedRuleTitle: json['matchedRuleTitle']?.toString() ?? '',
      matchedRewardValue: json['matchedRewardValue']?.toString() ?? '',
      matchedRewardAmount:
          (json['matchedRewardAmount'] as num?)?.toDouble() ?? 0.0,
      matchedRewardType: json['matchedRewardType']?.toString() ?? '',
      isHandwritten: isHandwritten,
      isThermalPosReceipt: isThermalPosReceipt,
      isTampered: isTampered,
      isScreenCapture: isScreenCapture,
      fraudRiskScore: fraudRiskScore,
      fraudReasons: fraudReasonsList,
      storeId: json['storeId']?.toString() ?? json['store_id']?.toString() ?? '',
      posNumber: json['posNumber']?.toString() ?? json['pos_number']?.toString() ?? '',
      taxNumber: json['taxNumber']?.toString() ?? json['tax_number']?.toString() ?? '',
      commercialReg: json['commercialReg']?.toString() ?? json['commercial_reg']?.toString() ?? '',
      hotline: json['hotline']?.toString() ?? '',
      branchAddress: json['branchAddress']?.toString() ?? json['branch_address']?.toString() ?? '',
      pipelineTierUsed: json['pipelineTierUsed']?.toString() ?? 'fast_tier',
      aiDurationMs: (json['aiDurationMs'] as num?)?.toInt() ?? 0,
      dartDurationMs: (json['dartDurationMs'] as num?)?.toInt() ?? 0,
      readingRepair: json['readingRepair']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isValid': isValid,
      'receiptNumber': receiptNumber,
      'targetCompanyTotal': targetCompanyTotal,
      'receiptDate': receiptDate,
      'receiptTime': receiptTime,
      'extractedProducts': extractedProducts.map((p) => p.toJson()).toList(),
      'storeChainDetected': storeChainDetected,
      'branchDetected': branchDetected,
      'isBranchMatched': isBranchMatched,
      'message': message,
      'unfulfilledConditions': unfulfilledConditions,
      'durationMs': durationMs,
      'durationSeconds': durationSeconds,
      'kpiRating': kpiRating,
      'kpiColorHex': kpiColorHex,
      'chancesEarned': chancesEarned,
      'matchedRuleId': matchedRuleId,
      'matchedRuleIds': matchedRuleIds,
      'matchedRuleTitle': matchedRuleTitle,
      'matchedRewardValue': matchedRewardValue,
      'matchedRewardAmount': matchedRewardAmount,
      'matchedRewardType': matchedRewardType,
      'isHandwritten': isHandwritten,
      'isThermalPosReceipt': isThermalPosReceipt,
      'isTampered': isTampered,
      'isScreenCapture': isScreenCapture,
      'fraudRiskScore': fraudRiskScore,
      'fraudReasons': fraudReasons,
      'storeId': storeId,
      'posNumber': posNumber,
      'taxNumber': taxNumber,
      'commercialReg': commercialReg,
      'hotline': hotline,
      'branchAddress': branchAddress,
      'pipelineTierUsed': pipelineTierUsed,
      'aiDurationMs': aiDurationMs,
      'dartDurationMs': dartDurationMs,
      if (readingRepair.isNotEmpty) 'readingRepair': readingRepair,
    };
  }

  AiReceiptAnalysisResult copyWith({
    bool? isValid,
    String? receiptNumber,
    double? targetCompanyTotal,
    String? receiptDate,
    String? receiptTime,
    List<ExtractedProductItem>? extractedProducts,
    String? storeChainDetected,
    String? branchDetected,
    bool? isBranchMatched,
    String? message,
    List<String>? unfulfilledConditions,
    int? durationMs,
    double? durationSeconds,
    String? kpiRating,
    String? kpiColorHex,
    int? chancesEarned,
    String? matchedRuleId,
    List<String>? matchedRuleIds,
    String? matchedRuleTitle,
    String? matchedRewardValue,
    double? matchedRewardAmount,
    String? matchedRewardType,
    bool? isHandwritten,
    bool? isThermalPosReceipt,
    bool? isTampered,
    bool? isScreenCapture,
    int? fraudRiskScore,
    List<String>? fraudReasons,
    String? storeId,
    String? posNumber,
    String? taxNumber,
    String? commercialReg,
    String? hotline,
    String? branchAddress,
    String? pipelineTierUsed,
    int? aiDurationMs,
    int? dartDurationMs,
    String? readingRepair,
  }) {
    final double effectiveDurationSec = durationSeconds ?? this.durationSeconds;
    return AiReceiptAnalysisResult(
      isValid: isValid ?? this.isValid,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      targetCompanyTotal: targetCompanyTotal ?? this.targetCompanyTotal,
      receiptDate: receiptDate ?? this.receiptDate,
      receiptTime: receiptTime ?? this.receiptTime,
      extractedProducts: extractedProducts ?? this.extractedProducts,
      storeChainDetected: storeChainDetected ?? this.storeChainDetected,
      branchDetected: branchDetected ?? this.branchDetected,
      isBranchMatched: isBranchMatched ?? this.isBranchMatched,
      message: message ?? this.message,
      unfulfilledConditions:
          unfulfilledConditions ?? this.unfulfilledConditions,
      durationMs: durationMs ?? this.durationMs,
      durationSeconds: effectiveDurationSec,
      kpiRating:
          kpiRating ??
          (durationSeconds != null
              ? calculateKpiRating(effectiveDurationSec)
              : this.kpiRating),
      kpiColorHex:
          kpiColorHex ??
          (durationSeconds != null
              ? calculateKpiColor(effectiveDurationSec)
              : this.kpiColorHex),
      chancesEarned: chancesEarned ?? this.chancesEarned,
      matchedRuleId: matchedRuleId ?? this.matchedRuleId,
      matchedRuleIds: matchedRuleIds ?? this.matchedRuleIds,
      matchedRuleTitle: matchedRuleTitle ?? this.matchedRuleTitle,
      matchedRewardValue: matchedRewardValue ?? this.matchedRewardValue,
      matchedRewardAmount: matchedRewardAmount ?? this.matchedRewardAmount,
      matchedRewardType: matchedRewardType ?? this.matchedRewardType,
      isHandwritten: isHandwritten ?? this.isHandwritten,
      isThermalPosReceipt: isThermalPosReceipt ?? this.isThermalPosReceipt,
      isTampered: isTampered ?? this.isTampered,
      isScreenCapture: isScreenCapture ?? this.isScreenCapture,
      fraudRiskScore: fraudRiskScore ?? this.fraudRiskScore,
      fraudReasons: fraudReasons ?? this.fraudReasons,
      storeId: storeId ?? this.storeId,
      posNumber: posNumber ?? this.posNumber,
      taxNumber: taxNumber ?? this.taxNumber,
      commercialReg: commercialReg ?? this.commercialReg,
      hotline: hotline ?? this.hotline,
      branchAddress: branchAddress ?? this.branchAddress,
      pipelineTierUsed: pipelineTierUsed ?? this.pipelineTierUsed,
      aiDurationMs: aiDurationMs ?? this.aiDurationMs,
      dartDurationMs: dartDurationMs ?? this.dartDurationMs,
      readingRepair: readingRepair ?? this.readingRepair,
    );
  }
}
