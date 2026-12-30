import '../scan/product_set_membership.dart';
import 'firebase_scope.dart';

/// Members of the set-backed rules, from the server callable (TAG-101).
Future<Map<String, ProductSetMembers>> defaultProductSetLoader(
  String eventId,
  List<Map<String, String>> lines,
) async {
  final sent = lines.take(ProductSetRules.lookupLines).toList();
  final res = await scopedFunctions()
      .httpsCallable('resolveReceiptProductSets')
      .call<dynamic>({'eventId': eventId, 'lines': sent});
  final answer = res.data as Map;
  // TAG-315: the switch went off in between and the server cut the list. A
  // product it did not look up must not read as "not in the offer".
  if (sent.length > kSetLookupLines && answer['lines'] != sent.length) {
    ProductSetRules.lookupLines = null;
    throw const ProductSetUnavailableException();
  }
  return ProductSetRules.parse(answer['rules']);
}
