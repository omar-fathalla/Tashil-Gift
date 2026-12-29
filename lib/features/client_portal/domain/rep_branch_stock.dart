import '../../admin/domain/event_model.dart';
import '../../company_portal/domain/portal_branch_filter.dart';
import 'rep_branch_store.dart';

/// One gift of a branch: what is left of it, out of [total].
class RepStockGift {
  const RepStockGift({
    required this.name,
    required this.isVoucher,
    required this.left,
    required this.total,
  });

  final String name;
  final bool isVoucher;
  final int left;
  final int total;
}

/// The campaigns the rep page shows now, and whether the server has confirmed
/// their numbers. The balance page takes them from here: no read of its own.
typedef RepStockNow = ({List<EventModel> events, bool confirmed});

/// TAG-278: what one branch has in one campaign. For display only; the
/// receipt's own branch decides what is given.
class RepBranchStock {
  const RepBranchStock({required this.gifts, required this.shared});

  final List<RepStockGift> gifts;

  /// The campaign has one stock for all its branches.
  final bool shared;

  int get left => gifts.fold(0, (sum, g) => sum + g.left);

  /// The stock rows [branch] takes from: its own, or the shared ones.
  static List<AllocatedPrize> rowsOf(EventModel event, PortalBranchOption branch) {
    if (!event.strictBranchStock) return event.allocatedPrizes;
    final key = repBranchKey(event, branch);
    return event.rowsByBranch(event.allocatedPrizes, [key])[key] ?? const [];
  }

  /// Null when the campaign keeps no stock numbers.
  static RepBranchStock? of(EventModel event, PortalBranchOption branch) {
    if (event.allocatedPrizes.isEmpty) return null;
    final shared = !event.strictBranchStock;
    final rows = rowsOf(event, branch);
    final gifts = <String, RepStockGift>{};
    for (final p in rows) {
      final name = p.name.trim();
      final id = '${p.giftId.trim().isEmpty ? name : p.giftId.trim()}|${p.giftType}|${p.unitValue}';
      final before = gifts[id];
      gifts[id] = RepStockGift(
        name: before?.name ?? name,
        isVoucher: p.giftType == 'voucher',
        left: (before?.left ?? 0) + (p.remainingQuantity > 0 ? p.remainingQuantity : 0),
        total: (before?.total ?? 0) + p.allocatedQuantity,
      );
    }
    return RepBranchStock(gifts: gifts.values.toList(), shared: shared);
  }
}
