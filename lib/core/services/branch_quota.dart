import '../../features/admin/domain/company_gift_model.dart';
import '../../features/admin/domain/event_model.dart';
import '../utils/branch_names.dart';

/// The quota of one gift in one branch of a campaign, and a change of it as
/// `updateBranchAllocations` takes it (TAG-216). The web balances page and the
/// agency's phone screens (TAG-327) build it here, with no other import, so
/// the phone does not pull in the service that gives gifts.
abstract final class BranchQuota {
  /// The balances screen's one line for a campaign without branches: its cells
  /// are the campaign's shared stock, not a branch.
  static const Set<String> sharedStockBranchNames = {'كافة الفروع / عام', 'All Branches'};

  static String giftKey(CompanyGiftModel gift) => gift.id.isNotEmpty ? gift.id : gift.giftName;

  /// The stored row, or null when the branch never had this gift.
  static AllocatedPrize? rowOf(
    Iterable<AllocatedPrize> rows,
    CompanyGiftModel gift, {
    required String branchName,
    required String branchId,
    bool isShared = false,
  }) =>
      rows.where((p) {
        final sameGift = p.name.trim().toLowerCase() == gift.giftName.trim().toLowerCase() ||
            (gift.id.isNotEmpty && p.giftId.trim().toLowerCase() == gift.id.trim().toLowerCase());
        if (!sameGift) return false;
        if (p.isGeneral) return isShared;
        return BranchNames.isSameBranch(
          rowBranchId: p.branchId,
          rowBranchName: p.branchName,
          branchId: branchId,
          branchName: branchName,
        );
      }).firstOrNull;

  /// One changed cell: [from] is what the person saw, and the server refuses
  /// the save when it is something else by then.
  static Map<String, dynamic> edit(
    AllocatedPrize? row,
    CompanyGiftModel gift, {
    required String branchName,
    required String branchId,
    bool isShared = false,
    required int from,
    required int to,
  }) {
    String own(String? stored, String other) => stored == null || stored.isEmpty ? other : stored;
    return {
      'giftId': own(row?.giftId, giftKey(gift)),
      'name': own(row?.name, gift.giftName),
      'branchId': own(row?.branchId, branchId),
      'branchName': own(row?.branchName, isShared ? '' : branchName),
      'giftType': row?.giftType ?? gift.giftType,
      'unitValue': row?.unitValue ?? gift.unitValue,
      'from': from,
      'to': to,
    };
  }
}
