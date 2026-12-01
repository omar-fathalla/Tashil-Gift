// TAG-91: the advertising agency (agency_ops) journey through /ops/<slug>.
//
// Seeds a company with agency and brand portal accounts, one active campaign
// with stock in two branches and one accepted receipt, then:
//   1. brand credentials are refused on the agency portal,
//   2. a wrong password is refused,
//   3. the agency signs in and sees the receipt in the invoices tab,
//   4. changes one branch balance and saves (updateBranchAllocations), and the
//      server copy of the campaign holds the new quantity,
//   5. opens the vouchers, daily sales and gift stock tabs,
//   6. signs out and is back on the login form.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import 'support/emulator.dart';
import 'support/flows.dart';
import 'support/portal.dart';

const agencyCo = PortalCompany(
  slug: 'fixture-agency',
  name: 'شركة اختبار الدعاية',
  agencyUser: 'ops_fixture_agency',
  agencyPass: 'fixture-ops-pass',
  brandUser: 'brand_fixture_agency',
  brandPass: 'fixture-brand-pass',
);

const agencyEventId = 'patrol-agency-campaign';
const agencyEventName = 'حملة اختبار شركة الدعاية';
const agencyGiftId = 'patrol-agency-gift-100';
const agencyGiftName = 'قسيمة شراء 100 جنيه';
const branchA = 'فرع المعادي';
const branchB = 'فرع الزمالك';
const agencyReceiptNo = '777/1/777/281126';
const agencyReceiptDoc = 'rcpt_${agencyEventId}_777_1_777_281126';

/// Quantities seeded per branch, and the new one the agency saves for branch A.
const seededQty = 6;
const savedQty = 9;

Future<void> seedAgencyJourney() async {
  await seedPortalCompany(agencyCo);
  final now = DateTime.now();
  await putDoc('company_gifts/$agencyGiftId', {
    'companySlug': agencyCo.slug,
    'companyName': agencyCo.name,
    'giftName': agencyGiftName,
    'totalQuantity': 100,
    'availableQuantity': 100 - 2 * seededQty,
    'allocatedInOtherCampaigns': 0,
    'giftType': 'voucher',
    'unitValue': 100.0,
    'orderIndex': 0,
    'batches': <Object?>[],
    'lowStockThreshold': 0,
    'createdAt': now,
  });
  Map<String, Object?> prize(String branch, String branchId) => {
    'giftId': agencyGiftId,
    'name': agencyGiftName,
    'giftType': 'voucher',
    'unitValue': 100.0,
    'allocatedQuantity': seededQty,
    'remainingQuantity': seededQty,
    'branchId': branchId,
    'branchName': branch,
  };
  await putDoc('events/$agencyEventId', {
    'eventName': agencyEventName,
    'targetCompany': agencyCo.name,
    'companySlug': agencyCo.slug,
    'minimumSpend': 100.0,
    'isActive': true,
    'isPromoterActive': true,
    'isAgencyActive': true,
    'isManagerActive': true,
    'startDate': now.subtract(const Duration(days: 2)),
    'endDate': now.add(const Duration(days: 30)),
    'gameType': 'directGift',
    'retailChainName': 'سلسلة الاختبار',
    'branchIds': ['agency-branch-a', 'agency-branch-b'],
    'branchNames': [branchA, branchB],
    'isAllBranches': false,
    'enableWhatsAppWinnerNotification': false,
    'allocatedPrizes': [prize(branchA, 'agency-branch-a'), prize(branchB, 'agency-branch-b')],
    'promotionalRules': <Object?>[],
  });
  await putDoc('receipts_transactions/$agencyReceiptDoc', {
    'receipt_number': agencyReceiptNo,
    'receipt_date': '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
    'status': 'accepted',
    'is_valid': true,
    'total_value': 640.0,
    'target_company_total': 520.0,
    'store_chain_detected': 'سلسلة الاختبار',
    'branch_name': branchA,
    'canonical_branch': branchA,
    'is_branch_matched': true,
    'customerName': 'عميل اختبار',
    'customerPhone': '01000000000',
    'campaignId': agencyEventId,
    'eventId': agencyEventId,
    'companySlug': agencyCo.slug,
    'targetCompany': agencyCo.name,
    'submittedByUid': 'patrol-promoter',
    'timestamp': now,
    'createdAt': now,
  });
}

/// allocatedQuantity of [branch] on the server copy of the campaign.
Future<int?> serverAllocated(String branch) async {
  final ev = await getDoc('events/$agencyEventId');
  final prizes = (ev?['allocatedPrizes'] as List?) ?? const [];
  for (final p in prizes) {
    final m = p as Map;
    if (m['branchName'] == branch && m['giftId'] == agencyGiftId) return (m['allocatedQuantity'] as num?)?.toInt();
  }
  return null;
}

/// The matrix cell of [branch] holds [seededQty] when the tab opens: find the
/// balance TextField whose text is [qty] (both branches start equal, so the
/// first one in reading order is taken and its branch is reported back).
Future<PatrolFinder> balanceCell(PatrolIntegrationTester $, String qty) async {
  final end = DateTime.now().add(const Duration(seconds: 30));
  while (DateTime.now().isBefore(end)) {
    final cells = $(TextField).which<TextField>((w) => w.controller?.text == qty);
    if (cells.exists) return cells.first;
    await $.pump(const Duration(milliseconds: 300));
  }
  throw StateError('No balance cell with $qty. On screen: ${screenTexts()}');
}

void main() {
  patrolTest('agency signs in, audits a receipt, edits a branch balance and signs out', ($) async {
    assertEmulatorBuild();
    await seedAgencyJourney();

    await openPortal($, '/ops/${agencyCo.slug}');
    expect($(agencyPortalTitle), findsWidgets);

    // 1. Brand credentials do not open the agency portal.
    await submitPortalLogin($, agencyCo.brandUser, agencyCo.brandPass);
    await waitOrDump($, $(RegExp('بيانات الدخول هذه خاصة بالبوابة التنفيذية')));

    // 2. A wrong password is refused.
    await submitPortalLogin($, agencyCo.agencyUser, 'wrong-password');
    await waitOrDump($, $(RegExp('غير صحيحة لبوابة العمليات')));

    // 3. The right agency account opens the portal on the invoices tab.
    await signInToPortal($, agencyCo.agencyUser, agencyCo.agencyPass, landmark: 'الأرصدة');
    expect($(portalSignInButton), findsNothing);
    // The seeded receipt is counted: 520 EGP of campaign products, accepted.
    await waitOrDump($, $(RegExp(r'^520(\.0)? ج\.م')), timeout: const Duration(seconds: 45));
    expect($('فاتورة مقبولة'), findsWidgets);

    // 4. Branch balances: change one cell and save through the server.
    await $('الأرصدة').first.tap();
    await waitOrDump($, $('حفظ وتثبيت كافة الأرصدة'));
    final cell = await balanceCell($, '$seededQty');
    // The matrix scrolls on both axes, so the cell can sit outside the
    // viewport where enterText cannot reach it. The screen saves what its
    // controllers hold, so set the controller when typing is not possible.
    await $.tester.ensureVisible(cell.finder);
    await $.pump(const Duration(milliseconds: 300));
    try {
      await cell.enterText('$savedQty', visibleTimeout: const Duration(seconds: 3));
    } on Object catch (_) {
      // Falls through to setting the controller below.
    }
    final ctrl = $.tester.widget<TextField>(cell.finder).controller!;
    if (ctrl.text != '$savedQty') ctrl.text = '$savedQty';
    await $.pump(const Duration(milliseconds: 500));
    await $('حفظ وتثبيت كافة الأرصدة').scrollTo().tap();
    // The server copy is the proof (the success snackbar lasts 3 s only).
    // Snackbar texts seen while waiting, for the failure message.
    final snacks = <String>{};
    int? a, b;
    final saveEnd = DateTime.now().add(const Duration(seconds: 45));
    while (DateTime.now().isBefore(saveEnd)) {
      await $.pump(const Duration(milliseconds: 500));
      for (final e in find.descendant(of: find.byType(SnackBar), matching: find.byType(Text)).evaluate()) {
        final t = (e.widget as Text).data;
        if (t != null && t.trim().isNotEmpty) snacks.add(t);
      }
      a = await serverAllocated(branchA);
      b = await serverAllocated(branchB);
      if (a == savedQty || b == savedQty) break;
    }
    expect({a, b}, {savedQty, seededQty},
        reason: 'one branch must hold $savedQty and the other $seededQty, got $branchA=$a $branchB=$b. '
            'Snackbars: $snacks. Cell text: ${ctrl.text}. On screen: ${screenTexts()}');

    // 5. The other agency tabs open.
    await $('Voucher').first.tap();
    await $.pump(const Duration(seconds: 2));
    await $('المبيعات').first.tap();
    await $.pump(const Duration(seconds: 2));
    await $('مخزون الهدايا').first.tap();
    await waitOrDump($, $(RegExp(agencyGiftName)));

    // 6. Sign out returns to the login form.
    await signOutOfPortal($);
    expect($(agencyPortalTitle), findsWidgets);
  });
}
