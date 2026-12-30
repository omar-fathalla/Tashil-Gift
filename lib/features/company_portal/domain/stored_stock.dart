import '../../admin/domain/event_model.dart';

/// Stored remainingQuantity of the rows matching [giftId]/[giftName] in a
/// branch (the number claims are checked against). Null when no row exists.
int? storedStockLeft({
  required List<AllocatedPrize> prizes,
  required String giftId,
  required String giftName,
  required bool Function(AllocatedPrize p) branchMatches,
}) {
  final id = giftId.trim().toLowerCase();
  final name = giftName.trim().toLowerCase();
  int? sum;
  for (final p in prizes) {
    final pid = p.giftId.trim().toLowerCase();
    // Same gift test as the balances table (giftId or exact name).
    final isGift = (id.isNotEmpty && pid == id) || (name.isNotEmpty && p.name.trim().toLowerCase() == name);
    if (isGift && branchMatches(p)) sum = (sum ?? 0) + p.remainingQuantity;
  }
  return sum;
}
