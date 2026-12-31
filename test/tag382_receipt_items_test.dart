// TAG-382: pressing a receipt in the rep app's log opens the campaign's items
// inside its card. They are asked for on the press only, once, and the web
// link keeps its card.
import 'dart:async';

import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_history.dart';
import 'package:al_mraay/features/client_portal/domain/receipt_items.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_items_view.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as kit;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/admin_look.dart' show loadCairo;

Map<String, Object?> _item(String name, String barcode, num quantity, num? price) => {
      'name': name,
      'barcode': barcode,
      'quantity': quantity,
      'price': price,
      'total': price == null ? null : price * quantity,
    };

final _short = [
  _item('شوكولاتة تجربة بالبندق', '6220000000012', 3, 45),
  _item('ويفر تجربة فانيليا 12 قطعة عبوة عائلية توفير كبيرة جدا بالكريمة والكاكاو والبندق المحمص', '6220000000029', 2, 84.5),
  _item('لبان تجربة', '', 5, null),
];
final _long = [for (var i = 1; i <= 23; i++) _item('صنف تجربة رقم $i', '62200000002${10 + i}', 1, 30 + i)];

class _Server {
  _Server(this.items, {this.rejected = false});

  /// Receipt id → its items, or null when none were saved.
  final Map<String, List<Map<String, Object?>>?> items;
  final bool rejected;
  final asked = <Map<String, Object?>>[];
  bool down = false;
  bool old = false;
  num total = 500;
  Completer<void>? hold;

  Future<Object?> call(Map<String, Object?> payload) async {
    final id = payload['receiptId'];
    if (id != null && !old) {
      asked.add(payload);
      await hold?.future;
      if (down) throw StateError('no network');
      return {'items': items[id]};
    }
    if (id != null) asked.add(payload);
    var i = 0;
    return {
      'receipts': [
        for (final id in items.keys)
          {
            'id': id,
            'campaignId': 'ev',
            'companySlug': 'acme',
            'receipt_number': 'N-$id',
            'timestamp': DateTime.now().subtract(Duration(seconds: ++i)).toUtc().toIso8601String(),
            'branch_detected': 'سموحة',
            'branch_id': 'b1',
            'status': rejected ? 'rejected' : 'accepted',
            'is_valid': !rejected,
            'target_company_total': total,
            if (rejected) 'unfulfilled_conditions': ['المبلغ أقل من الحد الأدنى'],
            'same_session': false,
          },
      ],
      'hasMore': false,
    };
  }
}

Future<void> _open(
  WidgetTester t,
  _Server server, {
  bool app = true,
  String lang = 'ar',
  Size size = const Size(390, 1400),
  double text = 1,
  FakeFirebaseFirestore? db,
}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  final event = EventModel(
    id: 'ev',
    eventName: 'مهرجان',
    targetCompany: 'شركة',
    companySlug: 'acme',
    minimumSpend: 100,
    branchIds: const ['b1', 'b2'],
    branchNames: const ['سموحة', 'ميامي'],
  );
  await RepBranchStore()
      .save(const PortalBranchOption(id: 'b1', name: 'سموحة'), RepBranchStore.indexFor([event]), [event]);
  final log = PromoterInvoicesDialog(event: event);
  await t.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: [
      firestoreProvider.overrideWithValue(db ?? FakeFirebaseFirestore()),
      firebaseAuthProvider
          .overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'rep', isAnonymous: true))),
      isAdminProvider.overrideWithValue(false),
      localeProvider.overrideWith((ref) => Locale(lang)),
      branchReceiptsCallProvider.overrideWithValue(server.call),
    ],
    child: app
        ? RepApp(home: log)
        : MaterialApp(home: Directionality(textDirection: TextDirection.rtl, child: Scaffold(body: log))),
  ));
  await _run(t);
}

Future<void> _run(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _press(WidgetTester t, String text) async {
  await t.tap(find.text(text));
  await _run(t);
}

/// Text without the marks that keep numbers left to right.
Finder _says(String text) => find.byWidgetPredicate((w) =>
    w is Text && (w.data ?? '').replaceAll(RegExp('[\u2066-\u2069]'), '') == text);

double _cardHeight(WidgetTester t, String number) =>
    t.getSize(find.ancestor(of: find.text(number), matching: find.byType(kit.Card)).first).height;

void main() {
  setUpAll(loadCairo);

  testWidgets('nothing is asked for before the press; the press shows name, barcode, quantity, price and total',
      (t) async {
    final server = _Server({'a': _short, 'b': _long});
    await _open(t, server);
    expect(server.asked, isEmpty);
    expect(find.text('نسخ الرقم'), findsNothing);
    expect(_cardHeight(t, 'N-a'), lessThan(125));

    await _press(t, 'N-a');
    expect(server.asked, [
      {'campaignId': 'ev', 'branchName': 'سموحة', 'receiptId': 'a'},
    ]);
    for (final text in [
      '3 أصناف', 'الإجمالي', 'شوكولاتة تجربة بالبندق', '6220000000012', '3 × 45', '135', //
      '2 × 84.50', '169', 'من غير باركود', 'من غير سعر', 'الكمية 5', 'نسخ الرقم',
    ]) {
      expect(_says(text), findsOneWidget, reason: text);
    }
    expect(find.text('الصورة'), findsNothing);
  });

  testWidgets('closing and opening again, or pressing twice, asks once', (t) async {
    final server = _Server({'a': _short})..hold = Completer<void>();
    await _open(t, server);
    await _press(t, 'N-a');
    expect(find.byType(kit.CircularProgressIndicator), findsOneWidget);
    await _press(t, 'N-a');
    await _press(t, 'N-a');
    server.hold!.complete();
    await _run(t);
    expect(_says('3 أصناف'), findsOneWidget);
    await _press(t, 'N-a');
    expect(_says('3 أصناف'), findsNothing);
    await _press(t, 'N-a');
    expect(_says('3 أصناف'), findsOneWidget);
    expect(server.asked, hasLength(1));
  });

  testWidgets('the refresh leaves an open card alone, and asks again when the receipt was recounted', (t) async {
    final server = _Server({'a': _short});
    await _open(t, server);
    await _press(t, 'N-a');
    await t.pump(const Duration(seconds: 61));
    await _run(t);
    expect(server.asked, hasLength(1));
    server.total = 900;
    await t.pump(const Duration(seconds: 61));
    await _run(t);
    expect(server.asked, hasLength(2));
    expect(_says('3 أصناف'), findsOneWidget);
  });

  testWidgets('a long receipt starts with 5 items and a button for the rest', (t) async {
    await _open(t, _Server({'a': _long}), size: const Size(390, 2400));
    await _press(t, 'N-a');
    expect(_says('23 صنف'), findsOneWidget);
    expect(_says('صنف تجربة رقم 5'), findsOneWidget);
    expect(_says('صنف تجربة رقم 6'), findsNothing);
    expect(_cardHeight(t, 'N-a'), lessThan(500));
    await _press(t, 'الباقي 18');
    expect(_says('صنف تجربة رقم 23'), findsOneWidget);
    expect(find.textContaining('الباقي'), findsNothing);
  });

  testWidgets('6 items are all shown', (t) async {
    await _open(t, _Server({'a': _long.sublist(0, 6)}));
    await _press(t, 'N-a');
    expect(_says('صنف تجربة رقم 6'), findsOneWidget);
    expect(find.textContaining('الباقي'), findsNothing);
  });

  testWidgets('a refused receipt keeps its reason above the items', (t) async {
    await _open(t, _Server({'a': _short}, rejected: true));
    await _press(t, 'N-a');
    expect(
      t.getTopLeft(find.text('سبب الرفض')).dy,
      lessThan(t.getTopLeft(_says('3 أصناف')).dy),
    );
  });

  testWidgets('a failure says so and is tried again; it is never «no items»', (t) async {
    final server = _Server({'a': _short})..down = true;
    await _open(t, server);
    await _press(t, 'N-a');
    expect(find.text('الأصناف ما اتحمّلتش'), findsOneWidget);
    expect(find.text('مفيش أصناف من الحملة'), findsNothing);
    server.down = false;
    await _press(t, 'حاول تاني');
    expect(_says('3 أصناف'), findsOneWidget);
  });

  testWidgets('a server from before this change is a failure too', (t) async {
    await _open(t, _Server({'a': _short})..old = true);
    await _press(t, 'N-a');
    expect(find.text('الأصناف ما اتحمّلتش'), findsOneWidget);
  });

  testWidgets('no campaign items, and items never saved, are told apart', (t) async {
    await _open(t, _Server({'a': const [], 'b': null}));
    await _press(t, 'N-a');
    expect(find.text('مفيش أصناف من الحملة'), findsOneWidget);
    await _press(t, 'N-b');
    expect(find.text('الأصناف مش محفوظة للفاتورة دي'), findsOneWidget);
  });

  testWidgets("a receipt sent from this phone keeps its photo button, and its own lines without a network", (t) async {
    final db = FakeFirebaseFirestore();
    await db.collection('receipts_transactions').doc('own').set({
      'campaignId': 'ev', 'companySlug': 'acme', 'submittedByUid': 'rep', 'receipt_number': 'N-own',
      'timestamp': Timestamp.now(), 'branch_detected': 'سموحة', 'branch_id': 'b1', 'status': 'accepted',
      'is_valid': true, 'target_company_total': 90, 'image_url': 'https://example.com/r.jpg',
      'extracted_products': [
        {'name': 'صنف الحملة', 'barcode': '62211', 'quantity': 2, 'price': 45, 'isTargetCompany': true},
        {'name': 'صنف برّه', 'barcode': '62212', 'quantity': 1, 'price': 10, 'isTargetCompany': false},
      ],
    });
    await _open(t, _Server({})..down = true, db: db);
    await _press(t, 'N-own');
    expect(_says('صنف الحملة'), findsOneWidget);
    expect(_says('2 × 45'), findsOneWidget);
    expect(_says('صنف برّه'), findsNothing);
    expect(find.text('الصورة'), findsOneWidget);
  });

  for (final lang in ['ar', 'en', 'hi']) {
    testWidgets('fits a 360 wide phone with large text ($lang)', (t) async {
      await _open(t, _Server({'a': _short, 'b': _long}), lang: lang, size: const Size(360, 3600), text: 1.3);
      await _press(t, 'N-a');
      await _press(t, 'N-b');
      expect(t.takeException(), isNull);
      if (lang == 'ar') return;
      // The names are the receipt's own; every other text is in the app's language.
      final texts = find.descendant(of: find.byType(ReceiptItemsView), matching: find.byType(Text));
      for (final w in t.widgetList<Text>(texts)) {
        final s = w.data ?? '';
        if (s.contains('تجربة')) continue;
        expect(RegExp('[\u0600-\u06FF]').hasMatch(s), isFalse, reason: s);
      }
    });
  }

  testWidgets('the web link keeps its card and asks for nothing', (t) async {
    final server = _Server({'a': _short});
    await _open(t, server, app: false, size: const Size(900, 1400));
    expect(find.text('نسخ الرقم'), findsOneWidget);
    await _press(t, 'N-a');
    expect(server.asked, isEmpty);
    expect(find.byType(ReceiptItemsView), findsNothing);
    expect(find.byIcon(Icons.expand_more_rounded), findsNothing);
  });

  test('an item without a usable price has none, and a missing quantity is one', () {
    final item = ReceiptItem.fromMap({'name': ' صنف ', 'price': 0, 'quantity': null})!;
    expect((item.name, item.price, item.total, item.quantity), ('صنف', null, null, 1));
    expect(ReceiptItem.fromMap('x'), isNull);
  });
}
