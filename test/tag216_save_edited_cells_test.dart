// TAG-216: «حفظ» on the balances screen sends only the cells the user changed,
// each with the balance the user saw, so the server can tell a cell somebody
// else changed meanwhile.
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _changed = 'رصيد (كوب) في فرع (فرع سموحة) اتغيّر من 20 لـ 30 من مكان تاني بعد ما كتبت الرقم.';

class _Result extends Fake implements HttpsCallableResult<dynamic> {
  @override
  dynamic get data => {'ok': true};
}

class _Functions extends Fake implements FirebaseFunctions {
  _Functions(this.server);
  final _Server server;

  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) => server;
}

class _Server extends Fake implements HttpsCallable {
  final calls = <Map<String, dynamic>>[];
  FirebaseFunctionsException? refusal;

  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    calls.add(Map<String, dynamic>.from(parameters as Map));
    if (refusal != null) throw refusal!;
    return _Result() as HttpsCallableResult<T>;
  }

  /// The edits of the last save as «branch/gift from→to».
  List<String> get lastEdits => [
        for (final e in (calls.last['events'] as List).single['edits'] as List)
          '${e['branchId']}/${e['giftId']} ${e['from']}→${e['to']}',
      ];
}

void main() {
  late FakeFirebaseFirestore db;
  late _Server server;

  List<Map<String, dynamic>> rows(int first) => [
        for (final (id, name, quantity) in [('b1', 'فرع سموحة', first), ('b2', 'فرع سموحة ميني', 20)])
          AllocatedPrize(
            giftId: 'g1',
            name: 'كوب',
            allocatedQuantity: quantity,
            remainingQuantity: quantity,
            branchId: id,
            branchName: name,
          ).toMap(),
      ];

  Future<void> onServer(WidgetTester tester, int first, {int? stockRev}) async {
    await db.collection('events').doc('e1').update({'allocatedPrizes': rows(first), 'stockRev': ?stockRev});
    await tester.pumpAndSettle();
  }

  /// [slug] differs per test: the screen keeps a static cache per company.
  Future<void> open(WidgetTester tester, String slug) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    db = FakeFirebaseFirestore();
    server = _Server();
    await db.collection('company_gifts').doc('g1').set({
      'giftName': 'كوب',
      'companySlug': slug,
      'targetCompany': 'شركة',
      'giftType': 'product',
    });
    await db.collection('events').doc('e1').set({
      ...EventModel(
        id: 'e1',
        eventName: 'حملة',
        targetCompany: 'شركة',
        companySlug: slug,
        minimumSpend: 0,
        requiredProducts: const [],
        branchIds: const ['b1', 'b2'],
        branchNames: const ['فرع سموحة', 'فرع سموحة ميني'],
      ).toFirestore(),
      'allocatedPrizes': rows(20),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        companyGiftsServiceProvider.overrideWithValue(CompanyGiftsService(db, functions: _Functions(server))),
      ],
      child: MaterialApp(
        home: Scaffold(body: BranchStockBalancesScreen(lockedCompanySlug: slug, initialEventId: 'e1')),
      ),
    ));
    await tester.pumpAndSettle();
  }

  final cell = find.descendant(
    of: find.byWidgetPredicate((w) => w is Semantics && w.properties.identifier == E2eIds.balanceCell),
    matching: find.byType(TextField),
  );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(cell.first, text);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('حفظ').first);
    await tester.tap(find.text('حفظ').first);
    await tester.pumpAndSettle();
  }

  testWidgets('only the edited cell is sent', (tester) async {
    await open(tester, 'tag216-one');
    await type(tester, '35');
    await save(tester);
    expect(server.lastEdits, ['b1/g1 20→35']);
    final event = (server.calls.single['events'] as List).single as Map;
    expect(event.containsKey('allocatedPrizes'), isFalse);
    expect(server.calls.single.containsKey('movements'), isFalse);
  });

  testWidgets('nothing edited: nothing is sent', (tester) async {
    await open(tester, 'tag216-none');
    await save(tester);
    expect(server.calls, isEmpty);
  });

  testWidgets('someone else changed the cell after the user typed: the number the user saw is sent', (tester) async {
    await open(tester, 'tag216-conflict');
    await type(tester, '35');
    await onServer(tester, 30);
    server.refusal =
        FirebaseFunctionsException(message: _changed, code: 'failed-precondition', details: {'reason': 'balance_changed'});
    await save(tester);
    expect(server.lastEdits, ['b1/g1 20→35']);
    expect(find.textContaining(_changed), findsOneWidget);
    expect(tester.widget<TextField>(cell.first).controller!.text, '35', reason: 'the typed number stays');

    server.refusal = null;
    await save(tester);
    expect(server.lastEdits, ['b1/g1 30→35'], reason: 'the user was told, and saves again');
  });

  testWidgets('any other refusal keeps the number the user saw', (tester) async {
    await open(tester, 'tag216-other');
    await type(tester, '35');
    server.refusal = FirebaseFunctionsException(message: 'السيرفر مشغول', code: 'unavailable');
    await save(tester);
    await onServer(tester, 30);
    await save(tester);
    expect(server.lastEdits, ['b1/g1 20→35']);
  });

  testWidgets('a second edit right after a save starts from the saved number', (tester) async {
    await open(tester, 'tag216-twice');
    await type(tester, '35');
    await save(tester);
    await type(tester, '40');
    await save(tester);
    expect(server.lastEdits, ['b1/g1 35→40'], reason: 'before the server copy came back');
    await onServer(tester, 40);
    await type(tester, '10');
    await save(tester);
    expect(server.lastEdits, ['b1/g1 40→10']);
  });

  // TAG-327: a tab in the background draws nothing, so its own save and the
  // phone's save after it can arrive together.
  String shown(WidgetTester tester) => tester.widget<TextField>(cell.first).controller!.text;

  testWidgets('a save from the phone right after the one here is shown, not kept as an edit', (tester) async {
    await open(tester, 'tag327-together');
    await type(tester, '35');
    await save(tester);
    await onServer(tester, 36, stockRev: 2);
    expect(shown(tester), '36');
    await save(tester);
    expect(server.calls, hasLength(1), reason: 'nothing was edited since');
    await type(tester, '40');
    await save(tester);
    expect(server.lastEdits, ['b1/g1 36→40']);
  });

  testWidgets('the phone puts the first number back before this screen saw its own save', (tester) async {
    await open(tester, 'tag327-back');
    await type(tester, '35');
    await save(tester);
    await onServer(tester, 20, stockRev: 2);
    expect(shown(tester), '20');
    await type(tester, '25');
    await save(tester);
    expect(server.lastEdits, ['b1/g1 20→25']);
  });

  testWidgets('a number typed after the save stays, and is sent from what the user saw', (tester) async {
    await open(tester, 'tag327-typed');
    await type(tester, '35');
    await save(tester);
    await type(tester, '37');
    await onServer(tester, 36, stockRev: 2);
    expect(shown(tester), '37');
    await save(tester);
    expect(server.lastEdits, ['b1/g1 35→37'], reason: 'the server refuses it: the balance is 36 now');
  });

  testWidgets('before the server copy comes back the saved number stays', (tester) async {
    await open(tester, 'tag327-waiting');
    await type(tester, '35');
    await save(tester);
    await db.collection('events').doc('e1').update({'eventName': 'حملة تانية'});
    await tester.pumpAndSettle();
    expect(shown(tester), '35');
  });

  testWidgets('typing the old number again after a save is an edit', (tester) async {
    await open(tester, 'tag327-undo');
    await type(tester, '35');
    await save(tester);
    await type(tester, '20');
    await onServer(tester, 35, stockRev: 1);
    expect(shown(tester), '20');
    await save(tester);
    expect(server.lastEdits, ['b1/g1 35→20']);
  });
}
