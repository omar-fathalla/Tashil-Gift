import 'dart:math' as math;

import '../../../core/services/daily_sales_aggregation_service.dart';
import 'daily_branch_sales_model.dart';
import 'daily_summary.dart';
import 'voucher_text.dart';

/// One campaign on one day, for the comparison page (TAG-377): the same numbers
/// from the receipts as from the server's ready totals.
class CampaignDay {
  CampaignDay(this.campaignId, this.day);

  final String campaignId;

  /// `YYYY-MM-DD`, or [DailySalesAggregationService.noDay].
  final String day;

  int invoices = 0;
  double sales = 0;
  int units = 0;
  int prizes = 0;
  double prizesValue = 0;

  /// Phones from the receipts, codes from the totals: compare them only inside
  /// one campaign, which always comes from one of the two.
  final Set<String> shoppers = {};

  /// Null for a receipt with no date at all.
  late final DateTime? date = DateTime.tryParse(day);

  void _addGift(DailyGiftDisbursalItem g) {
    prizes += g.quantity;
    // «شنطة 5 قطع» is a gift with a number in its name, not one worth 5 pounds.
    if (g.isVoucher || g.unitValue != VoucherText.valueIn(g.giftName)) prizesValue += g.totalValue;
  }

  /// [campaignOf] gives the campaign of a receipt, or null for one of no campaign here.
  static List<CampaignDay> fromReceipts(
    Iterable<Map<String, dynamic>> receipts,
    String? Function(Map<String, dynamic> receipt) campaignOf,
  ) {
    final days = <(String, String), CampaignDay>{};
    for (final r in receipts) {
      if (!DailySalesAggregationService.isValidInvoice(r)) continue;
      final id = campaignOf(r);
      if (id == null) continue;
      final d = _at(days, id, DailySalesAggregationService.dayOf(r));
      d.invoices++;
      d.sales += DailySalesAggregationService.extractSalesAmount(r);
      for (final p in (r['extracted_products'] as List?) ?? const []) {
        if (p is Map) d.units += DailySalesAggregationService.productOf(p).quantity;
      }
      DailySalesAggregationService.giftsOf(r).forEach(d._addGift);
      final phone = (r['customerPhone'] ?? r['customer_phone'] ?? r['userPhone'] ?? r['phoneNumber'] ?? r['phone_number'] ??
              // TAG-366: what is left once the customer's data was removed.
              r['customer_code'] ?? '')
          .toString()
          .trim();
      if (phone.isNotEmpty && phone != 'null') d.shoppers.add(phone);
    }
    return days.values.toList();
  }

  /// [rows] are the totals of [campaignId] by printed day, and [shoppers] its customers.
  static List<CampaignDay> fromSummary(
    String campaignId,
    Iterable<DailySummaryRow> rows,
    Iterable<DailySummaryRow> shoppers,
  ) {
    final days = <(String, String), CampaignDay>{};
    for (final r in rows) {
      if (r.accepted == 0) continue;
      final d = _at(days, campaignId, r.day);
      d.invoices += r.accepted;
      d.sales += r.sales;
      d.units += r.units;
      r.gifts.forEach(d._addGift);
    }
    for (final r in shoppers) {
      // Only next to its totals: the two arrive one after the other.
      days[(campaignId, r.day)]?.shoppers.addAll(r.shoppers);
    }
    return days.values.toList();
  }

  static CampaignDay _at(Map<(String, String), CampaignDay> days, String id, String day) =>
      days.putIfAbsent((id, day), () => CampaignDay(id, day));
}

/// The sum of some days of one campaign.
class CampaignTotals {
  factory CampaignTotals.of(Iterable<CampaignDay> days) {
    var invoices = 0, units = 0, prizes = 0, dated = 0;
    var sales = 0.0, prizesValue = 0.0;
    final shoppers = <String>{};
    for (final d in days) {
      invoices += d.invoices;
      sales += d.sales;
      units += d.units;
      prizes += d.prizes;
      prizesValue += d.prizesValue;
      shoppers.addAll(d.shoppers);
      if (d.date != null) dated++;
    }
    return CampaignTotals._(
      invoices: invoices,
      sales: sales,
      units: units,
      prizes: prizes,
      prizesValue: prizesValue,
      // Receipts with no phone at all: an estimate, as the page always showed.
      shoppers: shoppers.isNotEmpty || invoices == 0
          ? shoppers.length
          : (invoices * 0.85).round().clamp(1, invoices),
      activeDays: math.max(dated, 1),
    );
  }

  const CampaignTotals._({
    required this.invoices,
    required this.sales,
    required this.units,
    required this.prizes,
    required this.prizesValue,
    required this.shoppers,
    required this.activeDays,
  });

  final int invoices;
  final double sales;
  final int units;
  final int prizes;
  final double prizesValue;
  final int shoppers;
  final int activeDays;
}
