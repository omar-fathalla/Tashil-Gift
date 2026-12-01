import 'package:al_mraay/core/services/firebase_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';

/// Members of one set-backed rule that a receipt's lines hit.
class ProductSetMembers {
  final List<String> barcodes;
  final List<String> names;
  const ProductSetMembers({this.barcodes = const [], this.names = const []});
}

/// Loads [ProductSetMembers] for one campaign and one receipt. Returns a map
/// keyed by [ProductSetMembership.key] (rule id + set version).
typedef ProductSetMemberLoader = Future<Map<String, ProductSetMembers>> Function(
  String eventId,
  List<Map<String, String>> lines,
);

/// Thrown when a set-backed rule's members could not be loaded. The receipt
/// must not be judged on empty lists (that would read as "no product").
class ProductSetUnavailableException implements Exception {
  final String message;
  const ProductSetUnavailableException([
    this.message = 'تعذر قراءة منتجات الحملة حالياً. حاول تاني بعد شوية.',
  ]);
  @override
  String toString() => message;
}

/// TAG-101 (TAG-99 phase 2): a rule whose products live in
/// `events/{id}/products` keeps only a summary on the campaign doc. Before the
/// app's [PromotionalRuleMatcher] judges a receipt, the rule's lists are
/// rebuilt from that receipt's lines by the server callable
/// `resolveReceiptProductSets` — the same rebuild the claim does
/// (functions/product_set.js hydrateEventProductSets) — so the page and the
/// server read the same members.
///
/// Rules that are not set-backed are returned unchanged (zero change for
/// every existing campaign).
class ProductSetMembership {
  ProductSetMembership._();

  /// Replaceable for tests.
  static ProductSetMemberLoader loader = _callableLoader;

  static final Map<String, Map<String, ProductSetMembers>> _memo = {};

  static String key(String ruleId, String version) => '$ruleId|$version';

  static bool needsMembers(Iterable<PromotionalRuleItem> rules) => rules.any((r) => r.isSetBacked);

  static List<Map<String, String>> linesOf(Iterable<dynamic> products) => [
        for (final p in products)
          {
            'barcode': (p.barcode as String?)?.trim() ?? '',
            'name': (p.name as String?)?.trim() ?? '',
          },
      ];

  /// [rules] with each set-backed rule's lists replaced by the members
  /// [products] hit. One callable per campaign per receipt (memoized on the
  /// lines, so the scan and the page share one call).
  static Future<List<PromotionalRuleItem>> hydrate(
    List<PromotionalRuleItem> rules,
    Iterable<dynamic> products,
  ) async {
    if (!needsMembers(rules)) return rules;
    final lines = linesOf(products);
    final linesKey = lines.map((l) => '${l['barcode']}\u0001${l['name']}').join('\u0002');
    final eventIds = <String>{
      for (final r in rules)
        if (r.isSetBacked) r.productSet!.eventId,
    };
    if (eventIds.contains('')) throw const ProductSetUnavailableException();
    final members = <String, ProductSetMembers>{};
    for (final eventId in eventIds) {
      final memoKey = '$eventId\u0003$linesKey';
      var loaded = _memo[memoKey];
      if (loaded == null) {
        try {
          loaded = await loader(eventId, lines);
        } catch (_) {
          throw const ProductSetUnavailableException();
        }
        if (_memo.length > 20) _memo.clear();
        _memo[memoKey] = loaded;
      }
      members.addAll(loaded);
    }
    return apply(rules, members);
  }

  /// Pure part of [hydrate]: a set-backed rule gets exactly the loaded
  /// members of its own version (none when the receipt hits none).
  static List<PromotionalRuleItem> apply(
    List<PromotionalRuleItem> rules,
    Map<String, ProductSetMembers> members,
  ) {
    return [
      for (final r in rules)
        if (!r.isSetBacked)
          r
        else
          r.copyWith(
            selectedBarcodes: members[key(r.id, r.productSet!.version)]?.barcodes ?? const [],
            selectedProductNames: members[key(r.id, r.productSet!.version)]?.names ?? const [],
            selectedProductIds: const [],
          ),
    ];
  }

  /// Same campaign with its set-backed rules hydrated for [products].
  static Future<EventModel> hydrateEvent(EventModel event, Iterable<dynamic> products) async {
    if (!needsMembers(event.promotionalRules)) return event;
    return event.copyWith(promotionalRules: await hydrate(event.promotionalRules, products));
  }

  static Future<Map<String, ProductSetMembers>> _callableLoader(
    String eventId,
    List<Map<String, String>> lines,
  ) async {
    final res = await scopedFunctions()
        .httpsCallable('resolveReceiptProductSets')
        .call<dynamic>({'eventId': eventId, 'lines': lines.take(80).toList()});
    final data = Map<String, dynamic>.from(res.data as Map);
    final rules = Map<String, dynamic>.from((data['rules'] as Map?) ?? const {});
    List<String> strings(Object? v) => (v as List?)?.map((e) => e.toString()).toList() ?? const [];
    return {
      for (final entry in rules.entries)
        key(entry.key, (entry.value as Map)['productSetVersion']?.toString() ?? ''): ProductSetMembers(
          barcodes: strings((entry.value as Map)['selectedBarcodes']),
          names: strings((entry.value as Map)['selectedProductNames']),
        ),
    };
  }
}
