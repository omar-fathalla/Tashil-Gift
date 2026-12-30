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
  return ProductSetRules.parse((res.data as Map)['rules']);
}
