import '../scan/product_set_membership.dart';
import 'firebase_scope.dart';

/// Members of the set-backed rules, from the server callable (TAG-101).
Future<Map<String, ProductSetMembers>> defaultProductSetLoader(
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
      ProductSetRules.key(entry.key, (entry.value as Map)['productSetVersion']?.toString() ?? ''): ProductSetMembers(
        barcodes: strings((entry.value as Map)['selectedBarcodes']),
        names: strings((entry.value as Map)['selectedProductNames']),
      ),
  };
}
