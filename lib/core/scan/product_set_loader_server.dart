import 'product_set_membership.dart';

/// Outside the app nothing is loaded by itself: an unset loader must stop the
/// scan, never judge a receipt on empty lists.
Future<Map<String, ProductSetMembers>> defaultProductSetLoader(
  String eventId,
  List<Map<String, String>> lines,
) async =>
    throw const ProductSetUnavailableException();
