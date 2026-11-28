// TAG-91: the advertising agency (agency_ops) journey through /ops/<slug>.
//
// Seeds a company with agency and brand portal accounts, one active campaign
// with stock in two branches and one accepted receipt, then:
//   1. brand credentials are refused on the agency portal,
//   2. a wrong password is refused,
//   3. the agency signs in and sees the receipt in the invoices tab,
//   4. tries to set the branch with a handed-out gift below what was handed
//      out: refused, and the server copy is unchanged,
//   5. changes the other branch balance and saves (updateBranchAllocations),
//      and the server copy of the campaign holds the new quantity,
//   6. opens the vouchers, daily sales and gift stock tabs,
//   7. signs out, is back on the login form, and nothing is left that a
//      reload would restore (no stored portal session, no partner identity).
import 'package:al_mraay/core/services/firebase_scope.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

/// Seeded balances. Branch A has handed out one gift (the accepted receipt),
/// so it cannot go below 1. Different numbers tell the two cells apart.
const qtyA = 6;
const handedOutA = 1;
const qtyB = 4;

/// The new balance the agency saves for branch B.
const savedQtyB = 9;

Future<void> seedAgencyJourney() async {
  await seedPortalCompany(agencyCo);
  final now = DateTime.now();
  await putDoc('company_gifts/$agencyGiftId', {
    'companySlug': agencyCo.slug,
    'companyName': agencyCo.name,
    'giftName': agencyGiftName,
    'totalQuantity': 100,
    'availableQuantity': 100 - qtyA - qtyB,
    'allocatedInOtherCampaigns': 0,
    'giftType': 'voucher',
    'unitValue': 100.0,
    'orderIndex': 0,
    'batches': <Object?>[],
    'lowStockThreshold': 0,
    'createdAt': now,
  });
  Map<String, Object?> prize(String branch, String branchId, int qty, int handed) => {
    'giftId': agencyGiftId,
    'name': agencyGiftName,
    'giftType': 'voucher',
    'unitValue': 100.0,
    'allocatedQuantity': qty,
    'remainingQuantity': qty - handed,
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
    'allocatedPrizes': [prize(branchA, 'agency-branch-a', qtyA, handedOutA), prize(branchB, 'agency-branch-b', qtyB, 0)],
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
    'claimed_gifts': [
      {'giftId': agencyGiftId, 'giftName': agencyGiftName, 'quantity': handedOutA},
    ],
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

/// The balance cell that shows [qty] when the tab opens. The finder follows
/// the cell's controller, so it still finds the cell after its text changes.
Future<PatrolFinder> balanceCell(PatrolIntegrationTester $, int qty) async {
  final end = DateTime.now().add(const Duration(seconds: 30));
  while (DateTime.now().isBefore(end)) {
    final cells = $(TextField).which<TextField>((w) => w.controller?.text == '$qty');
    if (cells.exists) {
      final controller = $.tester.widget<TextField>(cells.first.finder).controller;
      return $(TextField).which<TextField>((w) => identical(w.controller, controller)).first;
    }
    await $.pump(const Duration(milliseconds: 300));
  }
  throw StateError('No balance cell with $qty. On screen: ${screenTexts()}');
}

Future<void> saveBalances(PatrolIntegrationTester $) async {
  await $.pump(const Duration(milliseconds: 500));
  await $('حفظ وتثبيت كافة الأرصدة').scrollTo().tap();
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
    await waitOrDump($, $(RegExp(RegExp.escape(agencyReceiptNo))), timeout: const Duration(seconds: 45));

    // 4. Branch balances: branch A cannot go below what it handed out.
    await $('الأرصدة').first.tap();
    await waitOrDump($, $('حفظ وتثبيت كافة الأرصدة'));
    final cellA = await balanceCell($, qtyA);
    final cellB = await balanceCell($, qtyB);
    await typeInto($, cellA, '0');
    await saveBalances($);
    await waitOrDump($, $(RegExp('أقل من المنصرف')), timeout: const Duration(seconds: 45));
    expect(await serverAllocated(branchA), qtyA, reason: 'a refused save must not change $branchA');
    expect(await serverAllocated(branchB), qtyB, reason: 'a refused save must not change $branchB');

    // 5. Put branch A back, raise branch B, and save through the server.
    await typeInto($, cellA, '$qtyA');
    await typeInto($, cellB, '$savedQtyB');
    await saveBalances($);
    await waitOrDump($, $(RegExp('تم حفظ وتثبيت كافة الأرصدة بنجاح')), timeout: const Duration(seconds: 45));
    expect(await serverAllocated(branchB), savedQtyB, reason: '$branchB must hold the saved balance');
    expect(await serverAllocated(branchA), qtyA, reason: '$branchA was not changed');

    // 6. The other agency tabs open.
    await $('Voucher').first.tap();
    await $.pump(const Duration(seconds: 2));
    await $('المبيعات').first.tap();
    await $.pump(const Duration(seconds: 2));
    await $('مخزون الهدايا').first.tap();
    await waitOrDump($, $(RegExp(agencyGiftName)));

    // 7. Sign out returns to the login form, and a reload would too: no
    // stored portal session and no partner identity on the portal app.
    await signOutOfPortal($);
    expect($(agencyPortalTitle), findsWidgets);
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final stored = prefs.getKeys().where((k) => k.startsWith('tashil_portal_auth_v2_') && k.contains(agencyCo.slug));
    expect(stored, isEmpty, reason: 'portal session still stored after sign out: $stored');
    final user = FirebaseAuth.instanceFor(app: Firebase.app(kPartnerPortalAppName)).currentUser;
    expect(user == null || user.isAnonymous, isTrue, reason: 'partner identity still signed in: ${user?.uid}');
  });
}
