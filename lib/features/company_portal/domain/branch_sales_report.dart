import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/services/daily_sales_aggregation_service.dart';
import '../../../core/utils/slug_utils.dart';
import '../../admin/domain/company_gift_model.dart';
import '../../admin/domain/event_model.dart';
import 'daily_branch_sales_model.dart';
import 'daily_summary.dart';
import 'portal_branch_filter.dart';

/// What the daily sales page shows.
typedef BranchSalesNumbers = ({
  List<EventModel> events,
  EventModel? currentEvent,
  List<CompanyGiftModel> masterGifts,
  List<DailyBranchSalesModel> records,
  int unknownBranch,
});

/// The numbers of the daily sales page: one record per branch and day, from
/// the receipts or from the ready totals (TAG-263). The web portal and the
/// product company's phone screens (TAG-326) both read them from here.
abstract final class BranchSalesReport {
  /// [fromSummary]: [receiptDocs] are the ready totals of one campaign, not
  /// receipts. [day] is `yyyy-MM-dd`, null for every day.
  static BranchSalesNumbers compute({
    required List<QueryDocumentSnapshot> eventDocs,
    required List<QueryDocumentSnapshot> giftDocs,
    required List<QueryDocumentSnapshot> receiptDocs,
    required bool fromSummary,
    required String slug,
    required String? eventId,
    required String? day,
    required PortalBranchFilter? portalBranch,
    required PortalBranchIndex? portalIndex,
    String? lockedEventId,
  }) {
    final isCampaignLocked = lockedEventId != null && lockedEventId.isNotEmpty;
    final rawCompanyEvents = eventDocs
        .map((d) {
          try {
            return EventModel.fromFirestore(d);
          } catch (_) {
            return null;
          }
        })
        .whereType<EventModel>()
        .toList();

    final companyEvents = isCampaignLocked
        ? rawCompanyEvents.where((e) => e.id == lockedEventId).toList()
        : rawCompanyEvents;
    // Selected Campaign Scoping
    final isAllCampaigns = !isCampaignLocked &&
        (eventId == null || eventId == 'all' || eventId == 'ALL');
    EventModel? currentEvent;
    if (!isAllCampaigns) {
      final targetId = isCampaignLocked ? lockedEventId : eventId;
      currentEvent = companyEvents.where((e) => e.id == targetId).firstOrNull;
    }
    final targetEventId = isAllCampaigns ? null : (currentEvent?.id ?? (isCampaignLocked ? lockedEventId : null));

    final masterGifts = [
      for (final d in giftDocs) CompanyGiftModel.fromFirestore(d),
    ];
    final unFilteredTransactions = [
      if (!fromSummary)
        for (final d in receiptDocs) d.data() as Map<String, dynamic>,
    ];
    final scopedTransactions = isCampaignLocked
        ? unFilteredTransactions.where((tx) => tx['campaignId']?.toString() == lockedEventId).toList()
        : unFilteredTransactions;
    // TAG-193: the receipts are read once; what is counted
    // from them depends on the branch and the branch list.
    final branch = portalBranch;
    final rawTransactions =
        branch == null ? scopedTransactions : scopedTransactions.where(branch.belongs).toList();

    final companyEventIds = companyEvents.map((d) => d.id).toSet();
    final companyEventNames = <String, String>{
      for (var d in companyEvents) d.id: d.eventName
    };
    final companyTargetNames = companyEvents
        .map((d) => d.targetCompany.trim())
        .where((t) => t.isNotEmpty)
        .toSet();
    final Set<String> companyBranches = {};
    if (currentEvent != null && currentEvent.branchNames.isNotEmpty) {
      companyBranches.addAll(currentEvent.branchNames);
    } else {
      for (final d in companyEvents) {
        companyBranches.addAll(d.branchNames);
      }
    }
    List<DailyBranchSalesModel> aggregate(List<Map<String, dynamic>> transactions) =>
        DailySalesAggregationService.aggregateTransactionsData(
            rawTransactions: transactions,
            companySlug: slug,
            campaignId: targetEventId,
            targetDateStr: day,
            companyBranches: companyBranches,
            companyEventIds: companyEventIds,
            companyEventNames: companyEventNames,
            companyTargetNames: companyTargetNames,
            resolveBranch: portalIndex == null
                ? null
                : (tx) {
                    final b = branch?.branch ?? portalIndex.companyBranchOf(tx);
                    return b == null ? null : (id: b.id, name: b.name);
                  },
          );
    final summary = fromSummary ? _summaryRecords(receiptDocs, day, currentEvent, portalBranch, portalIndex) : null;
    final displayRecords = summary?.records ?? aggregate(rawTransactions);
    // Same campaign, period and accepted-only rule as the numbers above.
    final unknownBranch = summary?.unknown ?? (branch == null
        ? 0
        : aggregate(scopedTransactions.where((tx) => branch.index.branchOf(tx) == null).toList())
            .fold<int>(0, (n, r) => n + r.invoicesCount));
    return (
      events: companyEvents,
      currentEvent: currentEvent,
      masterGifts: masterGifts,
      records: displayRecords,
      unknownBranch: unknownBranch,
    );
  }

  /// The ready totals as the table shows them, for the picked day and branch.
  static ({List<DailyBranchSalesModel> records, int unknown}) _summaryRecords(
    List<QueryDocumentSnapshot> docs,
    String? day,
    EventModel? event,
    PortalBranchFilter? portalBranch,
    PortalBranchIndex? portalIndex,
  ) {
    final rows = [
      for (final r in DailySummary.rows(docs))
        if (r.accepted > 0 && (day == null || r.day == day)) r,
    ];
    final split = portalBranch == null ? null : DailySummary.split(rows, portalBranch);
    String nameOf(PortalBranchOption? b) => b == null
        ? DailySalesAggregationService.normalizeBranchName('', const [])
        : portalBranch?.branch.name ?? portalIndex?.refresh(b).name ?? b.name;
    return (
      records: [
        for (final r in split?.mine ?? rows)
          r.toDailySales(campaignName: event?.eventName ?? '', branchName: nameOf(r.branch)),
      ],
      unknown: split?.unknownAccepted ?? 0,
    );
  }

  /// One record per branch out of every day of [records]. [byBranchId]: the id
  /// is the certain one (the brand portal), so two branches with one name stay
  /// two rows.
  static List<DailyBranchSalesModel> consolidate(
    List<DailyBranchSalesModel> records, {
    required bool isAr,
    required bool byBranchId,
  }) {
    final Map<String, _ConsolidatedBranchAccumulator> branchAccs = {};
    for (final r in records) {
      // In the brand portal the id is already the certain one, so two
      // branches with one name stay two rows.
      final bKey = byBranchId && r.branchId.isNotEmpty ? r.branchId : r.branchName;
      final acc = branchAccs.putIfAbsent(
        bKey,
        () => _ConsolidatedBranchAccumulator(
          id: 'consolidated_${SlugUtils.generateSlug(bKey)}',
          companySlug: r.companySlug,
          campaignId: 'all',
          campaignName: isAr ? 'إجمالي الحملات' : 'All Campaigns',
          dateStr: isAr ? 'إجمالي الفترة' : 'All Dates',
          date: DateTime.now(),
          branchName: r.branchName,
          branchId: r.branchId,
          retailChain: r.retailChain,
        ),
      );
      acc.invoicesCount += r.invoicesCount;
      acc.totalSalesAmount += r.totalSalesAmount;
      r.giftsDisbursed.forEach((k, g) {
        acc.addGiftDisbursal(
          giftKey: g.giftKey,
          giftName: g.giftName,
          quantity: g.quantity,
          isVoucher: g.isVoucher,
          unitValue: g.unitValue,
          totalValue: g.totalValue,
        );
      });
    }
    return branchAccs.values.map((a) => a.toModel()).toList();
  }

  static ({int invoices, double sales, int gifts, double vouchers}) totals(Iterable<DailyBranchSalesModel> records) {
    var invoices = 0, gifts = 0;
    var sales = 0.0, vouchers = 0.0;
    for (final r in records) {
      invoices += r.invoicesCount;
      sales += r.totalSalesAmount;
      gifts += r.totalGiftsCount;
      vouchers += r.totalVouchersValue;
    }
    return (invoices: invoices, sales: sales, gifts: gifts, vouchers: vouchers);
  }

  static String normalizeGift(String name) {
    if (name.isEmpty) return '';
    var s = name.trim().toLowerCase();
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
    s = s.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
    s = s.replaceAll('ة', 'ه');
    s = s.replaceAll('ى', 'ي');
    s = s.replaceAll('ـ', '');
    s = s.replaceAll(RegExp(r'[()\[\]{}،,.:\-_]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }
}

/// Helper accumulator for consolidating multiple date records by branch
class _ConsolidatedBranchAccumulator {
  final String id;
  final String companySlug;
  final String campaignId;
  final String campaignName;
  final String dateStr;
  final DateTime date;
  final String branchName;
  final String branchId;
  final String retailChain;

  int invoicesCount = 0;
  double totalSalesAmount = 0.0;
  int totalGiftsCount = 0;
  double totalVouchersValue = 0.0;
  final Map<String, DailyGiftDisbursalItem> giftsDisbursed = {};

  _ConsolidatedBranchAccumulator({
    required this.id,
    required this.companySlug,
    required this.campaignId,
    required this.campaignName,
    required this.dateStr,
    required this.date,
    required this.branchName,
    required this.branchId,
    required this.retailChain,
  });

  void addGiftDisbursal({
    required String giftKey,
    required String giftName,
    required int quantity,
    required bool isVoucher,
    required double unitValue,
    required double totalValue,
  }) {
    totalGiftsCount += quantity;
    if (isVoucher) {
      totalVouchersValue += totalValue;
    }

    final normNew = BranchSalesReport.normalizeGift(giftName);
    String targetKey = giftKey;
    DailyGiftDisbursalItem? existing = giftsDisbursed[giftKey];
    if (existing != null && existing.isVoucher != isVoucher) {
      giftKey = '$giftKey|${isVoucher ? 'voucher' : 'gift'}|$giftName';
      targetKey = giftKey;
      existing = giftsDisbursed[giftKey];
    }
    if (existing == null && normNew.isNotEmpty) {
      for (final e in giftsDisbursed.entries) {
        if (e.value.isVoucher != isVoucher) continue;
        if (BranchSalesReport.normalizeGift(e.value.giftName) == normNew ||
            BranchSalesReport.normalizeGift(e.key) == normNew) {
          existing = e.value;
          targetKey = e.key;
          break;
        }
      }
    }

    if (existing != null) {
      giftsDisbursed[targetKey] = existing.copyWith(
        quantity: existing.quantity + quantity,
        totalValue: existing.totalValue + totalValue,
      );
    } else {
      giftsDisbursed[giftKey] = DailyGiftDisbursalItem(
        giftKey: giftKey,
        giftName: giftName,
        quantity: quantity,
        isVoucher: isVoucher,
        unitValue: unitValue,
        totalValue: totalValue,
      );
    }
  }

  DailyBranchSalesModel toModel() {
    return DailyBranchSalesModel(
      id: id,
      companySlug: companySlug,
      campaignId: campaignId,
      campaignName: campaignName,
      dateStr: dateStr,
      date: date,
      branchName: branchName,
      branchId: branchId,
      retailChain: retailChain,
      invoicesCount: invoicesCount,
      totalSalesAmount: totalSalesAmount,
      totalGiftsCount: totalGiftsCount,
      totalVouchersValue: totalVouchersValue,
      giftsDisbursed: Map.from(giftsDisbursed),
      topProducts: const [],
      lastUpdatedAt: DateTime.now(),
    );
  }
}
