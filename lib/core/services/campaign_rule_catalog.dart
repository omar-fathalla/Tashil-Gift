/// TAG-149: the products a receipt is matched against at upload time.
///
/// The rep page used to wait for the whole company catalog before the scan
/// (up to 27 s on a slow phone), and when it timed out the barcode fill
/// (TAG-126) had nothing to work with, so qualifying receipts were rejected.
/// Only the products picked in the campaign's offer rules matter for the
/// offer, and their names and barcodes are already on the campaign doc. When
/// every rule is a plain list rule, those lists are the catalog of the scan and
/// `company_products` is not read at all.
///
/// The company catalog is still needed when a rule:
/// * is set-backed (TAG-101): its lists live in `events/{id}/products` and the
///   doc carries only a summary;
/// * has a `productScope` (TAG-128 «all company products except»);
/// * lets brand words count (`matchBrandWords` true, or null on rules saved
///   before TAG-102), or is a combo with required brands;
/// * names no product;
/// * has name and barcode lists that do not line up (different lengths, or an
///   empty entry): the pairs can't be trusted, so the list is not used.
library;

import '../../features/admin/domain/promotional_rule.dart';
import 'catalog_barcode_fill.dart';

/// `catalog_load.source` when the scan used the campaign rule lists.
const String kCatalogSourceCampaignRules = 'campaign_rules';

/// `catalog_load.source` when the scan used the company catalog.
const String kCatalogSourceCompanyCatalog = 'company_catalog';

class CampaignRuleCatalog {
  /// The products of the rules (one per barcode), or null when the company
  /// catalog is needed ([reason] says why).
  final List<CatalogProductRef>? items;

  /// `campaign_rules` when [items] is set, otherwise why not: `no_rules`,
  /// `set_backed`, `product_scope`, `brand_words`, `no_listed_items`,
  /// `misaligned`, or `campaign_without_rules` («كل عروض الشركة» with a
  /// campaign that has no rules).
  final String reason;

  /// Id (or title) of the first rule that needs the company catalog.
  final String ruleId;

  const CampaignRuleCatalog._(this.items, this.reason, [this.ruleId = '']);

  bool get usesRules => items != null;

  /// What is saved on the receipt (`catalog_load`) when [usesRules].
  Map<String, dynamic> toDiagnostics() => {
        'status': 'ok',
        'source': kCatalogSourceCampaignRules,
        'count': items?.length ?? 0,
        'ms': 0,
      };

  /// Why a rule can't give the scan its products, or null when it can.
  static String? _ruleProblem(PromotionalRuleItem r) {
    if (r.isSetBacked) return 'set_backed';
    if (r.hasProductScope) return 'product_scope';
    if (r.matchBrandWords != false) return 'brand_words';
    if (r.conditionType == 'combo_spend' &&
        r.requiredBrands.any((b) => b.trim().isNotEmpty)) {
      return 'brand_words';
    }
    if (!r.hasListedItems) return 'no_listed_items';
    final names = r.selectedProductNames;
    final barcodes = r.selectedBarcodes;
    if (names.length != barcodes.length) return 'misaligned';
    for (var i = 0; i < names.length; i++) {
      if (names[i].trim().isEmpty || barcodes[i].trim().isEmpty) {
        return 'misaligned';
      }
    }
    return null;
  }

  /// Same as [fromRules] for a scan over several campaigns of one company
  /// («كل عروض الشركة»): every campaign must have at least one rule. A
  /// campaign with no rules is judged on the company total with its minimum
  /// spend, which needs the whole company catalog, so the scan loads it.
  static CampaignRuleCatalog fromCampaigns(
    Iterable<List<PromotionalRuleItem>> campaignRules,
  ) {
    final perCampaign = campaignRules.toList();
    if (perCampaign.isEmpty) {
      return const CampaignRuleCatalog._(null, 'no_rules');
    }
    if (perCampaign.any((rules) => rules.isEmpty)) {
      return const CampaignRuleCatalog._(null, 'campaign_without_rules');
    }
    return fromRules([for (final rules in perCampaign) ...rules]);
  }

  static CampaignRuleCatalog fromRules(Iterable<PromotionalRuleItem> rules) {
    final list = rules.toList();
    if (list.isEmpty) return const CampaignRuleCatalog._(null, 'no_rules');
    final byBarcode = <String, CatalogProductRef>{};
    for (final r in list) {
      final problem = _ruleProblem(r);
      if (problem != null) {
        return CampaignRuleCatalog._(
          null,
          problem,
          r.id.isNotEmpty ? r.id : r.ruleTitle,
        );
      }
      for (var i = 0; i < r.selectedBarcodes.length; i++) {
        final barcode = r.selectedBarcodes[i].trim();
        byBarcode.putIfAbsent(
          barcode,
          () => CatalogProductRef(
            name: r.selectedProductNames[i].trim(),
            barcode: barcode,
          ),
        );
      }
    }
    return CampaignRuleCatalog._(
      List.unmodifiable(byBarcode.values),
      kCatalogSourceCampaignRules,
    );
  }
}

/// TAG-149: how many times «حاول مرة أخرى» (catalog failure) is offered
/// for the same photos before the rep gets the normal rejection.
const int kMaxCatalogRetries = 2;

/// Counts catalog retries per set of photos ([key] = the photos' paths).
class CatalogRetryBudget {
  CatalogRetryBudget({this.max = kMaxCatalogRetries});

  final int max;
  String? _key;
  int _used = 0;

  /// True (and counts it) while the same photos have retries left. New photos
  /// start a fresh count.
  bool take(String key) {
    if (key != _key) {
      _key = key;
      _used = 0;
    }
    if (_used >= max) return false;
    _used++;
    return true;
  }
}
