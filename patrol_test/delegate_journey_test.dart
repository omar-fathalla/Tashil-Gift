import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:patrol/patrol.dart';

import 'support/delegate.dart';
import 'support/emulator.dart';
import 'support/flows.dart';

// TAG-90: the delegate (مندوب) journey from the delegate link
// /promoter/<slug>, on the local emulators with the synthetic receipt.
// The same journey runs in Maestro (maestro/emulator/delegate/).
void main() {
  patrolTest(
    'delegate: campaign brief, gift stock, upload, 3 gifts, invoices log, duplicate',
    ($) async {
      assertEmulatorBuild();
      await seedDelegateCampaigns();

      await startAppAt($, '/promoter/$delegateSlug');
      await waitOrDump(
        $,
        $('اسم العميل (اختياري)'),
        timeout: const Duration(seconds: 60),
      );

      // 1. The campaign brief: the three spend tiers and their rewards.
      // TAG-106: the kit buttons are found by label. The campaign card shows
      // the same campaign icon, the campaign menu the same gift icon, and the
      // kit Tooltip is a material_ui type that find.byTooltip does not see.
      await $('الدليل').tap();
      await waitOrDump($, $('دليل وقواعد الحملة'));
      expect($('3 عروض'), findsOneWidget);
      expect($('قسيمة شراء 50 جنيه'), findsWidgets);
      await $('إغلاق الدليل').tap();

      // 2. Gift stock before the upload: 5 of 5 for each gift.
      await $('الرصيد').tap();
      await waitOrDump($, $('رصيد ومخزون الهدايا'));
      // TAG-220: the log comes from the server after the dialog opens.
      await waitOrDump($, $(RegExp('5 من إجمالي 5')));
      await $('إغلاق نافذة الرصيد').tap();

      // 3. Customer details, then upload the receipt through the real file
      // chooser and scan it (synthetic fixture: 1402 EGP, no Gemini).
      // TAG-105: the page is built from the M3 kit (package:material_ui),
      // so the fields are found by key, not by the old TextField type.
      await typeInto(
        $,
        $(const ValueKey(E2eIds.promoterCustomerName)),
        'عميل المندوب',
      );
      await typeInto(
        $,
        $(const ValueKey(E2eIds.promoterCustomerPhone)),
        '01000000000',
      );
      final rounds = await allowSyntheticPreviewError(() async {
        await uploadReceipt($, utf8.encode(syntheticReceiptBytes));
        await $(
          RegExp('الفرصة الحالية'),
        ).waitUntilVisible(timeout: const Duration(seconds: 60));
        return pickGiftEachRound($);
      });
      // 1402 EGP on a consuming 500/350/200 ladder: 500, 500, 350.
      expect(rounds, 3);

      // TAG-93: WhatsApp is off for this campaign and a phone was entered:
      // the last winner card says so and never claims a sent message.
      expect($('إشعار الواتساب غير مفعّل لهذه الحملة'), findsOneWidget);
      expect($('تم إرسال الواتساب بنجاح'), findsNothing);

      // 4. Back to the next customer.
      final done = $('تم (العميل التالي)');
      await $.tester.ensureVisible(done.first);
      await $.pump(const Duration(milliseconds: 300));
      await done.tap();
      await waitOrDump($, $('اسم العميل (اختياري)'));

      // 5. The server recorded the receipt with 3 gifts and took them from stock.
      final receipt = await delegateReceipt();
      expect(receipt.status, 'accepted');
      expect(receipt.claimed, 3);
      expect(receipt.customerName, 'عميل المندوب');
      expect(await delegateRemainingStock(), delegateStockUnits - 3);
      expect(
        await receiptImagePaths(companySlug: delegateSlug),
        contains(startsWith('receipts/$delegateSlug/$delegateEventId/')),
        reason: 'the receipt image must go through Storage, not a data: URL',
      );
      // The page may be scrolled down after the last customer; scrollTo only
      // scrolls forward, ensureVisible goes back up to the button.
      await $.tester.ensureVisible(find.text('الرصيد'));
      await $.pump(const Duration(milliseconds: 300));
      await $('الرصيد').tap();
      // 150: 5 -> 3, 100: 5 -> 4 (the "today" counters follow the receipt date).
      await waitOrDump($, $(RegExp('3 من إجمالي 5')));
      expect($(RegExp('4 من إجمالي 5')), findsWidgets);
      await $('إغلاق نافذة الرصيد').tap();

      // 6. The delegate's invoices log lists the receipt.
      await $.tester.ensureVisible(find.text('الفواتير'));
      await $.pump(const Duration(milliseconds: 300));
      await $('الفواتير').tap();
      await waitOrDump($, $(RegExp(RegExp.escape(receiptNumber))));
      // TAG-110: the log is full screen on phones (no barrier), so close it
      // with its close button.
      await $(const ValueKey('promoter_invoices_close')).tap();
      await $.pump(const Duration(seconds: 1));

      // 7. The same receipt a second time is refused.
      await allowSyntheticPreviewError(() async {
        await uploadReceipt($, utf8.encode(syntheticReceiptBytes));
        await waitOrDump(
          $,
          $('الفاتورة دي اترفعت واتقبلت قبل كده'),
          timeout: const Duration(seconds: 60),
        );
      });
      expect(
        (await delegateReceipt()).claimed,
        3,
        reason: 'a duplicate must not claim again',
      );
    },
  );

  // Two ways in: the company link, and the same link naming the paused
  // campaign (?event=), which loads that campaign directly.
  for (final (label, path) in [
    ('company link', '/promoter/$delegatePausedSlug'),
    (
      '?event= link',
      '/promoter/$delegatePausedSlug?event=$delegatePausedEventId',
    ),
  ]) {
    patrolTest(
      'delegate: a campaign closed to delegates shows the suspended screen ($label)',
      ($) async {
        assertEmulatorBuild();
        await seedDelegateCampaigns();

        await startAppAt($, path);
        await waitOrDump(
          $,
          $('تم إيقاف هذه الحملة الترويجية مؤقتاً'),
          timeout: const Duration(seconds: 60),
        );
        expect($('اسم العميل (اختياري)'), findsNothing);
      },
    );
  }
}
