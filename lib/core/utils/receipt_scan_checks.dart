// 2.0.171+232: two general post-scan checks used by the rep upload screen.
//  A) price sanity: a target-product line whose unit price is far from the
//     company catalog's `referencePrice` is flagged so the screen can run ONE
//     focused AI re-read before deciding.
//  B) spend near-miss: when the only failing condition is spend and the
//     target total is within 10% below the closest spend threshold, the rep
//     is asked to retake the photo instead of getting a final rejection.
import 'dart:math' as math;

import '../../features/admin/domain/event_model.dart';
import '../services/ai_receipt_service.dart';
import '../services/catalog_barcode_fill.dart';
import '../services/company_products_service.dart';

class PriceSanityFlag {
  final String name;
  final double unitPrice;
  final double referencePrice;
  final String matchedBy; // 'barcode' | 'name'
  const PriceSanityFlag(this.name, this.unitPrice, this.referencePrice, this.matchedBy);

  double get ratio => referencePrice > 0 ? unitPrice / referencePrice : 1;

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': unitPrice,
        'ref': double.parse(referencePrice.toStringAsFixed(2)),
        'by': matchedBy,
      };
}

class ReceiptPriceSanity {
  static const double lowRatio = 0.5;
  static const double highRatio = 2.0;

  static String normalize(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[ـ\u064B-\u0652]'), '')
      .replaceAll(RegExp(r'[^\p{L}\s]', unicode: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static Set<String> tokens(String s) =>
      normalize(s).split(' ').where((t) => t.length >= 2).toSet();

  /// Reference price for [line] from catalog items that carry a
  /// `referencePrice`: an exact barcode match wins; otherwise the median of
  /// catalog items that share the line's rarest catalog word and at least
  /// half of its known words (brand words / "خلطة" alone never match).
  /// Null = no reference.
  static (double, String)? referenceFor(
    ExtractedProductItem line,
    List<CompanyProductItem> catalog, {
    Map<String, int>? docFreq,
  }) {
    final bc = line.barcode.trim();
    if (bc.isNotEmpty) {
      for (final c in catalog) {
        if (c.barcode.trim() == bc && (c.referencePrice ?? 0) > 0) {
          return (c.referencePrice!, 'barcode');
        }
      }
    }
    final df = docFreq ?? documentFrequency(catalog);
    // Known tokens, rarest first. The rarest one (e.g. "فيجيتار", not
    // "كنور"/"خلطة") must be shared, plus at least half of all known tokens.
    final known = tokens(line.name).where((t) => (df[t] ?? 0) > 0).toList()
      ..sort((x, y) => df[x]!.compareTo(df[y]!));
    if (known.isEmpty) return null;
    final key = known.first;
    // Even the rarest word is common (e.g. only "كنور خلطة ...") -> no match.
    if (df[key]! > math.max(3, (catalog.length * 0.03).ceil())) return null;
    final need = (known.length / 2).ceil();
    final prices = <double>[];
    for (final c in catalog) {
      final ref = c.referencePrice ?? 0;
      if (ref <= 0) continue;
      final ct = tokens(c.productName);
      if (!ct.contains(key)) continue;
      if (known.where(ct.contains).length >= need) prices.add(ref);
    }
    if (prices.isEmpty) return null;
    prices.sort();
    final m = prices.length ~/ 2;
    final median = prices.length.isOdd ? prices[m] : (prices[m - 1] + prices[m]) / 2;
    return (median, 'name');
  }

  static Map<String, int> documentFrequency(List<CompanyProductItem> catalog) {
    final df = <String, int>{};
    for (final c in catalog) {
      for (final t in tokens(c.productName)) {
        df[t] = (df[t] ?? 0) + 1;
      }
    }
    return df;
  }

  /// Target-company lines whose unit price is <50% or >200% of reference.
  static List<PriceSanityFlag> suspiciousLines(
    List<ExtractedProductItem> lines,
    List<CompanyProductItem> catalog,
  ) {
    if (catalog.every((c) => (c.referencePrice ?? 0) <= 0)) return const [];
    final df = documentFrequency(catalog);
    final out = <PriceSanityFlag>[];
    for (final l in lines) {
      if (!l.isTargetCompany || l.price <= 0) continue;
      final ref = referenceFor(l, catalog, docFreq: df);
      if (ref == null) continue;
      final ratio = l.price / ref.$1;
      if (ratio < lowRatio || ratio > highRatio) {
        out.add(PriceSanityFlag(l.name, l.price, ref.$1, ref.$2));
      }
    }
    return out;
  }

  /// Extra prompt for the single focused re-read.
  static String reReadPrompt(List<PriceSanityFlag> flags) {
    final lines = flags
        .map((f) => '- "${f.name}": قرأت السعر ${f.unitPrice}، والسعر المعتاد حوالي ${f.referencePrice.toStringAsFixed(1)}')
        .join('\n');
    return 'تنبيه تدقيق أسعار: الأصناف التالية أسعارها المقروءة بعيدة جداً عن السعر المعتاد، '
        'ربما أُخذ السعر من سطر مجاور. أعد قراءة كل صنف منها بدقة: خذ الكمية وسعر الوحدة '
        'والإجمالي من سطر أرقام الصنف نفسه فقط (نفس السطر الأفقي لاسم الصنف، أو السطر اللي تحت الاسم مباشرة '
        'لو البون بيطبع الاسم في سطر لوحده فوق الأرقام، زي جملة ماركت)، وتأكد أن الكمية × سعر الوحدة = إجمالي السطر. '
        'لا تغيّر السعر إلا لو كان المطبوع فعلاً مختلفاً، ولا تخترع أرقاماً:\n$lines';
  }

  /// The re-read is used only if it has target products and fewer suspicious
  /// lines than the original (i.e. it actually corrected something).
  static bool reReadIsBetter({
    required List<PriceSanityFlag> before,
    required List<PriceSanityFlag> after,
    required AiReceiptAnalysisResult reRead,
  }) {
    final hasTarget = reRead.extractedProducts.any((p) => p.isTargetCompany) ||
        reRead.targetCompanyTotal > 0;
    return hasTarget && after.length < before.length;
  }
}

class SpendNearMiss {
  final String campaignId;
  final String campaignName;
  final String ruleTitle;
  final double total;
  final double threshold;
  const SpendNearMiss(this.campaignId, this.campaignName, this.ruleTitle, this.total, this.threshold);

  double get gap => threshold - total;

  Map<String, dynamic> toJson() => {
        'campaign_id': campaignId,
        'rule': ruleTitle,
        'total': total,
        'threshold': threshold,
        'gap': double.parse(gap.toStringAsFixed(2)),
      };
}

class ReceiptNearMiss {
  static const double window = 0.10;

  /// TAG-149: [total] reaches at least one spend threshold of [campaigns]
  /// (so the company total was enough and only the eligible amount fell
  /// short).
  static bool meetsAnyThreshold({
    required double total,
    required List<EventModel> campaigns,
  }) {
    if (total <= 0) return false;
    for (final ev in campaigns) {
      if (ev.minimumSpend > 0 && total >= ev.minimumSpend) return true;
      for (final r in ev.promotionalRules) {
        if (r.isSpendBased && !r.isCombo && r.effectiveMinSpend > 0 &&
            total >= r.effectiveMinSpend) {
          return true;
        }
      }
    }
    return false;
  }

  /// Closest spend threshold (after tolerance) the [total] misses by at most
  /// 10%, across [campaigns]. Null when any spend threshold is already met
  /// (then spend is not what failed), when nothing is within 10%, or when the
  /// campaigns have no spend thresholds.
  static SpendNearMiss? find({
    required double total,
    required List<EventModel> campaigns,
  }) {
    if (total <= 0) return null;
    SpendNearMiss? best;
    for (final ev in campaigns) {
      final thresholds = <(String, double)>[
        if (ev.minimumSpend > 0) ('minimumSpend', ev.minimumSpend),
        for (final r in ev.promotionalRules)
          if (r.isSpendBased && !r.isCombo && r.effectiveMinSpend > 0)
            (r.ruleTitle, r.effectiveMinSpend),
      ];
      for (final t in thresholds) {
        if (total >= t.$2) return null;
        if (total >= t.$2 * (1 - window)) {
          final c = SpendNearMiss(ev.id, ev.eventName, t.$1, total, t.$2);
          if (best == null || c.gap < best.gap) best = c;
        }
      }
    }
    return best;
  }
}

/// TAG-149 / TAG-160: is [p] counted by spend rule [rule] of one campaign's
/// [rules]? A «all company except» rule (TAG-128) uses its scope, the same
/// check the matcher and the claim use; any other rule uses its lists
/// (barcode, catalog name, or an allowed brand word). Set-backed rules must be
/// hydrated first ([ProductSetMembership.hydrateEvent]).
bool isEligibleSpendLine(
  ExtractedProductItem p,
  PromotionalRuleItem rule,
  List<PromotionalRuleItem> rules,
) =>
    rule.hasProductScope
        ? PromotionalRuleMatcher.productScopeMember(p, rule, rules)
        : PromotionalRuleMatcher.hasExplicitSpendMembership(p, rule, rules);

/// TAG-149: the amount the offer actually counts: for each spend rule (not a
/// combo) the lines that are members of that rule, the best rule wins. Null
/// when there is no such rule. [rules] are ONE campaign's rules (a scope's
/// excluded rule ids are looked up among them). Same membership the
/// rejection message «إجمالي قيمة المشتريات المؤهلة» is built from, so the
/// «المبلغ المؤهل» row agrees with it.
double? eligibleSpendAmount({
  required List<ExtractedProductItem> products,
  required List<PromotionalRuleItem> rules,
}) {
  double? best;
  for (final rule in rules) {
    if (!rule.isSpendBased || rule.isCombo) continue;
    var sum = 0.0;
    for (final p in products) {
      if (isEligibleSpendLine(p, rule, rules)) sum += p.actualLineSpend;
    }
    if (best == null || sum > best) best = sum;
  }
  return best;
}

/// TAG-160: [eligibleSpendAmount] over several campaigns (the «all offers»
/// scan), each judged with its own rules; the best campaign wins.
double? eligibleSpendAmountForCampaigns({
  required List<ExtractedProductItem> products,
  required List<List<PromotionalRuleItem>> ruleGroups,
}) {
  double? best;
  for (final rules in ruleGroups) {
    final v = eligibleSpendAmount(products: products, rules: rules);
    if (v != null && (best == null || v > best)) best = v;
  }
  return best;
}

/// TAG-160: the company's lines (with a price) that no spend rule of any
/// campaign counts, in receipt order. Empty when no campaign has a spend
/// rule (nothing to compare with). Lines of other companies never show.
List<ExtractedProductItem> unmatchedCompanyLines({
  required List<ExtractedProductItem> products,
  required List<List<PromotionalRuleItem>> ruleGroups,
}) {
  final hasSpendRule = ruleGroups.any(
    (rules) => rules.any((r) => r.isSpendBased && !r.isCombo),
  );
  if (!hasSpendRule) return const [];
  return [
    for (final p in products)
      if (p.isTargetCompany &&
          p.actualLineSpend > 0 &&
          !ruleGroups.any(
            (rules) => rules.any(
              (r) =>
                  r.isSpendBased &&
                  !r.isCombo &&
                  isEligibleSpendLine(p, r, rules),
            ),
          ))
        p,
  ];
}

/// TAG-160: the «التفاصيل» lines for [lines]: one per line up to
/// [maxLines], then one summary line. English digits, the country's currency.
List<String> unmatchedLineReasons(
  List<ExtractedProductItem> lines, {
  required bool isArabic,
  required String currency,
  int maxLines = 2,
}) {
  String amount(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
  final out = <String>[
    for (final p in lines.take(maxLines))
      isArabic
          ? '«${p.name.trim()}» ${amount(p.actualLineSpend)} $currency: ما اتحسبش في العرض لأنه مش متطابق مع صنف من أصناف العرض.'
          : '"${p.name.trim()}" ${amount(p.actualLineSpend)} $currency: not counted, it does not match an offer item.',
  ];
  final rest = lines.length - maxLines;
  if (rest > 0) {
    final restSum = lines
        .skip(maxLines)
        .fold<double>(0, (a, p) => a + p.actualLineSpend);
    out.add(
      isArabic
          ? 'وكمان $rest من أصناف الشركة ما اتحسبتش (${amount(restSum)} $currency).'
          : 'And $rest more company lines not counted (${amount(restSum)} $currency).',
    );
  }
  return out;
}

/// TAG-160: [main] reasons with [unmatched] right after the first one, so
/// the dialog's first rows (it shows 5) keep the rejection reason and the
/// lines that explain it.
List<String> withUnmatchedReasons(List<String> main, List<String> unmatched) {
  if (unmatched.isEmpty) return main;
  if (main.isEmpty) return unmatched;
  return [main.first, ...unmatched, ...main.skip(1)];
}

/// TAG-168: one item (repeated lines added up) that no offer rule accepted.
class UncountedItem {
  final String name;
  final double amount;
  const UncountedItem(this.name, this.amount);
}

/// TAG-168: the items a refusal shows as not counted, most expensive first
/// (receipt order on a tie). A receipt can hold many, so only [visible] show
/// in the dialog, [more] go under «التفاصيل», and the rest are summed up.
class UncountedItems {
  static const int maxVisible = 2;
  static const int maxMore = 10;

  final List<UncountedItem> items;
  const UncountedItems(this.items);

  List<UncountedItem> get visible => items.take(maxVisible).toList();
  List<UncountedItem> get afterVisible => items.skip(maxVisible).toList();
  List<UncountedItem> get more => afterVisible.take(maxMore).toList();
  List<UncountedItem> get afterMore => afterVisible.skip(maxMore).toList();

  static String amountText(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  /// «وكمان 14 صنف بـ 830 ج.م», or null when [rest] is empty.
  static String? summaryText(
    List<UncountedItem> rest, {
    required bool isArabic,
    required String currency,
  }) {
    if (rest.isEmpty) return null;
    final n = rest.length;
    final sum = amountText(rest.fold<double>(0, (a, i) => a + i.amount));
    if (!isArabic) {
      return 'And $n more ${n == 1 ? 'item' : 'items'}: $sum $currency';
    }
    final count = switch (n) {
      1 => 'صنف واحد',
      2 => 'صنفين',
      <= 10 => '$n أصناف',
      _ => '$n صنف',
    };
    return 'وكمان $count بـ $sum $currency';
  }

  /// The company's lines that no rule of any campaign accepts. Null when
  /// there are none, when no campaign has a spend rule (same as
  /// [unmatchedCompanyLines]), or when [catalogFailed]: the offer items did
  /// not load, so nothing can be said about a line.
  static UncountedItems? of({
    required List<ExtractedProductItem> products,
    required List<List<PromotionalRuleItem>> ruleGroups,
    required bool catalogFailed,
  }) {
    if (catalogFailed) return null;
    final lines = unmatchedCompanyLines(
      products: products,
      ruleGroups: ruleGroups,
    ).where(
      (p) => !ruleGroups.any(
        (rules) => PromotionalRuleMatcher.acceptedByAnyRule(p, rules),
      ),
    );
    // Same barcode, or same name when the line has none. The first name read
    // is kept.
    final byKey = <String, UncountedItem>{};
    for (final p in lines) {
      final barcode = p.barcode.trim();
      final key = barcode.isNotEmpty
          ? 'b:$barcode'
          : 'n:${CatalogBarcodeFill.normalize(p.name)}';
      final seen = byKey[key];
      byKey[key] = UncountedItem(
        seen?.name ?? p.name.trim(),
        (seen?.amount ?? 0) + p.actualLineSpend,
      );
    }
    if (byKey.isEmpty) return null;
    final items = byKey.values.toList();
    final order = {for (var i = 0; i < items.length; i++) items[i]: i};
    items.sort((a, b) {
      final byAmount = b.amount.compareTo(a.amount);
      return byAmount != 0 ? byAmount : order[a]!.compareTo(order[b]!);
    });
    return UncountedItems(items);
  }
}
