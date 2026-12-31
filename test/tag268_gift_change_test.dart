import 'package:al_mraay/core/services/claim_callable_fallback.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/utils/error_handler.dart';
import 'package:al_mraay/features/admin/domain/campaign_edit_save.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-268: no browser write of a campaign's stock is left. The server edits
/// and deletes gifts (functions/test/tag268_*), a claim that could not reach it
/// changes nothing, and opening a game only reads.

class _Functions extends Fake implements FirebaseFunctions {
  final calls = <(String, Object?)>[];
  FirebaseFunctionsException? refusal;

  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) => _Callable(this, name);
}

class _Callable extends Fake implements HttpsCallable {
  _Callable(this.server, this.name);
  final _Functions server;
  final String name;

  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    server.calls.add((name, parameters));
    if (server.refusal != null) throw server.refusal!;
    return _Result() as HttpsCallableResult<T>;
  }
}

class _Result extends Fake implements HttpsCallableResult<dynamic> {
  @override
  dynamic get data => {'ok': true};
}

void main() {
  late FakeFirebaseFirestore db;
  late _Functions server;
  late CompanyGiftsService service;

  setUp(() async {
    db = FakeFirebaseFirestore();
    server = _Functions();
    service = CompanyGiftsService(db, functions: server);
    await db.doc('company_gifts/cup').set({'companySlug': 'co', 'giftName': 'كوب', 'imageUrl': 'https://x/cup.png'});
    await db.doc('events/e').set({
      'companySlug': 'co',
      'isActive': true,
      'stockRev': 1,
      'allocatedPrizes': [
        {'giftId': 'cup', 'name': 'كوب', 'allocatedQuantity': 5, 'remainingQuantity': 5},
      ],
      'promotionalRules': [
        {'id': 'r', 'linkedGifts': [{'giftId': 'cup', 'giftName': 'كوب', 'quantity': 1}]},
      ],
    });
    await db.doc('receipts_transactions/r1').set({'status': 'accepted', 'game_played': false});
  });

  Future<Map<String, dynamic>> stored() async => {
        for (final path in ['company_gifts/cup', 'events/e', 'receipts_transactions/r1']) path: (await db.doc(path).get()).data(),
      };

  Future<void> claim() => service.decrementCampaignPrize('e', 'cup', receiptId: 'r1', receiptPatch: {'game_played': true});

  test('a claim the server did not answer changes nothing from the device, and says so', () async {
    final before = await stored();
    for (final code in ['unavailable', 'not-found', 'unimplemented']) {
      server.refusal = FirebaseFunctionsException(message: code, code: code);
      await expectLater(
        claim(),
        throwsA(isA<ClaimCallableException>()
            .having((e) => e.code, 'code', 'unavailable')
            .having((e) => e.message, 'message', 'لم يصل رد الخادم. لم يُخصم رصيد من هذا الجهاز.')),
        reason: code,
      );
    }
    expect(await stored(), before);
    expect((await db.collection('campaign_counters').get()).docs, isEmpty);
  });

  test('a refusal of the server stays as it is', () async {
    server.refusal = FirebaseFunctionsException(message: 'الهدية دي خلصت', code: 'failed-precondition');
    await expectLater(claim(), throwsA(isA<FirebaseFunctionsException>().having((e) => e.message, 'message', 'الهدية دي خلصت')));
  });

  test('edit and delete are one call each, and the page writes nothing itself', () async {
    final before = await stored();
    await service.updateGiftDetails(giftId: 'cup', giftName: ' كوب حراري ', unitValue: 7, imageUrl: ' https://x/new.png ');
    await service.updateGiftDetails(giftId: 'cup', giftName: ' ', removeImage: true, imageUrl: 'https://x/new.png');
    await service.deleteCompanyGift('cup');
    expect(server.calls.map((c) => c.$1), ['updateCompanyGift', 'updateCompanyGift', 'deleteCompanyGift']);
    expect(server.calls.map((c) => c.$2), [
      {'giftId': 'cup', 'giftName': 'كوب حراري', 'unitValue': 7.0, 'imageUrl': 'https://x/new.png'},
      {'giftId': 'cup', 'removeImage': true},
      {'giftId': 'cup'},
    ]);
    expect(await stored(), before);
  });

  test('the admin sees the reason of a refusal, and is told to check when no answer came', () async {
    server.refusal = FirebaseFunctionsException(message: 'مسح الهدايا متاح للأدمن بس.', code: 'permission-denied');
    await expectLater(service.deleteCompanyGift('cup'),
        throwsA(isA<GiftChangeException>().having((e) => e.message, 'message', 'مسح الهدايا متاح للأدمن بس.')));
    server.refusal = FirebaseFunctionsException(message: 'INTERNAL', code: 'internal');
    await expectLater(service.updateGiftDetails(giftId: 'cup', giftName: 'x'),
        throwsA(isA<GiftChangeException>().having((e) => e.message, 'message', CompanyGiftsService.giftNoAnswerText)));
  });

  // TAG-364: the Firebase SDK of the web adds the HTTP status to the text.
  test('a refusal shows the sentence of the server without the web status', () async {
    const sentence = 'الهدية دي مستخدمة في حملة بدأت (مهرجان [2026])';
    final refusal = FirebaseFunctionsException(message: '$sentence [400]', code: 'failed-precondition');
    server.refusal = refusal;
    await expectLater(service.deleteCompanyGift('cup'),
        throwsA(isA<GiftChangeException>().having((e) => e.message, 'message', sentence)));
    expect(AppErrorHandler.getFriendlyMessage(refusal), sentence);
    expect(AppErrorHandler.claimFailureMessage(refusal), sentence);
    expect(CampaignEditSave.rejectionFrom(refusal.code, refusal.message)!.message, sentence);
    expect(serverSentence('حملة [2026]'), 'حملة [2026]');
    expect(serverSentence(' [404]'), isEmpty);
    expect(serverSentence(null), isEmpty);
  });

  test('opening a game with a picture missing on the campaign shows it and does not write the campaign', () async {
    final before = await stored();
    final images = await service.resolvePrizeImagesForEvent(eventId: 'e');
    await pumpEventQueue();
    expect(images['cup'], 'https://x/cup.png');
    expect(images['كوب'], 'https://x/cup.png');
    expect(await stored(), before);
  });
}
