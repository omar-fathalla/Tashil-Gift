import '../../../core/services/company_gifts_service.dart';
import '../../admin/domain/event_model.dart';
import 'receipt_gift.dart';

/// The campaigns without the rows of removed branches that have nothing to
/// show (TAG-210): no stock in any row, and no gift given in [receipts]. A
/// removed branch that gave gifts, or still holds stock, keeps its rows, and
/// so does one named in [keepNames]. For display only; nothing is written.
List<EventModel> withoutEmptyRemovedBranches(
  List<EventModel> events,
  Iterable<Map<String, dynamic>> receipts, {
  Set<String> keepNames = const {},
}) {
  final out = <EventModel>[];
  List<Map<String, dynamic>>? given;
  for (final event in events) {
    final removed = [
      for (final p in event.allocatedPrizes)
        if (event.isRemovedBranchRow(p)) p,
    ];
    if (removed.isEmpty) {
      out.add(event);
      continue;
    }
    final gave = given ??= [
      for (final r in receipts)
        if (ReceiptGift.wasGiven(r) || ((r['claimed_gifts'] as List?)?.isNotEmpty ?? false)) r,
    ];
    final verdicts = <String, bool>{};
    bool isEmptyBranch(AllocatedPrize row) => verdicts.putIfAbsent('${row.branchId}\u0001${row.branchName}', () {
          if (keepNames.contains(row.branchName.trim())) return false;
          final holdsStock = removed.any((p) =>
              (p.allocatedQuantity != 0 || p.remainingQuantity != 0) &&
              CompanyGiftsService.isSameBranch(
                rowBranchId: p.branchId,
                rowBranchName: p.branchName,
                branchId: row.branchId,
                branchName: row.branchName,
              ));
          return !holdsStock && !gave.any((r) => _isReceiptOf(r, event, row));
        });
    final hidden = Set<AllocatedPrize>.identity()..addAll(removed.where(isEmptyBranch));
    out.add(hidden.isEmpty
        ? event
        : event.copyWith(allocatedPrizes: [
            for (final p in event.allocatedPrizes)
              if (!hidden.contains(p)) p,
          ]));
  }
  return out;
}

/// Either the id or the name is enough here: a doubt keeps the branch visible.
bool _isReceiptOf(Map<String, dynamic> receipt, EventModel event, AllocatedPrize row) {
  String first(List<String> keys) => keys
      .map((k) => (receipt[k] ?? '').toString().trim())
      .firstWhere((v) => v.isNotEmpty, orElse: () => '');

  final campaign = first(const ['campaignId', 'campaign_id', 'event_id', 'eventId']);
  if (campaign.isNotEmpty && campaign != event.id) return false;
  final id = first(const ['branch_id', 'branchId']);
  if (id.isNotEmpty && id.toLowerCase() == row.branchId.trim().toLowerCase()) return true;
  final name = first(const ['canonical_branch', 'branch_detected', 'branch_name', 'branchName', 'branch']);
  return [id, name].any((n) => n.isNotEmpty && CompanyGiftsService.matchesBranchName(row.branchName, n));
}
