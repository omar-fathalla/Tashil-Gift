import '../../features/admin/domain/promotional_rule.dart';
import '../services/reading_product_names.dart';
import 'scan_offer.dart';

/// What one receipt is read and judged with: one campaign, or all the
/// company's campaigns together («كل العروض»). The rep page and the server
/// build it here (TAG-273).
class ScanInputs {
  final ScanOffer _primary;
  final bool isMulti;
  final List<PromotionalRuleItem> rules;
  final List<String> requiredProducts;
  final List<String> allowedBranches;
  final bool isAllBranches;
  final double minimumSpend;

  const ScanInputs._(
    this._primary,
    this.isMulti, {
    required this.rules,
    required this.requiredProducts,
    required this.allowedBranches,
    required this.isAllBranches,
    required this.minimumSpend,
  });

  /// [offers] with their content (products, prompt) read; one for a scan of
  /// one campaign. [primary] is the campaign the page stands on.
  factory ScanInputs.of(List<ScanOffer> offers, {required ScanOffer primary, required bool isMulti}) {
    final products = <String>{};
    void addAll(Iterable<String> values) {
      for (final v in values) {
        if (v.trim().isNotEmpty) products.add(v.trim());
      }
    }

    final keys = <String>{};
    final rules = <PromotionalRuleItem>[];
    for (final offer in offers) {
      isMulti ? addAll(offer.requiredProducts) : products.addAll(offer.requiredProducts);
      for (final r in offer.promotionalRules) {
        if (!isMulti || keys.add('${offer.id}_${r.id.isNotEmpty ? r.id : r.ruleTitle}')) rules.add(r);
        // TAG-101: a set-backed rule gives the prompt its brand words only.
        addAll(r.isSetBacked ? r.productSet!.brandHints : r.selectedProductNames);
        addAll(r.requiredBrands);
      }
    }
    return ScanInputs._(
      primary,
      isMulti,
      rules: rules,
      requiredProducts: products.toList(),
      allowedBranches: isMulti
          ? {
              for (final o in offers)
                for (final b in o.branchNames)
                  if (b.trim().isNotEmpty) b.trim(),
            }.toList()
          : offers.single.branchNames,
      isAllBranches: offers.any((o) => o.isAllBranches),
      minimumSpend: isMulti
          ? 0
          : rules
              .where((r) => r.isSpendBased)
              .map((r) => r.effectiveMinSpend)
              .fold(offers.single.minimumSpend, (min, s) => s > 0 && (min <= 0 || s < min) ? s : min),
    );
  }

  String get targetCompany => _primary.targetCompany;
  String get retailChainName => _primary.retailChainName;
  DateTime? get startDate => isMulti ? null : _primary.startDate;
  DateTime? get endDate => isMulti ? null : _primary.endDate;

  /// Several campaigns keep true: the per-campaign evaluator applies each
  /// campaign's own switch and cap afterwards.
  bool get allowMultipleChances => isMulti || _primary.allowMultipleChances;
  String get multiplierBasis => isMulti ? 'both' : _primary.multiplierBasis;
  int get maxChancesPerReceipt => isMulti ? 0 : _primary.maxChancesPerReceipt;
  String get spendLadderMode => isMulti ? 'exclusive' : _primary.spendLadderMode;
  bool get allowComplementaryReceipts => _primary.allowComplementaryReceipts;

  /// How many product names the reading is given (TAG-256).
  int get readingNames => ReadingProductNames.of(requiredProducts, rules).sentCount;

  /// The campaign's own text plus [extra] (a second read's note).
  String prompt(String customPrompt, [String extra = '']) =>
      [if (!isMulti) customPrompt, extra].where((t) => t.trim().isNotEmpty).join('\n\n');

  /// Branch ids of [offers] in campaign order without repeats, and the name of
  /// each ('' when the campaign has none).
  static ({List<String> ids, List<String> names}) branches(Iterable<ScanOffer> offers) {
    final byId = <String, String>{};
    for (final o in offers) {
      for (var i = 0; i < o.branchIds.length; i++) {
        final id = o.branchIds[i].trim();
        if (id.isNotEmpty) byId.putIfAbsent(id, () => i < o.branchNames.length ? o.branchNames[i] : '');
      }
    }
    return (ids: byId.keys.toList(), names: byId.values.toList());
  }
}
