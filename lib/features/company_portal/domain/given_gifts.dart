import '../../admin/domain/event_model.dart';
import 'portal_branch_filter.dart';
import 'receipt_gift.dart';

/// What makes two gift entries the same for [GivenGifts]: everything but the
/// quantity.
typedef _GiftKey = ({String id, String name, bool isVoucher, double unitValue});

/// The gifts handed out in a list of receipts, read once and added up by
/// campaign and branch (TAG-262).
///
/// The gift stock screen asks for the count of every stock row (branch x gift).
/// It used to read every receipt again for each row, which froze the page for
/// seconds. The rules did not change: a receipt counts by [ReceiptGift.wasGiven],
/// belongs to a row by [PortalBranchIndex.isRowReceipt], and its gift matches a
/// row by the screen's own test, which is not a single key (id, or name, or
/// voucher value, or brand spelling), so one entry may count on several rows.
class GivenGifts {
  /// [branchOf] is null when [receipts] are already those of one picked branch,
  /// so every row takes them all.
  GivenGifts(
    Iterable<Map<String, dynamic>> receipts, {
    required PortalBranchOption? Function(Map<String, dynamic> receipt)? branchOf,
    required this.matches,
  }) : _anyBranch = branchOf == null {
    for (final data in receipts) {
      if (!ReceiptGift.wasGiven(data)) continue;
      final campaign = (data['campaignId'] ?? data['event_id'] ?? data['campaign_id'] ?? '').toString().trim();
      final gifts = _byCampaign
          .putIfAbsent(campaign, () => {})
          .putIfAbsent(branchOf?.call(data), () => {});
      for (final gift in _giftsOf(data)) {
        final key = (id: gift.id, name: gift.name, isVoucher: gift.isVoucher, unitValue: gift.unitValue);
        gifts[key] = (gifts[key] ?? 0) + gift.quantity;
      }
    }
  }

  /// True when [gift] is the gift of the stock row [prize].
  final bool Function(AllocatedPrize prize, ReceiptGift gift) matches;

  final bool _anyBranch;

  /// Campaign id -> branch (null = not certain) -> gift -> quantity. Receipts
  /// that name no campaign are under '' and count for every campaign.
  final Map<String, Map<PortalBranchOption?, Map<_GiftKey, int>>> _byCampaign = {};

  final Map<Object, int> _counts = {};
  final Map<Object, bool> _matches = {};

  static Iterable<ReceiptGift> _giftsOf(Map<String, dynamic> data) {
    final claimed = (data['claimed_gifts'] as List?) ?? const [];
    if (claimed.isNotEmpty) return claimed.whereType<Map>().map(ReceiptGift.fromMap);
    final won = (data['prizes_won'] as List?)?.map((p) => p.toString()) ?? [(data['prize_won'] ?? '').toString()];
    return won.where((name) => name.trim().isNotEmpty).map((name) => ReceiptGift(name: name));
  }

  /// How many of [row]'s gift were handed out in [event] in the row's branch.
  int countFor(EventModel event, AllocatedPrize row) {
    final gift = (row.giftId, row.name, row.unitValue, row.giftType);
    return _counts.putIfAbsent((event.id, row.branchId, row.branchName, gift), () {
      var count = 0;
      for (final campaign in _byCampaign.entries) {
        if (event.id.isNotEmpty && campaign.key.isNotEmpty && campaign.key != event.id) continue;
        for (final branch in campaign.value.entries) {
          if (!_anyBranch &&
              !PortalBranchIndex.isRowReceipt(
                branch.key,
                event,
                rowBranchId: row.branchId,
                rowBranchName: row.branchName,
              )) {
            continue;
          }
          for (final given in branch.value.entries) {
            final k = given.key;
            final same = _matches.putIfAbsent(
              (gift, k),
              () => matches(
                row,
                ReceiptGift(id: k.id, name: k.name, isVoucher: k.isVoucher, unitValue: k.unitValue),
              ),
            );
            if (same) count += given.value;
          }
        }
      }
      return count;
    });
  }
}
