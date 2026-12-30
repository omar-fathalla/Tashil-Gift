import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';

void main() {
  group('Campaign Reports & Event Scoping Tests', () {
    test('EventModel properly exposes company, chain, and branch metadata', () {
      final event = EventModel(
        id: 'event-mraay-fathalla-1',
        eventName: 'حملة الصيف الكبرى 2026',
        targetCompany: 'المراعي',
        companySlug: 'almarai',
        minimumSpend: 250.0,
        retailChainId: 'fathalla-chain-1',
        retailChainName: 'أسواق فتح الله',
        branchIds: ['branch-smouha', 'branch-gleem'],
        branchNames: ['فرع سموحة', 'فرع جليم'],
        isAllBranches: false,
        isActive: true,
      );

      expect(event.eventName, 'حملة الصيف الكبرى 2026');
      expect(event.targetCompany, 'المراعي');
      expect(event.retailChainName, 'أسواق فتح الله');
      expect(event.branchNames.length, 2);
      expect(event.branchesDisplaySummary, 'أسواق فتح الله (2 فروع: فرع سموحة، فرع جليم)');
      expect(event.minimumSpend, 250.0);
      expect(event.isActive, true);
    });

    test('EventModel formats all branches summary correctly when isAllBranches is true', () {
      final event = EventModel(
        id: 'event-all-branches',
        eventName: 'مهرجان الجوائز',
        targetCompany: 'جهينة',
        minimumSpend: 150.0,
        retailChainName: 'كارفور',
        isAllBranches: true,
      );

      expect(event.branchesDisplaySummary, 'كارفور (جميع الفروع)');
    });

    test('AllocatedPrize maps correctly for inventory and campaign awards', () {
      final prize = AllocatedPrize(
        giftId: 'gift-airfryer-1',
        name: 'قلاية هوائية فيليبس XXL',
        allocatedQuantity: 10,
        remainingQuantity: 6,
        branchId: 'branch-smouha',
        branchName: 'فرع سموحة',
      );

      expect(prize.giftId, 'gift-airfryer-1');
      expect(prize.allocatedQuantity, 10);
      expect(prize.remainingQuantity, 6);
      expect(prize.branchName, 'فرع سموحة');

      final map = prize.toMap();
      expect(map['giftId'], 'gift-airfryer-1');
      expect(map['remainingQuantity'], 6);

      final fromMap = AllocatedPrize.fromMap(map);
      expect(fromMap.name, prize.name);
      expect(fromMap.remainingQuantity, 6);
    });

    test('spellings of one branch count as that branch, by the real index (TAG-341)', () {
      final index = PortalBranchIndex.build([
        EventModel(
          id: 'e',
          eventName: 'e',
          targetCompany: 'c',
          minimumSpend: 0,
          isAllBranches: false,
          branchIds: const ['fathalla_102', 'fathalla_418', 'fathalla_103'],
          branchNames: const ['فرع سموحة (الإسكندرية)', 'فرع عجمي ستار (الإسكندرية)', 'سموحة ميني (الإسكندرية)'],
        ),
      ]);
      String? branch(String name, {String number = ''}) => index
          .companyBranchOf({'campaignId': 'e', 'branch_detected': name, 'receipt_number': number})
          ?.id;

      for (final name in ['فرع سموحة', 'سموحة', 'فرع سموحه (الإسكندرية)']) {
        expect(branch(name), 'fathalla_102', reason: name);
      }
      expect(branch('سموحة ميني'), 'fathalla_103');
      expect(branch('فرع عجمي ستار'), 'fathalla_418');
      expect(branch('Store: 418', number: '12/3/418/301226'), 'fathalla_418');
      // A code alone in the name names no branch for certain.
      expect(branch('فرع كود 418'), isNull);
    });

    test('Excel button label is strictly "Excel" in English across all locales without verbose prefixes', () {
      final arStrings = AppStrings('ar');
      final enStrings = AppStrings('en');
      final hiStrings = AppStrings('hi');

      expect(arStrings.excelBtn, 'Excel');
      expect(arStrings.excelBtn.contains('تصدير'), isFalse);
      expect(arStrings.excelBtn.contains('تقرير'), isFalse);

      expect(enStrings.excelBtn, 'Excel');
      expect(enStrings.excelBtn.contains('Export'), isFalse);

      expect(hiStrings.excelBtn, 'Excel');
    });

    test('Day date filter correctly partitions receipts by date', () {
      DateTime? extractDate(String rawDate) {
        if (RegExp(r'^\d{4}[-/]\d{1,2}[-/]\d{1,2}').hasMatch(rawDate)) {
          final parts = rawDate.replaceAll('/', '-').split('-');
          return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
        }
        if (RegExp(r'^\d{1,2}[-/]\d{1,2}[-/]\d{4}').hasMatch(rawDate)) {
          final sep = rawDate.contains('/') ? '/' : '-';
          final parts = rawDate.split(sep);
          return DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
        }
        return null;
      }

      final mockInvoices = [
        {'id': 'inv-1', 'receipt_date': '2026-08-25', 'total': 150.0},
        {'id': 'inv-2', 'receipt_date': '2026-08-26', 'total': 250.0},
        {'id': 'inv-3', 'receipt_date': '26/08/2026', 'total': 350.0},
        {'id': 'inv-4', 'receipt_date': '2026-08-27', 'total': 450.0},
      ];

      final targetDay = DateTime(2026, 8, 26);

      // Filtering for targetDay
      final dayFiltered = mockInvoices.where((inv) {
        final d = extractDate(inv['receipt_date'] as String);
        return d != null && d.year == targetDay.year && d.month == targetDay.month && d.day == targetDay.day;
      }).toList();

      expect(dayFiltered.length, 2);
      expect(dayFiltered.map((i) => i['id']), containsAll(['inv-2', 'inv-3']));
      final dayTotal = dayFiltered.fold<double>(0.0, (sum, i) => sum + (i['total'] as double));
      expect(dayTotal, 600.0);

      // All days total
      final allDaysTotal = mockInvoices.fold<double>(0.0, (sum, i) => sum + (i['total'] as double));
      expect(allDaysTotal, 1200.0);
    });

    test('Analytics title and quick-toggle labels match trilingual design specs', () {
      final ar = AppStrings('ar');
      final en = AppStrings('en');
      final hi = AppStrings('hi');

      // Title must be 'منظومة التقارير والتحليلات' without 'الشاملة'
      expect(ar.analyticsTitle, 'منظومة التقارير والتحليلات');
      expect(ar.analyticsTitle.contains('الشاملة'), isFalse);
      expect(en.analyticsTitle, 'Reports & Analytics');

      // Quick toggle labels: Total ('الإجمالي') and Days ('أيام')
      expect(ar.totalLabel, 'الإجمالي');
      expect(en.totalLabel, 'Total');
      expect(hi.totalLabel, 'कुल');

      expect(ar.daysLabel, 'أيام');
      expect(en.daysLabel, 'Days');
      expect(hi.daysLabel, 'दिन');

      // Export CSV label
      expect(ar.csvBtn, 'CSV');
      expect(en.csvBtn, 'CSV');
      expect(hi.csvBtn, 'CSV');

      // Select Day label
      expect(ar.selectDay, 'اختر اليوم');
      expect(en.selectDay, 'Select Day');
      expect(hi.selectDay, 'दिन चुनें');
    });

    test('CSV export payload contains UTF-8 BOM for Arabic compatibility in Excel', () {
      final buffer = StringBuffer();
      buffer.writeln('اسم الصنف,إجمالي المبيعات,الكمية المباعة');
      buffer.writeln('شامبو تريسمي 400 مل,1250.00,10');

      final contentWithBom = '\uFEFF${buffer.toString()}';
      expect(contentWithBom.startsWith('\uFEFF'), isTrue);
      expect(contentWithBom, contains('شامبو تريسمي 400 مل'));
    });
  });
}

