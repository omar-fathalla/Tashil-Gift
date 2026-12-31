// TAG-205 (AIR-107): one automatic second read before a spend-only refusal.
//
// The same photo can come back with a line missing or a name misread on one
// read and right on the next. When the offer amount is the only thing that
// fails, the rep page reads the photo once more before it refuses. The second
// read is used whole or not at all: it must be the same paper and it must meet
// the offer by itself, so it can never lower a result, and nothing is saved
// between the two reads. Which product a line is stays with the name, barcode
// and close-guess rules; the checks here only compare the two reads.
import 'dart:async';

import '../utils/arabic_digits.dart';
import 'price_sanity.dart';
import 'promotional_rule_matcher.dart';
import 'receipt_lines.dart';
import 'scan_offer.dart';

class SecondRead {
  const SecondRead._();

  /// The rep waits at most this long for the second read.
  static const Duration ceiling = Duration(seconds: 25);

  /// Neutral on purpose: nothing about the offer, the amount or the items, so
  /// the reading is not led to a result.
  static const String prompt =
      'قراية تانية مستقلة لنفس الفاتورة: اقرا جدول الأصناف من أول سطر لآخر سطر.';

  /// TAG-107: another full read runs only when the first took less than this;
  /// otherwise the rep would wait twice.
  static const Duration skipAfter = Duration(seconds: 25);
  static bool shouldReadAgain(Duration firstRead) => firstRead < skipAfter;

  /// Whether [result] earns something from at least one of [campaigns].
  static bool meetsOffer(
    AiReceiptAnalysisResult result,
    List<ScanOffer> campaigns,
  ) =>
      campaigns.any((e) => _meets(result, e));

  static bool _meets(AiReceiptAnalysisResult result, ScanOffer e) {
    if (e.promotionalRules.isEmpty) {
      return result.targetCompanyTotal >= e.minimumSpend;
    }
    return PromotionalRuleMatcher.matchAllWithMultipliers(
      result: result,
      promotionalRules: e.promotionalRules,
      allowCampaignMultipliers: e.allowMultipleChances,
      maxUnitsPerReceipt: e.maxChancesPerReceipt,
      spendLadderMode: e.spendLadderMode,
    ).isNotEmpty;
  }

  static bool _hasSpendCondition(ScanOffer e) => e.promotionalRules.isEmpty
      ? e.minimumSpend > 0
      : e.promotionalRules.any((r) => r.isSpendBased);

  static List<ExtractedProductItem> _companyLines(AiReceiptAnalysisResult r) =>
      [for (final p in r.extractedProducts) if (p.isTargetCompany) p];

  /// Why the photo is read again (stored on the receipt), or null for no
  /// second read. [otherConditionsMet]: chain, date and every written reason
  /// are fine, so only the amount fails.
  static String? reasonFor({
    required AiReceiptAnalysisResult result,
    required List<ScanOffer> campaigns,
    required bool otherConditionsMet,
    required bool catalogFailed,
    required bool alreadyReadTwice,
    required Duration firstRead,
  }) {
    if (alreadyReadTwice || catalogFailed) return null;
    if (!shouldReadAgain(firstRead)) return null;
    if (result.isHandwritten ||
        result.isTampered ||
        result.isScreenCapture ||
        !result.isThermalPosReceipt ||
        !result.isBranchMatched ||
        !otherConditionsMet) {
      return null;
    }
    // Without a number the two reads can't be tied to the same paper.
    if (_digits(result.receiptNumber).isEmpty) return null;
    if (!campaigns.any(_hasSpendCondition)) return null;
    if (meetsOffer(result, campaigns)) return null;
    if (_companyLines(result).isEmpty) return 'no_company_lines';
    return 'short_amount';
  }

  /// Null when [second] replaces [first]; otherwise why it does not.
  static String? refusalOf({
    required AiReceiptAnalysisResult first,
    required AiReceiptAnalysisResult second,
    required List<ScanOffer> campaigns,
    required bool hasPriceFlags,
  }) {
    if (!second.isValid) return 'not_valid';
    if (_digits(first.receiptNumber) != _digits(second.receiptNumber)) {
      return 'other_number';
    }
    if (first.receiptDate.trim() != second.receiptDate.trim()) {
      return 'other_date';
    }
    if (!meetsOffer(second, campaigns)) return 'still_short';
    if (hasPriceFlags) return 'price_flags';
    if (_lostDiscounts(first, second)) return 'lost_discounts';
    if (!_sharesLines(first, second)) return 'other_lines';
    return null;
  }

  /// Reads once more and returns what the page goes on with, plus the
  /// `second_read` map saved on the receipt. Never throws: a failed or slow
  /// read leaves [first] as it is. [hydrate] loads the set-backed rules for
  /// the given lines, and is called again for [first] when it stays.
  static Future<(AiReceiptAnalysisResult, Map<String, dynamic>)> run({
    required String reason,
    required AiReceiptAnalysisResult first,
    required Future<AiReceiptAnalysisResult> Function() read,
    required Future<void> Function(List<ExtractedProductItem>) hydrate,
    required Future<bool> Function(List<ExtractedProductItem>) hasPriceFlags,
    required List<ScanOffer> Function() campaigns,
  }) async {
    final watch = Stopwatch()..start();
    AiReceiptAnalysisResult? second;
    String? notUsed;
    try {
      final r = second = await read();
      await hydrate(r.extractedProducts);
      notUsed = refusalOf(
        first: first,
        second: r,
        campaigns: campaigns(),
        hasPriceFlags: await hasPriceFlags(r.extractedProducts),
      );
    } catch (e) {
      notUsed = e is TimeoutException ? 'timeout' : 'error';
    }
    final used = second != null && notUsed == null;
    if (!used) await hydrate(first.extractedProducts);
    watch.stop();
    return (
      used
          ? second.copyWith(durationMs: first.durationMs + second.durationMs)
          : first,
      {
        'reason': reason,
        'used': used,
        'not_used': ?notUsed,
        'ms': watch.elapsedMilliseconds,
        'first_total': first.targetCompanyTotal,
        'first_lines': first.extractedProducts.length,
        'second_total': ?second?.targetCompanyTotal,
        'second_lines': ?second?.extractedProducts.length,
      },
    );
  }

  static String _digits(String number) =>
      number.toEnglishDigits().replaceAll(RegExp(r'[^0-9]+'), ' ').trim();

  /// The first read saw discounts and the second one has none: it took the
  /// price before the discount, so its total is too high.
  static bool _lostDiscounts(
    AiReceiptAnalysisResult first,
    AiReceiptAnalysisResult second,
  ) {
    bool discounted(ExtractedProductItem p) => (p.originalPrice ?? 0) > p.price + 0.01;
    return _companyLines(first).any(discounted) &&
        !_companyLines(second).any(discounted);
  }

  /// Two thirds of the first read's company lines are in the second one (the
  /// TAG-227 rule). A line is the same by barcode, name or line amount.
  static bool _sharesLines(
    AiReceiptAnalysisResult first,
    AiReceiptAnalysisResult second,
  ) {
    final before = _companyLines(first);
    final left = _companyLines(second);
    var shared = 0;
    for (final a in before) {
      final i = left.indexWhere((b) => _sameLine(a, b));
      if (i < 0) continue;
      left.removeAt(i);
      shared++;
    }
    return shared * 3 >= before.length * 2;
  }

  static bool _sameLine(ExtractedProductItem a, ExtractedProductItem b) {
    final code = a.barcode.trim();
    if (code.isNotEmpty && code == b.barcode.trim()) return true;
    final name = PriceSanity.normalize(a.name);
    if (name.isNotEmpty && name == PriceSanity.normalize(b.name)) {
      return true;
    }
    return a.actualLineSpend > 0 &&
        (a.actualLineSpend - b.actualLineSpend).abs() < 0.01;
  }
}
