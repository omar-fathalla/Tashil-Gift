import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/services/chain_products_intelligence_service.dart';
import '../../../core/services/daily_sales_aggregation_service.dart';
import 'daily_summary.dart';
import 'portal_branch_filter.dart';

/// High-performance data structure for memoized report analytics
class CampaignReportNumbers {
  final int totalScans;
  final int acceptedInvoices;
  final int rejectedInvoices;
  final double totalSalesVolume;
  final int totalUnitsSold;
  final List<ReportProductStat> sortedProducts;
  final List<ReportBranchStat> sortedBranches;
  final List<ReportBranchStat> sortedChains;
  final String topProductName;

  const CampaignReportNumbers({
    required this.totalScans,
    required this.acceptedInvoices,
    required this.rejectedInvoices,
    required this.totalSalesVolume,
    required this.totalUnitsSold,
    required this.sortedProducts,
    required this.sortedBranches,
    required this.sortedChains,
    required this.topProductName,
  });
}

class ReportProductStat {
  final String name;
  int totalQty;
  double totalRevenue;
  final bool isTargetCompany;
  String barcode;

  ReportProductStat({
    required this.name,
    required this.totalQty,
    required this.totalRevenue,
    required this.isTargetCompany,
    this.barcode = '',
  });
}

class ReportBranchStat {
  final String branchName;
  int receiptCount = 0;
  double totalRevenue = 0.0;

  ReportBranchStat({required this.branchName});
}

/// The numbers of the campaign report, from the receipts or from the ready
/// totals (TAG-263). The web page and the product company's phone screens
/// (TAG-326) both read them from here.
abstract final class CampaignReport {
  static String branchLabel(PortalBranchOption? branch, PortalBranchIndex? index, {required bool isAr}) =>
      branch == null
          ? (isAr ? 'فرع غير محدد' : 'Unspecified Branch')
          : index?.refresh(branch).name ?? branch.name;

  /// The numbers of [rows], the server's ready totals (TAG-263).
  static CampaignReportNumbers fromSummary(
    List<DailySummaryRow> rows, {
    required PortalBranchFilter? portalBranch,
    required PortalBranchIndex? index,
    required bool isAr,
    required bool isHi,
    required bool companyOnly,
    required String productSortBy,
  }) {
    final products = <String, ReportProductStat>{};
    final branches = <String, ReportBranchStat>{};
    final chains = <String, ReportBranchStat>{};
    void add(Map<String, ReportBranchStat> to, String name, int receipts, double sales) {
      if (receipts == 0) return;
      to.putIfAbsent(name, () => ReportBranchStat(branchName: name))
        ..receiptCount += receipts
        ..totalRevenue += sales;
    }

    var scans = 0, accepted = 0, rejected = 0, units = 0;
    var sales = 0.0;
    for (final r in rows) {
      scans += r.receipts;
      accepted += r.accepted;
      rejected += r.rejected;
      sales += r.sales;
      final branch = portalBranch?.branch.name ?? branchLabel(r.branch, index, isAr: isAr);
      add(branches, branch, r.accepted, r.sales);
      var unnamed = r.accepted;
      var unnamedSales = r.sales;
      for (final c in r.chains) {
        add(chains, ChainProductsIntelligenceService.normalizeRetailChain(c.name), c.accepted, c.sales);
        unnamed -= c.accepted;
        unnamedSales -= c.sales;
      }
      add(chains, ChainProductsIntelligenceService.normalizeRetailChain(branch), unnamed, unnamedSales);
      for (final p in r.products) {
        if (companyOnly && !p.isTarget) continue;
        units += p.quantity;
        final stat = products.putIfAbsent(
          p.name,
          () => ReportProductStat(name: p.name, totalQty: 0, totalRevenue: 0, isTargetCompany: p.isTarget),
        );
        stat.totalQty += p.quantity;
        stat.totalRevenue += p.sales;
        if (stat.barcode.isEmpty) stat.barcode = p.barcode;
      }
    }
    return _sorted(
      totalScans: scans,
      acceptedInvoices: accepted,
      rejectedInvoices: rejected,
      totalSalesVolume: sales,
      totalUnitsSold: units,
      products: products,
      branches: branches,
      chains: chains,
      productSortBy: productSortBy,
      isAr: isAr,
      isHi: isHi,
    );
  }

  /// The receipts printed on [day] (`yyyy-MM-dd`), all of them without one.
  static List<QueryDocumentSnapshot> ofDay(List<QueryDocumentSnapshot> receipts, String? day) => day == null
      ? receipts
      : [
          for (final d in receipts)
            if (DailySalesAggregationService.dayOf(d.data() as Map<String, dynamic>) == day) d,
        ];

  /// A receipt's branch is the one the company portal counts it in (TAG-193,
  /// TAG-341): the saved id, the store code, then the full name; never part of
  /// a name. [inPortal] is false on the admin dashboard, where a receipt with
  /// no printed chain is read by its printed branch.
  static CampaignReportNumbers fromReceipts(
    List<QueryDocumentSnapshot> receipts, {
    required PortalBranchFilter? portalBranch,
    required PortalBranchIndex index,
    required bool isAr,
    required bool isHi,
    required bool companyOnly,
    required String productSortBy,
    bool inPortal = true,
  }) {
    int totalScans = receipts.length;
    int acceptedInvoices = 0;
    int rejectedInvoices = 0;
    double totalSalesVolume = 0.0;
    int totalUnitsSold = 0;
    final Map<String, ReportProductStat> productStatsMap = {};
    final Map<String, ReportBranchStat> branchStatsMap = {};
    final Map<String, ReportBranchStat> chainStatsMap = {};

    for (final doc in receipts) {
      final data = doc.data() as Map<String, dynamic>;
      final bool isValid = DailySalesAggregationService.isValidInvoice(data);

      if (isValid) {
        acceptedInvoices++;
        final spendVal = (data['target_company_total'] ?? data['total_value'] as num?)?.toDouble() ?? 0.0;
        totalSalesVolume += spendVal;

        final rawBranch = (data['branch_detected'] ?? data['branchName'] ?? data['store_chain_detected'] ?? '').toString().trim();
        final effectiveBranch = portalBranch?.branch.name ??
            branchLabel(index.companyBranchOf(data), index, isAr: isAr);
        if (!branchStatsMap.containsKey(effectiveBranch)) {
          branchStatsMap[effectiveBranch] = ReportBranchStat(branchName: effectiveBranch);
        }
        branchStatsMap[effectiveBranch]!.receiptCount++;
        branchStatsMap[effectiveBranch]!.totalRevenue += spendVal;

        // Smart Retail Chain Consolidation
        final printedChain = DailySalesAggregationService.chainOf(data);
        final rawStoreChain = printedChain.isEmpty && !inPortal ? rawBranch : printedChain;
        final canonicalChain = ChainProductsIntelligenceService.normalizeRetailChain(
          rawStoreChain.isNotEmpty ? rawStoreChain : (inPortal ? effectiveBranch : branchLabel(null, index, isAr: isAr)),
        );
        if (!chainStatsMap.containsKey(canonicalChain)) {
          chainStatsMap[canonicalChain] = ReportBranchStat(branchName: canonicalChain);
        }
        chainStatsMap[canonicalChain]!.receiptCount++;
        chainStatsMap[canonicalChain]!.totalRevenue += spendVal;

        // Product aggregation
        final rawProducts = data['extracted_products'];
        if (rawProducts is List) {
          for (final p in rawProducts) {
            if (p is Map) {
              final (:name, :price, quantity: qty) = DailySalesAggregationService.productOf(p);
              if (name.isEmpty) continue;

              final isTarget = p['isTargetCompany'] == true;
              final barcode = p['barcode']?.toString().trim() ?? '';

              // Strict company product filtering when scoped
              if (companyOnly && !isTarget) {
                continue;
              }

              totalUnitsSold += qty;

              if (!productStatsMap.containsKey(name)) {
                productStatsMap[name] = ReportProductStat(
                  name: name,
                  totalQty: 0,
                  totalRevenue: 0.0,
                  isTargetCompany: isTarget,
                  barcode: barcode,
                );
              }
              productStatsMap[name]!.totalQty += qty;
              productStatsMap[name]!.totalRevenue += (price * qty);
              if (barcode.isNotEmpty && productStatsMap[name]!.barcode.isEmpty) {
                productStatsMap[name]!.barcode = barcode;
              }
            }
          }
        }
      } else {
        rejectedInvoices++;
      }
    }

    return _sorted(
      totalScans: totalScans,
      acceptedInvoices: acceptedInvoices,
      rejectedInvoices: rejectedInvoices,
      totalSalesVolume: totalSalesVolume,
      totalUnitsSold: totalUnitsSold,
      products: productStatsMap,
      branches: branchStatsMap,
      chains: chainStatsMap,
      productSortBy: productSortBy,
      isAr: isAr,
      isHi: isHi,
    );
  }

  static CampaignReportNumbers _sorted({
    required int totalScans,
    required int acceptedInvoices,
    required int rejectedInvoices,
    required double totalSalesVolume,
    required int totalUnitsSold,
    required Map<String, ReportProductStat> products,
    required Map<String, ReportBranchStat> branches,
    required Map<String, ReportBranchStat> chains,
    required String productSortBy,
    required bool isAr,
    required bool isHi,
  }) {
    final sortedProducts = products.values.toList();
    if (productSortBy == 'QTY') {
      sortedProducts.sort((a, b) => b.totalQty.compareTo(a.totalQty));
    } else if (productSortBy == 'REVENUE') {
      sortedProducts.sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));
    } else {
      sortedProducts.sort((a, b) => a.name.compareTo(b.name));
    }
    return CampaignReportNumbers(
      totalScans: totalScans,
      acceptedInvoices: acceptedInvoices,
      rejectedInvoices: rejectedInvoices,
      totalSalesVolume: totalSalesVolume,
      totalUnitsSold: totalUnitsSold,
      sortedProducts: sortedProducts,
      sortedBranches: branches.values.toList()..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue)),
      sortedChains: chains.values.toList()..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue)),
      topProductName: sortedProducts.isNotEmpty
          ? sortedProducts.first.name
          : (isAr ? 'لا توجد منتجات مسجلة' : (isHi ? 'कोई उत्पाद नहीं' : 'No items recorded')),
    );
  }
}
