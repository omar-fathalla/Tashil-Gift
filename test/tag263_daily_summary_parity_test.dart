// TAG-263: the server's daily summary (functions/daily_summary.js) and the
// app's own count must agree on the same receipts:
// test/fixtures/daily_summary_cases.json, also read by
// functions/test/tag263_daily_summary.test.js.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/daily_sales_aggregation_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a price or quantity that is not a number counts as the server counts it', () {
    expect(
      DailySalesAggregationService.productOf({'name': ' صنف ', 'price': '30', 'quantity': '2'}),
      (name: 'صنف', price: 0.0, quantity: 1),
    );
    expect(
      DailySalesAggregationService.productOf({'item_name': 'صنف', 'unit_price': 30, 'quantity': 2}),
      (name: 'صنف', price: 30.0, quantity: 2),
    );
  });

  final fixture = jsonDecode(File('test/fixtures/daily_summary_cases.json').readAsStringSync()) as Map<String, dynamic>;
  final campaign = fixture['campaign'] as Map<String, dynamic>;
  final id = campaign['id'] as String;
  final prizes = [
    for (final p in campaign['allocatedPrizes'] as List) AllocatedPrize.fromMap(Map<String, dynamic>.from(p as Map)),
  ];
  final index = PortalBranchIndex.build([
    EventModel(
      id: id,
      eventName: campaign['eventName'] as String,
      targetCompany: 'co',
      companySlug: campaign['companySlug'] as String,
      minimumSpend: 350,
      startDate: DateTime(2026, 12),
      endDate: DateTime(2027, 2),
      isAllBranches: false,
      branchIds: List<String>.from(campaign['branchIds'] as List),
      branchNames: List<String>.from(campaign['branchNames'] as List),
      allocatedPrizes: prizes,
    ),
  ]);

  for (final c in (fixture['cases'] as List).cast<Map<String, dynamic>>()) {
    test(c['name'] as String, () {
      final e = c['expected'] as Map<String, dynamic>;
      final days = DailySalesAggregationService.aggregateTransactionsData(
        rawTransactions: [
          {...c['receipt'] as Map<String, dynamic>, 'campaignId': id, 'companySlug': campaign['companySlug']},
        ],
        companySlug: campaign['companySlug'] as String,
        resolveBranch: (data) {
          final b = index.branchOf(data);
          return b == null ? null : (id: b.id, name: b.name);
        },
      );
      if (e['accepted'] == false) {
        expect(days, isEmpty);
        return;
      }
      final day = days.single;
      expect(day.totalSalesAmount, e['sales']);
      expect(day.dateStr, e['day']);
      expect(day.branchId, e['branchId'] ?? '');
      expect(day.totalGiftsCount, e['gifts']);
      expect(day.totalVouchersValue, e['vouchers']);
      final products = {for (final p in e['products'] as List) p[0]: (p[1], (p[2] as num).toDouble())};
      expect({for (final p in day.topProducts) p.productName: (p.quantity, p.totalSales)}, products);
    });
  }
}
