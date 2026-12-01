// TAG-97: the activation review shows and compares Cairo calendar days.
// The form stores a picked day as Cairo 00:00 (a UTC instant on the day
// before), so reading y/m/d straight off the DateTime showed one day less.
import 'package:al_mraay/core/utils/receipt_date_window.dart';
import 'package:al_mraay/features/admin/domain/campaign_activation_review.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/widgets/campaign_activation_summary_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

DateTime _picked(int y, int m, int d) => pickedDayToCairoInstant(DateTime(y, m, d));

/// 2026-11-29 10:00 Cairo.
final _now = DateTime.utc(2026, 11, 29, 8);

EventModel _campaign({required DateTime start, required DateTime end, bool isActive = true}) => EventModel(
      id: 'e1',
      eventName: 'Cadbury Dec',
      targetCompany: 'Cadbury',
      companySlug: 'cadbury',
      minimumSpend: 200,
      requiredProducts: const ['كادبري'],
      customPrompt: 'p',
      startDate: start,
      endDate: end,
      isActive: isActive,
      allocatedPrizes: [
        AllocatedPrize(giftId: 'g1', name: 'فواتشر 50', allocatedQuantity: 10, remainingQuantity: 10, branchId: 'b1', branchName: 'فرع المعادي'),
      ],
    );

Iterable<String> _messages(CampaignActivationReview r) => r.warnings.map((w) => w.message);
bool _expired(CampaignActivationReview r) =>
    r.warnings.any((w) => w.level == ReviewLevel.danger && w.message.contains('فات'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  test('picker values are UTC instants on the day before (the bug setup)', () {
    final start = _picked(2026, 11, 29);
    expect(start.isUtc, isTrue);
    expect(start, DateTime.utc(2026, 11, 28, 22));
  });

  testWidgets('dialog shows the picked start and end days (QA-23)', (tester) async {
    tester.view.physicalSize = const Size(1400, 2400);
    addTearDown(tester.view.resetPhysicalSize);
    final review = CampaignActivationReview.of(
      _campaign(start: _picked(2026, 11, 29), end: _picked(2026, 12, 29)),
      isNew: true,
      now: _now,
    );
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => CampaignActivationSummaryDialog.show(context, review),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('2026-11-29'), findsOneWidget);
    expect(find.text('2026-12-29'), findsOneWidget);
    expect(find.text('2026-11-28'), findsNothing);
    expect(find.text('2026-12-28'), findsNothing);
    // Nothing is wrong with the dates, so the button is the normal one.
    expect(review.hasDanger, isFalse);
    expect(find.text('تأكيد وتفعيل الحملة'), findsOneWidget);
    expect(find.text('تفعيل رغم التحذيرات'), findsNothing);
  });

  group('CampaignActivationReview.of uses Cairo days', () {
    test('last day = today (Cairo): no "passed" danger', () {
      final r = CampaignActivationReview.of(
          _campaign(start: _picked(2026, 11, 1), end: _picked(2026, 11, 29)), isNew: true, now: _now);
      expect(_expired(r), isFalse);
      expect(r.hasDanger, isFalse);
    });

    test('last day = yesterday: danger with yesterday\'s date', () {
      final r = CampaignActivationReview.of(
          _campaign(start: _picked(2026, 11, 1), end: _picked(2026, 11, 28)), isNew: true, now: _now);
      expect(_expired(r), isTrue);
      expect(_messages(r).firstWhere((m) => m.contains('فات')), contains('2026-11-28'));
    });

    test('start = tomorrow: info with tomorrow\'s date', () {
      final r = CampaignActivationReview.of(
          _campaign(start: _picked(2026, 11, 30), end: _picked(2026, 12, 29)), isNew: true, now: _now);
      final info = r.warnings.firstWhere((w) => w.message.contains('الحملة تبدأ يوم'));
      expect(info.level, ReviewLevel.info);
      expect(info.message, contains('2026-11-30'));
    });

    test('start = today: no "starts on" info', () {
      final r = CampaignActivationReview.of(
          _campaign(start: _picked(2026, 11, 29), end: _picked(2026, 12, 29)), isNew: true, now: _now);
      expect(_messages(r).any((m) => m.contains('الحملة تبدأ يوم')), isFalse);
    });

    test('TAG-18: paused (not manually) future campaign shows its start day', () {
      final r = CampaignActivationReview.of(
        _campaign(start: _picked(2026, 12, 1), end: _picked(2026, 12, 29), isActive: false),
        isNew: false,
        willBeActive: false,
        pausedManually: false,
        now: _now,
      );
      expect(_messages(r).firstWhere((m) => m.contains('هتتفعّل تلقائيًا')), contains('2026-12-01'));
    });

    test('TAG-18: paused campaign already open activates tomorrow (Cairo)', () {
      final r = CampaignActivationReview.of(
        _campaign(start: _picked(2026, 11, 1), end: _picked(2026, 11, 29), isActive: false),
        isNew: false,
        willBeActive: false,
        pausedManually: false,
        now: _now,
      );
      expect(_messages(r).firstWhere((m) => m.contains('هتتفعّل تلقائيًا')), contains('2026-11-30'));
    });

    test('Firestore-like local DateTime of the same instant gives the same days', () {
      final utc = _campaign(start: _picked(2026, 11, 30), end: _picked(2026, 11, 28));
      final local = _campaign(start: _picked(2026, 11, 30).toLocal(), end: _picked(2026, 11, 28).toLocal());
      final a = CampaignActivationReview.of(utc, isNew: true, now: _now);
      final b = CampaignActivationReview.of(local, isNew: true, now: _now.toLocal());
      expect(_messages(b).toList(), _messages(a).toList());
      expect(_messages(b).firstWhere((m) => m.contains('فات')), contains('2026-11-28'));
      expect(_messages(b).firstWhere((m) => m.contains('الحملة تبدأ يوم')), contains('2026-11-30'));
    });

    test('"now" is read as Cairo time at the day boundary', () {
      final c = _campaign(start: _picked(2026, 11, 1), end: _picked(2026, 11, 29));
      // 23:59 Cairo on the last day: still open.
      expect(_expired(CampaignActivationReview.of(c, isNew: true, now: DateTime.utc(2026, 11, 29, 21, 59))), isFalse);
      // 00:00 Cairo the next day (still 29/11 in UTC): passed.
      final r = CampaignActivationReview.of(c, isNew: true, now: DateTime.utc(2026, 11, 29, 22));
      expect(_expired(r), isTrue);
      expect(_messages(r).firstWhere((m) => m.contains('فات')), contains('2026-11-29'));
    });

    test('summer time (UTC+3) picked day still shows the same day', () {
      final r = CampaignActivationReview.of(
          _campaign(start: _picked(2026, 7, 15), end: _picked(2026, 7, 20)), isNew: true, now: DateTime.utc(2026, 7, 10, 8));
      expect(_picked(2026, 7, 15), DateTime.utc(2026, 7, 14, 21));
      expect(_messages(r).firstWhere((m) => m.contains('الحملة تبدأ يوم')), contains('2026-07-15'));
    });
  });
}
