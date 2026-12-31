import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/bidi.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/daily_sales_aggregation_service.dart';
import '../../../admin/domain/event_model.dart';
import '../../../client_portal/presentation/widgets/rep_message.dart';
import '../../domain/branch_sales_report.dart';
import '../../domain/branch_stock_report.dart';
import '../../domain/company_phone_data.dart';
import '../../domain/portal_branch_filter.dart';
import 'phone_parts.dart';

/// The pages that are numbers of one campaign, or of each one.
enum PhonePage {
  indicators(CampaignNeed.totals, hasDay: true),
  receipts(CampaignNeed.uploads, hasDay: true),
  sales(CampaignNeed.totals, hasDay: true),
  balances(CampaignNeed.balances),
  vouchers(CampaignNeed.totals),
  stock(CampaignNeed.totals);

  const PhonePage(this.need, {this.hasDay = false});

  final CampaignNeed need;

  /// The page can show one day.
  final bool hasDay;
}

/// The name of a page that opens from the menu.
String phoneExtraName(AppStrings strings, PhonePage page) =>
    page == PhonePage.vouchers ? strings.phoneVouchers : strings.phoneStock;

/// What is picked above the numbers.
typedef PhoneFilters = ({PortalBranchOption? branch, DateTime? day});

String? phoneDayKey(DateTime? day) => day == null ? null : DateFormat('yyyy-MM-dd', 'en').format(day);

/// The numbers of one campaign on [page]: the same list for every campaign, so
/// that a company's campaigns can be added up.
List<PhoneFigure> phoneFigures(
  PhonePage page,
  CompanyPhoneData data,
  EventModel event,
  PhoneFilters filters,
  PhoneText text,
) {
  final s = text.strings;
  final day = phoneDayKey(filters.day);
  final branch = filters.branch;
  PhoneFigure count(String label, num value) => (label: label, value: value, money: false);
  PhoneFigure money(String label, num value) => (label: label, value: value, money: true);
  switch (page) {
    case PhonePage.indicators:
      final report = data.report(event, branch: branch, day: day, isAr: s.isAr);
      final given = BranchSalesReport.totals(data.sales(event, branch: branch, day: day).records);
      return [
        count(s.phoneAccepted, report.acceptedInvoices),
        count(s.phoneGiven, given.gifts),
        money(s.phoneSales, report.totalSalesVolume),
        count(s.phoneUnits, report.totalUnitsSold),
      ];
    case PhonePage.receipts:
      final sent = data.uploads(event, branch: branch, day: filters.day);
      return [count(s.phoneAccepted, sent.accepted), money(s.phoneSales, sent.sales)];
    case PhonePage.sales:
      final t = BranchSalesReport.totals(data.sales(event, branch: branch, day: day).records);
      return [
        money(s.phoneSales, t.sales),
        count(s.phoneAccepted, t.invoices),
        count(s.phoneGiven, t.gifts),
        money(s.phoneVoucherValue, t.vouchers),
      ];
    case PhonePage.balances:
      final t = _cellTotals(data.balances(event, branch: branch, isAr: s.isAr).cells);
      return [
        count(s.phoneQuota, t.allocated),
        count(s.phoneGivenOut, t.given),
        count(s.phoneLeft, t.left),
      ];
    case PhonePage.vouchers:
      final m = data.vouchers(event, branch: branch, isAr: s.isAr).metrics;
      return [
        count(s.phoneQuota, m.totalUnitsAllocated),
        count(s.phoneGivenOut, m.totalUnitsClaimed),
        count(s.phoneLeft, m.totalUnitsRemaining),
        money(s.phoneGivenValue, m.totalClaimedEgp),
      ];
    case PhonePage.stock:
      var allocated = 0, given = 0, left = 0;
      for (final g in data.stock(event, branch: branch, isAr: s.isAr).gifts) {
        allocated += g.totalAllocated;
        given += g.totalClaimed;
        left += g.totalRemaining;
      }
      return [
        count(s.phoneQuota, allocated),
        count(s.phoneGivenOut, given),
        count(s.phoneLeft, left),
      ];
  }
}

({int allocated, int given, int left}) _cellTotals(Iterable<StockCell> cells) {
  var allocated = 0, given = 0, left = 0;
  for (final c in cells) {
    allocated += c.allocated;
    given += c.claimed;
    left += (c.allocated - c.claimed).clamp(0, c.allocated);
  }
  return (allocated: allocated, given: given, left: left);
}

/// The lists under the figures of one campaign.
List<Widget> phoneDetails(
  PhonePage page,
  CompanyPhoneData data,
  EventModel event,
  PhoneFilters filters,
  PhoneText text,
) =>
    switch (page) {
      PhonePage.indicators => _indicators(data, event, filters, text),
      PhonePage.receipts => const [],
      PhonePage.sales => _sales(data, event, filters, text),
      PhonePage.balances => _balances(data, event, filters, text),
      PhonePage.vouchers => _vouchers(data, event, filters, text),
      PhonePage.stock => _stock(data, event, filters, text),
    };

const _top = 5;

List<Widget> _indicators(CompanyPhoneData data, EventModel event, PhoneFilters filters, PhoneText text) {
  final s = text.strings;
  final day = phoneDayKey(filters.day);
  final report = data.report(event, branch: filters.branch, day: day, isAr: s.isAr);
  final byDay = <String, int>{};
  for (final r in data.sales(event, branch: filters.branch, day: day).records) {
    if (r.dateStr != DailySalesAggregationService.noDay) {
      byDay[r.dateStr] = (byDay[r.dateStr] ?? 0) + r.invoicesCount;
    }
  }
  return [
    if (day == null && byDay.isNotEmpty)
      PhoneSection(title: s.phoneFiveDays, children: [PhoneDaysChart(byDay: byDay, language: s.languageCode)]),
    if (report.sortedProducts.isNotEmpty)
      PhoneSection(
        title: s.phoneTopProducts,
        children: [
          for (final p in report.sortedProducts.take(_top))
            PhoneRow(name: p.name, value: phoneNumber(p.totalQty), under: text.money(p.totalRevenue)),
        ],
      ),
    if (filters.branch == null && report.sortedBranches.isNotEmpty)
      PhoneSection(
        title: s.phoneTopBranches,
        children: [
          for (final b in report.sortedBranches.take(_top))
            PhoneRow(name: b.branchName, value: phoneNumber(b.receiptCount), under: text.money(b.totalRevenue)),
        ],
      ),
  ];
}

List<Widget> _sales(CompanyPhoneData data, EventModel event, PhoneFilters filters, PhoneText text) {
  final s = text.strings;
  final branches = BranchSalesReport.consolidate(
    data.sales(event, branch: filters.branch, day: phoneDayKey(filters.day)).records,
    isAr: s.isAr,
  );
  if (branches.isEmpty) return [_empty(s.phoneNothing)];
  return [
    PhoneSection(
      title: s.phoneByBranch,
      children: [
        for (final b in branches)
          PhoneRow(
            name: b.branchName,
            value: text.money(b.totalSalesAmount),
            under: s.phoneReceiptsAndGifts(phoneNumber(b.invoicesCount), phoneNumber(b.totalGiftsCount)),
          ),
      ],
    ),
  ];
}

List<Widget> _balances(CompanyPhoneData data, EventModel event, PhoneFilters filters, PhoneText text) {
  final s = text.strings;
  final stock = data.balances(event, branch: filters.branch, isAr: s.isAr);
  final names = {
    for (final g in stock.effectiveGifts) g.id.isNotEmpty ? g.id : g.giftName: g.giftName,
  };
  final byBranch = <String, List<StockCell>>{};
  for (final c in stock.cells) {
    if (c.allocated > 0 || c.claimed > 0) (byBranch[c.branchName] ??= []).add(c);
  }
  return [
    if (stock.sharedStock) _empty(s.portalBranchSharedStock),
    if (byBranch.isEmpty) _empty(s.phoneNothing),
    for (final MapEntry(key: branch, value: cells) in byBranch.entries)
      Card.filled(
        key: ValueKey('phone_branch_$branch'),
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsetsDirectional.only(top: TashilSpacing.sm),
        child: Builder(
          builder: (context) {
            final t = _cellTotals(cells);
            return ExpansionTile(
              // Without its own, it keeps its state in the page's place.
              key: PageStorageKey('phone_open_$branch'),
              shape: const Border(),
              initiallyExpanded: byBranch.length == 1,
              title: Text(branch),
              subtitle: Text(s.phoneLeftOf(phoneNumber(t.left), phoneNumber(t.allocated))),
              childrenPadding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
              children: [
                for (final c in cells)
                  _stockRow(
                    s.phoneGivenOf,
                    name: names[c.giftKey] ?? c.giftKey,
                    allocated: c.allocated,
                    given: c.claimed,
                    left: (c.allocated - c.claimed).clamp(0, c.allocated),
                  ),
              ],
            );
          },
        ),
      ),
  ];
}

List<Widget> _vouchers(CompanyPhoneData data, EventModel event, PhoneFilters filters, PhoneText text) {
  final s = text.strings;
  final numbers = data.vouchers(event, branch: filters.branch, isAr: s.isAr);
  final m = numbers.metrics;
  final values = [
    for (final d in m.denominations)
      if (d.allocatedCount > 0 || d.claimedCount > 0) d,
  ];
  final branches = [
    for (final b in m.branchTotalVoucherUnits.keys)
      if ((m.branchTotalVoucherUnits[b] ?? 0) > 0 || (m.branchClaimedVoucherUnits[b] ?? 0) > 0) b,
  ];
  return [
    if (numbers.sharedStock) _empty(s.portalBranchSharedStock),
    if (values.isEmpty) _empty(s.phoneNothing),
    if (values.isNotEmpty)
      PhoneSection(
        title: s.phoneByValue,
        children: [
          for (final d in values)
            _stockRow(
              s.phoneGivenOf,
              name: text.money(d.denomination),
              allocated: d.allocatedCount,
              given: d.claimedCount,
              left: d.remainingCount,
            ),
        ],
      ),
    if (filters.branch == null && branches.isNotEmpty)
      PhoneSection(
        title: s.phoneByBranch,
        children: [
          for (final b in branches)
            _stockRow(
              s.phoneGivenOf,
              name: b,
              allocated: m.branchTotalVoucherUnits[b] ?? 0,
              given: m.branchClaimedVoucherUnits[b] ?? 0,
              left: m.branchRemainingVoucherUnits[b] ?? 0,
            ),
        ],
      ),
  ];
}

List<Widget> _stock(CompanyPhoneData data, EventModel event, PhoneFilters filters, PhoneText text) {
  final s = text.strings;
  final numbers = data.stock(event, branch: filters.branch, isAr: s.isAr);
  final gifts = [
    for (final g in numbers.gifts)
      if (g.totalAllocated > 0 || g.totalClaimed > 0) g,
  ];
  return [
    if (numbers.sharedStock) _empty(s.portalBranchSharedStock),
    if (gifts.isEmpty) _empty(s.phoneNothing),
    if (gifts.isNotEmpty)
      PhoneSection(
        title: s.phoneByGift,
        children: [
          for (final g in gifts)
            _stockRow(
              s.phoneGivenOf,
              name: g.giftName,
              allocated: g.totalAllocated,
              given: g.totalClaimed,
              left: g.totalRemaining,
            ),
        ],
      ),
  ];
}

Widget _empty(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: TashilSpacing.lg),
      child: RepMessage(text, isError: false),
    );

/// The left number, what was given of the quota, and a bar of the left.
Widget _stockRow(
  String Function(String given, String allocated) givenOf, {
  required String name,
  required int allocated,
  required int given,
  required int left,
}) =>
    PhoneRow(
      name: name,
      value: phoneNumber(left),
      under: givenOf(phoneNumber(given), phoneNumber(allocated)),
      share: allocated == 0 ? 0 : left / allocated,
    );

/// The accepted receipts of the five days that end with the last one that has
/// receipts.
class PhoneDaysChart extends StatelessWidget {
  const PhoneDaysChart({super.key, required this.byDay, required this.language});

  /// By `yyyy-MM-dd`.
  final Map<String, int> byDay;
  final String language;

  static List<(DateTime, int)> lastFive(Map<String, int> byDay) {
    final days = [for (final d in byDay.keys) ?DateTime.tryParse(d)]..sort();
    if (days.isEmpty) return const [];
    final last = days.last;
    return [
      for (var i = 4; i >= 0; i--)
        if (DateTime(last.year, last.month, last.day - i) case final d) (d, byDay[phoneDayKey(d)] ?? 0),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = lastFive(byDay);
    final most = days.fold(0, (m, d) => d.$2 > m ? d.$2 : m);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: TashilSpacing.sm,
      children: [
        for (final (day, count) in days)
          Expanded(
            child: MergeSemantics(
              child: Column(
                spacing: TashilSpacing.xs,
                children: [
                  FittedBox(child: Text(phoneNumber(count), style: theme.textTheme.labelLarge)),
                  Container(
                    height: most == 0 ? 0 : TashilSizes.keypadKey * 1.5 * count / most,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(TashilRadius.small),
                    ),
                  ),
                  FittedBox(
                    child: Text(
                      DateFormat.E(language).format(day),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  FittedBox(
                    child: Text(
                      Bidi.ltr('${day.day}/${day.month}'),
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
