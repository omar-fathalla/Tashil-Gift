// TAG-112: «حفظ وتفعيل دلوقتي» on the edit review. Same rule as the nightly
// auto-activate: off, not paused by an admin, both dates set, today (Cairo)
// inside the window. The screen activates only after the save succeeded.
import 'dart:io';

import 'package:al_mraay/core/utils/receipt_date_window.dart';
import 'package:al_mraay/features/admin/domain/campaign_activation_review.dart';
import 'package:al_mraay/features/admin/domain/campaign_status_toggle.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:al_mraay/features/admin/presentation/widgets/campaign_activation_summary_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

DateTime _picked(int y, int m, int d) => pickedDayToCairoInstant(DateTime(y, m, d));

/// 2026-12-01 10:00 Cairo.
final _now = DateTime.utc(2026, 12, 1, 8);

EventModel _campaign({DateTime? start, DateTime? end, bool isActive = false, bool pausedManually = false}) => EventModel(
      id: 'e1',
      eventName: 'Knorr',
      targetCompany: 'Unilever',
      companySlug: '512',
      minimumSpend: 200,
      requiredProducts: const ['كنور'],
      customPrompt: 'p',
      startDate: start,
      endDate: end,
      isActive: isActive,
      pausedManually: pausedManually,
    );

CampaignActivationReview _edit(EventModel e) => CampaignActivationReview.of(
      e,
      isNew: false,
      willBeActive: e.isActive,
      pausedManually: e.pausedManually,
      now: _now,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('canActivateNow', () {
    test('off, not paused, today inside the dates -> offered', () {
      final r = _edit(_campaign(start: _picked(2026, 11, 25), end: _picked(2026, 12, 14)));
      expect(r.canActivateNow, isTrue);
      expect(r.warnings.map((w) => w.message).firstWhere((m) => m.contains('هتتفعّل تلقائيًا')), contains('حفظ وتفعيل دلوقتي'));
    });
    test('starts today (first day) and ends today (last day) -> offered', () {
      expect(_edit(_campaign(start: _picked(2026, 12, 1), end: _picked(2026, 12, 9))).canActivateNow, isTrue);
      expect(_edit(_campaign(start: _picked(2026, 11, 1), end: _picked(2026, 12, 1))).canActivateNow, isTrue);
    });
    test('paused by an admin -> not offered', () {
      expect(_edit(_campaign(start: _picked(2026, 11, 25), end: _picked(2026, 12, 14), pausedManually: true)).canActivateNow, isFalse);
    });
    test('ended, starts later, or dates missing -> not offered', () {
      expect(_edit(_campaign(start: _picked(2026, 11, 1), end: _picked(2026, 11, 30))).canActivateNow, isFalse);
      expect(_edit(_campaign(start: _picked(2026, 12, 2), end: _picked(2026, 12, 14))).canActivateNow, isFalse);
      expect(_edit(_campaign(end: _picked(2026, 12, 14))).canActivateNow, isFalse);
      expect(_edit(_campaign(start: _picked(2026, 11, 25))).canActivateNow, isFalse);
    });
    test('already active, or a new campaign -> not offered', () {
      expect(_edit(_campaign(start: _picked(2026, 11, 25), end: _picked(2026, 12, 14), isActive: true)).canActivateNow, isFalse);
      final created = CampaignActivationReview.of(_campaign(start: _picked(2026, 11, 25), end: _picked(2026, 12, 14)),
          isNew: true, now: _now);
      expect(created.canActivateNow, isFalse);
    });
    test('uses the Cairo day: 23:30 UTC on 30/11 is already 1/12 in Cairo', () {
      final r = CampaignActivationReview.of(_campaign(start: _picked(2026, 12, 1), end: _picked(2026, 12, 9)),
          isNew: false, willBeActive: false, pausedManually: false, now: DateTime.utc(2026, 11, 30, 23, 30));
      expect(r.canActivateNow, isTrue);
    });
  });

  Future<CampaignReviewDecision?> open(WidgetTester tester, CampaignActivationReview review, String button) async {
    tester.view.physicalSize = const Size(1400, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    CampaignReviewDecision? result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await CampaignActivationSummaryDialog.showDecision(context, review),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(button));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('the dialog returns saveAndActivate from «حفظ وتفعيل دلوقتي»', (tester) async {
    final r = _edit(_campaign(start: _picked(2026, 11, 25), end: _picked(2026, 12, 14)));
    expect(await open(tester, r, 'حفظ وتفعيل دلوقتي'), CampaignReviewDecision.saveAndActivate);
  });

  testWidgets('a plain save stays a plain save; no activate button when not offered', (tester) async {
    final r = _edit(_campaign(start: _picked(2026, 11, 25), end: _picked(2026, 12, 14), pausedManually: true));
    expect(find.text('حفظ وتفعيل دلوقتي'), findsNothing);
    expect(await open(tester, r, 'تأكيد وحفظ التعديل'), CampaignReviewDecision.save);
    expect(find.text('حفظ وتفعيل دلوقتي'), findsNothing);
  });

  group('CampaignActivateNow (fake Firestore)', () {
    test('writes the dashboard switch patch on the campaign', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('events').doc('e1').set(
          {'isActive': false, 'pausedManually': true, 'statusReason': 'gift_deleted', 'eventName': 'Knorr'});
      final ok = await CampaignActivateNow.run(db, eventId: 'e1', uid: 'admin-1', timestamp: 'T');
      expect(ok, isTrue);
      final d = (await db.collection('events').doc('e1').get()).data()!;
      expect(d['isActive'], isTrue);
      expect(d['pausedManually'], isFalse);
      expect(d['statusUpdatedBy'], 'admin-1');
      expect(d['statusUpdatedAt'], 'T');
      expect(d['eventName'], 'Knorr');
      // TAG-115: turning the campaign back on clears the old pause reason.
      expect(d.containsKey('statusReason'), isFalse);
    });
    test('a missing campaign or empty id returns false and never throws', () async {
      final db = FakeFirebaseFirestore();
      expect(await CampaignActivateNow.run(db, eventId: 'nope', uid: 'u'), isFalse);
      expect(await CampaignActivateNow.run(db, eventId: '', uid: 'u'), isFalse);
    });
  });

  test('the screen activates inside the confirmed-save step, before the links dialog, for every path', () {
    final src = File('lib/features/admin/presentation/create_event_screen.dart').readAsStringSync();
    final finishStart = src.indexOf('Future<void> _finishConfirmedSave(EventModel event, String eventId) async {');
    final finishEnd = src.indexOf('  Future<void> _onLateSaveConfirmed(');
    final finish = src.substring(finishStart, finishEnd);
    final activate = finish.indexOf('CampaignActivateNow.run(');
    final links = finish.indexOf('_showCampaignSuccessLinksDialog(');
    final pop = finish.indexOf('Navigator.of(context).pop()');
    expect(activate, greaterThan(0));
    expect(activate, lessThan(links), reason: 'activate before the links dialog');
    expect(activate, lessThan(pop), reason: 'activate before the screen closes');
    // The choice lives on the state, so the late paths that call
    // _finishConfirmedSave (onLateSuccess, «تحقق») apply it as well.
    expect(src, contains('_activateOnConfirm = decision == CampaignReviewDecision.saveAndActivate'));
    final saveStart = src.indexOf('Future<void> _saveEvent() async {');
    final save = src.substring(saveStart, src.indexOf('Future<bool> _confirmCampaignDocSize('));
    expect(save.contains('CampaignActivateNow.run('), isFalse, reason: 'no write before the save is confirmed');
    for (final late in ['Future<void> _onLateSaveConfirmed(', 'Future<void> _verifyPendingSave() async {']) {
      final body = src.substring(src.indexOf(late));
      expect(body.substring(0, body.indexOf('\n  }\n')).contains('_finishConfirmedSave('), isTrue, reason: late);
    }
  });
}
