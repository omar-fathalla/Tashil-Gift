// TAG-190: the server recorded a spin, its answer was lost and the network was
// still down when the screen read the receipt. The next press must show that
// gift, and the last spin must not say a chance was cancelled.
import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/utils/error_handler.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Records gold, then cup, like the server does. [drop] loses the first answer;
/// [receipt] is what the screen can read from the network afterwards.
class _Server extends CompanyGiftsService {
  _Server(this.db, {this.receiptReadable = false}) : super(db);
  final FakeFirebaseFirestore db;
  final bool receiptReadable;
  final won = <String>[];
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
    if (won.length <= spinIndex) won.add(won.isEmpty ? 'هدية gold' : 'هدية cup');
    final left = 2 - won.length;
    if (indexes.length == 1) {
      if (receiptReadable) {
        await db.collection('receipts_transactions').doc(receiptId).set({'prizes_won': won, 'remaining_chances': left});
      }
      throw FirebaseFunctionsException(code: 'internal', message: 'internal');
    }
    return WheelSpinResult(label: won[spinIndex], giftName: won[spinIndex], giftId: '', remainingChances: left + won.length - spinIndex - 1);
  }
}

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  Future<_Server> open(WidgetTester tester, {bool receiptReadable = false}) async {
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
    final server = _Server(db, receiptReadable: receiptReadable);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        soundEnabledProvider.overrideWith((ref) => false),
        firestoreProvider.overrideWithValue(db),
        companyGiftsServiceProvider.overrideWithValue(server),
      ],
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
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    return server;
  }

  final lost = find.textContaining('النت فصل وقت اللفة');
  final cancelled = find.byKey(const ValueKey('chances_cancelled_ok'));

  Future<void> press(WidgetTester tester, [Finder? button]) async {
    await tester.tap(button ?? find.byType(M3ActionButton).first);
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  testWidgets('the press after a lost answer shows the recorded gift', (tester) async {
    final server = await open(tester);
    await tester.tap(find.byType(M3ActionButton).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(lost, findsOneWidget);
    expect(server.won, ['هدية gold']);

    // The bar covers the spin button and carries its own.
    await tester.pump(const Duration(milliseconds: 500));
    await press(tester, find.text('لف تاني'));
    expect(server.indexes, [0, 0]);
    expect(server.won, ['هدية gold']);
    expect(find.textContaining('هدية gold'), findsWidgets);
    expect(cancelled, findsNothing);
    await close(tester);
  });

  testWidgets('a readable receipt answers at once, without a message', (tester) async {
    final server = await open(tester, receiptReadable: true);
    await press(tester);
    expect(server.indexes, [0]);
    expect(lost, findsNothing);
    expect(cancelled, findsNothing);
    await close(tester);
  });

  test('other games keep their own message', () {
    final e = FirebaseFunctionsException(code: 'unavailable', message: 'x');
    expect(AppErrorHandler.claimFailureMessage(e), isNot(contains('لف العجلة')));
  });
}
