// TAG-211: a receipt that played one of its two chances goes on with the second.
import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/services/receipt_deduplication_helper.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:al_mraay/features/games/presentation/choose_gift_screen.dart';
import 'package:al_mraay/features/games/presentation/scratch_card_screen.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';


class _Server extends CompanyGiftsService {
  _Server(super.db);
  final indexes = <int>[];

  @override
  Future<WheelSpinResult> claimWheelSpin({
    required String eventId,
    required String receiptId,
    required List<String> candidates,
    required int spinIndex,
    String? branchId,
    Map<String, dynamic>? receiptPatch,
  }) async {
    indexes.add(spinIndex);
    final name = spinIndex == 0 ? 'هدية gold' : 'هدية cup';
    return WheelSpinResult(label: name, giftName: name, giftId: '', remainingChances: 1 - spinIndex);
  }
}

Map<String, dynamic> _answer([Map<String, dynamic> over = const {}]) => {
      'duplicate': true,
      'locked': true,
      'receiptId': 'rcpt_E_1',
      'partialResume': {
        'chancesLeft': 1,
        'giftsWon': ['هدية gold'],
        'branchId': 'b1',
        'branchName': 'فرع b1',
        'phoneTail': '111',
        ...over,
      },
    };

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('parseResume', () {
    test('played in part: what is left and what was won', () {
      final r = ReceiptDeduplicationHelper.parseResume(_answer())!;
      expect(r.receiptId, 'rcpt_E_1');
      expect(r.chances, 1);
      expect(r.giftsWon, ['هدية gold']);
      expect(r.phoneTail, '111');
      expect(r.branchId, 'b1');
    });
    test('nothing left, or no won list: not resumable', () {
      expect(ReceiptDeduplicationHelper.parseResume(_answer({'chancesLeft': 0})), isNull);
      expect(ReceiptDeduplicationHelper.parseResume(_answer({'giftsWon': <String>[]})), isNull);
      expect(ReceiptDeduplicationHelper.parseResume(_answer({'giftsWon': ['']})), isNull);
    });
    test('never played keeps the TAG-163 answer', () {
      final r = ReceiptDeduplicationHelper.parseResume({
        'resumable': true,
        'receiptId': 'x',
        'resume': {'chancesEarned': 2},
      })!;
      expect(r.chances, 2);
      expect(r.giftsWon, isEmpty);
    });
  });

  testWidgets('the message offers the remaining chance', (tester) async {
    var go = false;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => showReceiptIssueDialog(
            context: context,
            kind: ReceiptIssueKind.resumePartial,
            isArabic: true,
            onPrimary: () => go = true,
          ),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('الفاتورة دي كسبت قبل كده، ولسه ليها فرصة تانية'), findsOneWidget);
    await tester.tap(find.text('العب الفرصة الباقية'));
    await tester.pumpAndSettle();
    expect(go, isTrue);
  });

  /// Opens [game] on top of a «home» page, like the rep page does.
  Future<_Server> open(WidgetTester tester, Widget game) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 780);
    addTearDown(tester.view.reset);
    final db = FakeFirebaseFirestore();
    final event = EventModel(
      id: 'e1',
      eventName: 'مهرجان',
      targetCompany: 'شركة',
      minimumSpend: 0,
      requiredProducts: const [],
      gameType: 'wheel',
      branchIds: const ['b1'],
      branchNames: const ['فرع b1'],
      allocatedPrizes: [
        for (final g in ['gold', 'cup'])
          AllocatedPrize(
              giftId: g, name: 'هدية $g', allocatedQuantity: 5, remainingQuantity: 5, branchId: 'b1', branchName: 'فرع b1'),
      ],
    );
    await db.collection('events').doc('e1').set(event.toFirestore());
    final server = _Server(db);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        soundEnabledProvider.overrideWith((ref) => false),
        firestoreProvider.overrideWithValue(db),
        companyGiftsServiceProvider.overrideWithValue(server),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => game)),
            child: const Text('home'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('home'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    return server;
  }

  Widget wheel({List<String> won = const []}) => SpinTheWheelScreen(
        eventId: 'e1',
        transactionId: 'r1',
        branchId: 'b1',
        prizes: const ['هدية gold', 'هدية cup'],
        totalChances: 2,
        wonPrizes: won,
        enableWhatsAppWinnerNotification: false,
      );

  // The default outlasts the 14 s spin.
  Future<void> wait(WidgetTester tester, [int steps = 34]) async {
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  final stay = find.byKey(const ValueKey('leave_chances_stay'));
  final leave = find.byKey(const ValueKey('leave_chances_leave'));

  testWidgets('a resumed wheel opens on chance 2 and asks for spin 1 only', (tester) async {
    final server = await open(tester, wheel(won: const ['هدية gold']));
    expect(find.textContaining('الفرصة 2 من إجمالي 2'), findsOneWidget);
    await tester.tap(find.byType(M3ActionButton).first);
    await wait(tester);
    expect(server.indexes, [1]);
    expect(find.text('تم (العميل التالي)'), findsOneWidget);
    await close(tester);
  });

  testWidgets('leaving after the first gift asks first', (tester) async {
    await open(tester, wheel());
    await tester.tap(find.byType(M3ActionButton).first);
    await wait(tester);
    final out = find.byKey(const ValueKey('leave_chances'));
    await tester.ensureVisible(out);
    await tester.tap(out);
    await wait(tester, 2);
    expect(find.text('لسه ليك فرصة واحدة'), findsOneWidget);
    await tester.tap(stay);
    await wait(tester, 2);
    expect(out, findsOneWidget, reason: 'the gift window is still open');

    await tester.tap(out);
    await wait(tester, 2);
    await tester.tap(leave);
    await wait(tester, 4);
    expect(find.byType(SpinTheWheelScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
    await close(tester);
  });

  for (final (name, game) in [
    ('wheel', wheel(won: const ['هدية gold'])),
    (
      'scratch card',
      const ScratchCardScreen(
        eventId: 'e1',
        transactionId: 'r1',
        branchId: 'b1',
        prizes: ['هدية gold'],
        totalChances: 2,
        wonPrizes: ['هدية gold'],
        enableWhatsAppWinnerNotification: false,
      )
    ),
  ]) {
    testWidgets('system back on the $name asks first', (tester) async {
      await open(tester, game);
      expect(find.textContaining('الفرصة 2 من إجمالي 2'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await wait(tester, 2);
      await tester.tap(stay);
      await wait(tester, 2);
      expect(find.byWidget(game), findsOneWidget);
      await tester.binding.handlePopRoute();
      await wait(tester, 2);
      await tester.tap(leave);
      await wait(tester, 4);
      expect(find.byWidget(game), findsNothing);
      await close(tester);
    });
  }

  testWidgets('choose gift: back before the stored gifts are read asks nothing', (tester) async {
    // r1 is not in the store, so the stored gifts can never be read.
    await open(
      tester,
      const ChooseGiftScreen(
        eventId: 'e1',
        transactionId: 'r1',
        branchId: 'b1',
        prizes: ['هدية gold', 'هدية cup'],
        totalChances: 2,
        enableWhatsAppWinnerNotification: false,
      ),
    );
    await tester.binding.handlePopRoute();
    await wait(tester, 4);
    expect(find.byType(ChooseGiftScreen), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    await close(tester);
  });
}
