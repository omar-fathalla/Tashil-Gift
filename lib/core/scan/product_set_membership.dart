import '../../features/admin/domain/promotional_rule.dart';
// The app asks the callable; the compiled server scan has no Flutter, so it
// gets a loader that refuses until the function sets its own (TAG-273).
import 'product_set_loader_server.dart' if (dart.library.ui) '../services/product_set_loader_app.dart';

/// Members of one set-backed rule that a receipt's lines hit.
class ProductSetMembers {
  final List<String> barcodes;
  final List<String> names;
  const ProductSetMembers({this.barcodes = const [], this.names = const []});
}

/// Lines one member lookup answers (functions/campaign_product_set.js), and the
/// most it can answer when the server says so (TAG-315).
const int kSetLookupLines = 80;
const int kMaxSetLookupLines = 320;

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
abstract final class ProductSetRules {
  /// Replaceable for tests and by the server.
  static ProductSetMemberLoader loader = defaultProductSetLoader;

  static int _lookupLines = kSetLookupLines;

  /// Lines the server answers in one lookup now. It is sent with the catalog of
  /// each receipt of a set-backed campaign; anything else is [kSetLookupLines].
  static int get lookupLines => _lookupLines;
  static set lookupLines(Object? fromServer) => _lookupLines =
      fromServer is num ? fromServer.toInt().clamp(kSetLookupLines, kMaxSetLookupLines) : kSetLookupLines;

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

  /// The `rules` of a `resolveReceiptProductSets` answer, by [key].
  static Map<String, ProductSetMembers> parse(Object? rules) {
    List<String> strings(Object? v) => (v as List?)?.map((e) => e.toString()).toList() ?? const [];
    return {
      for (final entry in Map<String, dynamic>.from((rules as Map?) ?? const {}).entries)
        key(entry.key, (entry.value as Map)['productSetVersion']?.toString() ?? ''): ProductSetMembers(
          barcodes: strings((entry.value as Map)['selectedBarcodes']),
          names: strings((entry.value as Map)['selectedProductNames']),
        ),
    };
  }

  /// [rules] with each set-backed rule's lists replaced by the members
  /// [products] hit. One callable per campaign per receipt (memoized on the
  /// lines, so the scan and the page share one call).
  static Future<List<PromotionalRuleItem>> hydrate(
    List<PromotionalRuleItem> rules,
    Iterable<dynamic> products,
  ) async {
    if (!needsMembers(rules)) return rules;
    final lines = linesOf(products);
    final eventIds = <String>{
      for (final r in rules)
        if (r.isSetBacked) r.productSet!.eventId,
    };
    if (eventIds.contains('')) throw const ProductSetUnavailableException();
    final members = <String, ProductSetMembers>{};
    for (final eventId in eventIds) {
      final memoKey = _memoKey(eventId, rules, lines);
      var loaded = _memo[memoKey];
      if (loaded == null) {
        try {
          loaded = await loader(eventId, lines);
        } catch (_) {
          throw const ProductSetUnavailableException();
        }
        _keep(memoKey, loaded);
      }
      members.addAll(loaded);
    }
    return apply(rules, members);
  }

  /// The versions are part of the key: a server process outlives an edit of
  /// the campaign, and members of the old version match no rule.
  static String _memoKey(String eventId, Iterable<PromotionalRuleItem> rules, List<Map<String, String>> lines) {
    final versions = {
      for (final r in rules)
        if (r.isSetBacked && r.productSet!.eventId == eventId) r.productSet!.version,
    };
    final linesKey = lines.map((l) => '${l['barcode']}\u0001${l['name']}').join('\u0002');
    return '$eventId\u0003${versions.join(',')}\u0003$linesKey';
  }

  static void _keep(String memoKey, Map<String, ProductSetMembers> members) {
    if (_memo.length > 20) _memo.clear();
    _memo[memoKey] = members;
  }

  /// TAG-273: the server judged [products] and sent the members it used, so
  /// [hydrate] needs no call for them. Ignored when they are of another version
  /// of the campaign than [rules].
  static void remember(
    String eventId,
    Iterable<PromotionalRuleItem> rules,
    Iterable<dynamic> products,
    Object? answer,
  ) {
    final members = parse(answer);
    final own = [for (final r in rules) if (r.isSetBacked) r];
    if (own.isEmpty || own.any((r) => !members.containsKey(key(r.id, r.productSet!.version)))) return;
    _keep(_memoKey(eventId, own, linesOf(products)), members);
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
}
