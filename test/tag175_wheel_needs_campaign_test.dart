// TAG-175: when the campaign cannot be read, the wheel must not fall back to
// letting the device pick and claim a gift.
import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _Gifts extends CompanyGiftsService {
  _Gifts(super.db);
  int serverSpins = 0;
  int deviceClaims = 0;

  @override
  Future<WheelSpinResult> claimWheelSpin({
    required String eventId,
    required String receiptId,
    required List<String> candidates,
    required int spinIndex,
    String? branchId,
    Map<String, dynamic>? receiptPatch,
  }) async {
    serverSpins++;
    return WheelSpinResult(label: 'هدية gold', giftName: 'هدية gold', giftId: 'gold', remainingChances: 2 - serverSpins);
  }

  @override
  Future<void> decrementCampaignPrize(
    String eventId,
    String prizeIdentifier, {
    String? branchId,
    int count = 1,
    double? unitValue,
    bool? isVoucher,
    String gameType = 'claim',
    String? receiptId,
    Map<String, dynamic>? receiptPatch,
    int? claimSlot,
  }) async {
    deviceClaims++;
  }
}

final _event = EventModel(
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
      AllocatedPrize(giftId: g, name: 'هدية $g', allocatedQuantity: 5, remainingQuantity: 5, branchId: 'b1', branchName: 'فرع b1'),
  ],
);

/// While true, every read of Firestore fails.
final _offline = StateProvider<bool>((ref) => false);

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  late FakeFirebaseFirestore db;
  late _Gifts gifts;
  late ProviderContainer container;

  Future<void> open(WidgetTester tester, {bool offline = false, EventModel? event}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    db = FakeFirebaseFirestore();
    if (event != null) await db.collection('events').doc('e1').set(event.toFirestore());
    gifts = _Gifts(db);
    container = ProviderContainer(overrides: [
      soundEnabledProvider.overrideWith((ref) => false),
      firestoreProvider.overrideWith((ref) => ref.watch(_offline) ? throw StateError('offline') : db),
      companyGiftsServiceProvider.overrideWithValue(gifts),
    ]);
    addTearDown(container.dispose);
    container.read(_offline.notifier).state = offline;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
        home: SpinTheWheelScreen(
          eventId: 'e1',
          transactionId: 'r1',
          branchId: 'b1',
          prizes: ['هدية gold', 'هدية cup'],
          totalChances: 2,
          enableWhatsAppWinnerNotification: false,
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds * 2; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> press(WidgetTester tester) async {
    await tester.tap(find.byType(M3ActionButton).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 800));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  final notLoaded = find.textContaining('بيانات الحملة ما اتحمّلتش');
  final button = find.text('لف العجلة واربح!');

  for (final (name, offline) in [('the read fails', true), ('the campaign is missing', false)]) {
    testWidgets('$name: no spin, no claim, and trying again works', (tester) async {
      await open(tester, offline: offline);
      await press(tester);
      expect(notLoaded, findsOneWidget);
      expect(button, findsOneWidget, reason: 'the button is usable again');
      await wait(tester, 3);
      expect(gifts.serverSpins + gifts.deviceClaims, 0);

      await db.collection('events').doc('e1').set(_event.toFirestore());
      container.read(_offline.notifier).state = false;
      await tester.tap(find.text('حاول تاني'));
      await wait(tester, 16);
      expect(gifts.serverSpins, 1);
      expect(gifts.deviceClaims, 0);
      await close(tester);
    });
  }

  testWidgets('a first read that failed is repeated by the press itself', (tester) async {
    await open(tester, offline: true, event: _event);
    container.read(_offline.notifier).state = false;
    await press(tester);
    expect(notLoaded, findsNothing);
    await wait(tester, 16);
    expect(gifts.serverSpins, 1);
    expect(gifts.deviceClaims, 0);
    await close(tester);
  });

  testWidgets('a reload that fails between two chances keeps the server pick', (tester) async {
    await open(tester, event: _event);
    await press(tester);
    container.read(_offline.notifier).state = true;
    await wait(tester, 16);
    expect(gifts.serverSpins, 1);
    await tester.tap(find.textContaining('سحب الفرصة التالية'));
    await wait(tester, 2);
    await press(tester);
    await wait(tester, 16);
    expect(gifts.serverSpins, 2);
    expect(gifts.deviceClaims, 0);
    await close(tester);
  });

  testWidgets('a campaign without stock rows keeps the device pick', (tester) async {
    await open(tester, event: _event.copyWith(allocatedPrizes: const []));
    await press(tester);
    await wait(tester, 16);
    expect(notLoaded, findsNothing);
    expect(gifts.serverSpins, 0);
    expect(gifts.deviceClaims, 1);
    await close(tester);
  });
}
