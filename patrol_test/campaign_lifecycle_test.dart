import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/main.dart' as app;
import 'package:patrol/patrol.dart';

import 'support/campaign_lifecycle.dart';
import 'support/emulator.dart';
import 'support/flows.dart';

// TAG-24: the admin's campaign journey on the local emulators: create a
// campaign, save it as a draft, try it on a receipt, activate it, then pause
// it and see the suspended page on the rep link.
void main() {
  patrolTest('admin: create a campaign, draft, try a receipt, activate, pause', (
    $,
  ) async {
    assertEmulatorBuild();
    await seedAdmin();
    await clearLifecycleCampaign();

    app.main();
    await signInAsAdmin($);

    // 1. Campaign details. The company is typed, not picked: no company is
    // seeded for this journey.
    await $(RegExp('^إنشاء حملة')).first.scrollTo().tap();
    await waitOrDump($, $('البيانات الأساسية للحملة'));
    await typeInto($, _field($, 'اسم الحملة'), lifecycleEventName);
    await typeInto($, _field($, 'اسم الشركة المستهدفة'), lifecycleCompany);
    await typeInto($, _field($, 'معرّف الرابط'), lifecycleSlug);
    await typeInto($, _field($, 'الحد الأدنى للشراء'), '200');

    // 2. Through the steps to the review step.
    for (final step in [
      'الفروع',
      'الهدايا والمخزون',
      'القواعد',
      'المراجعة والحفظ',
    ]) {
      final next = $('التالي: $step');
      await waitOrDump($, next);
      await next.scrollTo().tap();
      await $.pump(const Duration(milliseconds: 500));
    }

    // 3. A draft is staff only: nothing in events yet.
    await waitOrDump($, $('حفظ كمسودة'));
    await $('حفظ كمسودة').scrollTo().tap();
    await waitOrDump($, $(RegExp('^تم حفظ المسودة')));
    expect(await lifecycleDrafts(), hasLength(1));
    expect(await lifecycleCampaign(), isNull);

    // 4. «جرّب على فاتورة»: below the minimum is refused, above it passes,
    // and neither writes anything.
    await $('جرّب على فاتورة').scrollTo().tap();
    await waitOrDump($, $('جرّب الحملة على فاتورة'));
    await _tryLine($, price: '100');
    await waitOrDump($, $('الفاتورة مش مؤهلة'));
    await _tryLine($, price: '250');
    await waitOrDump($, $('الفاتورة مؤهلة حسب شروط الحملة'));
    expect(await lifecycleReceipts(), 0);
    expect(await lifecycleCampaign(), isNull);
    await $('إغلاق').tap();

    // 5. Review, then activate. No dates were picked, so the review warns
    // that the campaign stays open.
    await $('مراجعة وتفعيل الحملة').scrollTo().tap();
    await waitOrDump($, $('مراجعة قبل تفعيل الحملة'));
    expect($(RegExp('^لم يتم تحديد تاريخ البداية')), findsOneWidget);
    await $('تفعيل رغم التحذيرات').tap();
    await waitOrDump($, $('تم ومتابعة'));
    await $('تم ومتابعة').tap();
    final saved = await lifecycleCampaign();
    expect(saved?.isActive, isTrue);
    expect(saved?.minimumSpend, 200);
    expect(await lifecycleDrafts(), isEmpty);

    // 6. The rep link is open.
    await waitOrDump($, $(RegExp('^إنشاء حملة')));
    await openRoute($, '/c/$lifecycleSlug');
    await waitOrDump($, $('اسم العميل (اختياري)'));
    expect($(_suspended), findsNothing);
    await _back($);

    // 7. The campaign's switch pauses it, and the rep link says so.
    await _pauseFromCard($);
    await openRoute($, '/c/$lifecycleSlug');
    await waitOrDump($, $(_suspended));
    expect($('اسم العميل (اختياري)'), findsNothing);
  });
}

const _suspended = 'تم إيقاف هذه الحملة الترويجية مؤقتاً';

/// The form field whose label starts with [label].
PatrolFinder _field(PatrolIntegrationTester $, String label) => $(
  find.ancestor(
    of: find.textContaining(RegExp('^$label')),
    matching: find.byType(TextFormField),
  ),
).first;

/// Fills the dry-run dialog's only line and runs it.
Future<void> _tryLine(PatrolIntegrationTester $, {required String price}) async {
  final dialog = $(AlertDialog);
  // Date, item name, unit price, quantity.
  await typeInto($, dialog.$(TextField).at(1), 'منتج رحلة الأدمن');
  await typeInto($, dialog.$(TextField).at(2), price);
  await dialog.$('جرّب').tap();
}

Future<void> _back(PatrolIntegrationTester $) async {
  $.tester.state<NavigatorState>(find.byType(Navigator).first).pop();
  await $.pump(const Duration(milliseconds: 500));
}

/// Turns off the switch on the campaign's card and waits for the server.
Future<void> _pauseFromCard(PatrolIntegrationTester $) async {
  final card = $(
    find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          w.properties.label == 'حالة الحملة $lifecycleEventName: مفعلة',
    ),
  );
  await waitOrDump($, card);
  await card.$(Switch).scrollTo().tap();
  final end = DateTime.now().add(const Duration(seconds: 30));
  while (DateTime.now().isBefore(end)) {
    await $.pump(const Duration(milliseconds: 500));
    final campaign = await lifecycleCampaign();
    if (campaign != null && !campaign.isActive) {
      expect(campaign.pausedManually, isTrue);
      return;
    }
  }
  throw StateError('The campaign is still active. On screen: ${screenTexts()}');
}
