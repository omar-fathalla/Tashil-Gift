// Delegate (promoter) journey (TAG-90). Same steps as
// maestro/emulator/delegate/. Local emulators only (demo-tashil-branch), the
// synthetic receipt (no Gemini), WhatsApp off on the seeded campaigns.
import 'dart:convert';

import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import 'support/delegate_seed.dart';
import 'support/emulator.dart' show assertEmulatorBuild, receiptNumber, syntheticReceiptBytes;
import 'support/flows.dart';

const _pausedTitle = 'تم إيقاف هذه الحملة الترويجية مؤقتاً';
const _duplicateTitle = 'الفاتورة دي اترفعت واتقبلت قبل كده';

PatrolFinder _byId(PatrolIntegrationTester $, String id) =>
    $(find.byWidgetPredicate((w) => w is Semantics && w.properties.identifier == id));

Future<void> _closeDialog(PatrolIntegrationTester $) async {
  await $.tester.tapAt(const Offset(4, 4)); // barrier: every dialog here is dismissible
  await $.pump(const Duration(milliseconds: 600));
}

void main() {
  patrolTest('delegate: promoter link, rules, stock, receipt, 3 gifts, My invoices, duplicate refused', ($) async {
    assertEmulatorBuild();
    await seedDelegateCampaigns();
    final stockBefore = await delegateStockRemaining();

    // 2. /promoter/<slug> with an anonymous session.
    await startAppAt($, '/promoter/$delegateSlug');
    await waitOrDump($, _byId($, E2eIds.promoterCampaignBrief), timeout: const Duration(seconds: 60));
    final user = FirebaseAuth.instance.currentUser;
    expect(user?.isAnonymous, isTrue, reason: 'the promoter link must run on an anonymous session');
    final uid = user!.uid;

    // 3. Campaign idea (rules) and gift balance (stock).
    await _byId($, E2eIds.promoterCampaignBrief).$(IconButton).tap();
    await waitOrDump($, $(RegExp('شريحة 500')));
    await _closeDialog($);
    await _byId($, E2eIds.promoterGiftBalance).$(IconButton).tap();
    await waitOrDump($, $(RegExp('قسيمة شراء 150 جنيه')));
    await _closeDialog($);

    // 4-5. Customer, synthetic receipt, scan, one gift per chance.
    await typeInto($, _byId($, E2eIds.customerName).$(TextField), customerName);
    await typeInto($, _byId($, E2eIds.customerPhone).$(TextField), customerPhone);
    final rounds = await allowSyntheticPreviewError(() async {
      await uploadReceipt($, utf8.encode(syntheticReceiptBytes));
      await $(RegExp('الفرصة الحالية')).waitUntilVisible(timeout: const Duration(seconds: 60));
      return pickGiftEachRound($);
    });
    expect(rounds, 3); // 1402 EGP on a consuming 500/350/200 ladder, max 3 chances

    // 8. Server: 3 gifts, stock decremented by 3, image in Storage, same uid.
    final saved = await delegateReceipt();
    expect(saved.claimed, 3);
    expect(saved.submittedByUid, uid);
    expect(saved.companySlug, delegateSlug);
    expect(await delegateStockRemaining(), stockBefore - 3);
    final images = await delegateReceiptImages();
    expect(images.where((p) => p.startsWith('receipts/$delegateSlug/')), isNotEmpty);

    // 6. My invoices, default "Today" filter, same anonymous session.
    await startAppAt($, '/promoter/$delegateSlug');
    expect(FirebaseAuth.instance.currentUser?.uid, uid);
    await waitOrDump($, _byId($, E2eIds.promoterInvoicesLog), timeout: const Duration(seconds: 60));
    await _byId($, E2eIds.promoterInvoicesLog).$(IconButton).tap();
    await waitOrDump($, $(receiptNumber));
    await waitOrDump($, $('معتمدة ومقبولة'));
    await _closeDialog($);

    // 7. The same receipt again is refused as already spent.
    await allowSyntheticPreviewError(() async {
      await uploadReceipt($, utf8.encode(syntheticReceiptBytes));
      await waitOrDump($, $(_duplicateTitle), timeout: const Duration(seconds: 60));
    });
    expect((await delegateReceipt()).claimed, 3, reason: 'a refused duplicate must not add gifts');
  });

  // 9. A separately seeded campaign paused for reps, both routes.
  patrolTest('delegate: paused campaign on /promoter/<slug>', ($) async {
    assertEmulatorBuild();
    await seedDelegateCampaigns();
    await startAppAt($, '/promoter/$pausedSlug');
    await waitOrDump($, $(_pausedTitle), timeout: const Duration(seconds: 60));
    expect($(RegExp('رفع من المعرض')).exists, isFalse);
  });

  patrolTest('delegate: paused campaign on /promoter/<slug>?event=<id>', ($) async {
    assertEmulatorBuild();
    await seedDelegateCampaigns();
    await startAppAt($, '/promoter/$pausedSlug?event=$pausedEventId');
    await waitOrDump($, $(_pausedTitle), timeout: const Duration(seconds: 60));
    expect($(RegExp('رفع من المعرض')).exists, isFalse);
  });
}
