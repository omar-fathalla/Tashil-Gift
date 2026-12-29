import 'package:al_mraay/core/services/receipt_deletion.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore db;
  late List<String> files;
  late List<Map<String, Object?>> calls;

  CollectionReference<Map<String, dynamic>> receipts() =>
      db.collection('receipts_transactions');

  setUp(() async {
    db = FakeFirebaseFirestore();
    files = [];
    calls = [];
    await receipts().doc('R').set({
      'storage_paths': ['r1.jpg', 'shared.jpg'],
      'event_id': 'E',
      'claimed_gifts': [
        {'giftId': 'cup', 'quantity': 1},
      ],
    });
    await receipts().doc('other').set({'storage_path': 'shared.jpg'});
    await receipts().doc('refused').set({
      'superseded_by': 'R',
      'superseded_at': 1,
    });
    await receipts().doc('R').collection('pending_photos').doc('p').set({
      'part': 1,
    });
    await db.collection('events').doc('E').set({
      'allocatedPrizes': [
        {'giftId': 'cup', 'allocatedQuantity': 10, 'remainingQuantity': 5},
      ],
    });
  });

  Future<void> run(
    ReceiptDeleteCaller server, {
    bool withoutReturn = false,
    void Function()? onDeleted,
  }) =>
      ReceiptDeletion((data) {
        calls.add(data);
        return server(data);
      }).run(
        firestore: db,
        deleteFile: (path) async => files.add(path),
        docId: 'R',
        withoutReturn: withoutReturn,
        onDeleted: onDeleted,
      );

  Future<Object?> serverDeletes(Map<String, Object?> _) async {
    await receipts().doc('R').delete();
    return {'ok': true, 'deleted': true};
  }

  Future<int> stock() async =>
      ((await db.collection('events').doc('E').get()).data()!['allocatedPrizes']
                  as List)
              .first['remainingQuantity']
          as int;

  test(
    'the page never writes the stock; it cleans up after the server',
    () async {
      var dropped = 0;
      await run(serverDeletes, onDeleted: () => dropped++);
      expect(calls, [
        {'receiptId': 'R'},
      ]);
      expect(await stock(), 5);
      expect(files, ['r1.jpg']);
      expect((await receipts().doc('refused').get()).data(), isEmpty);
      expect(
        (await receipts().doc('R').collection('pending_photos').get()).docs,
        isEmpty,
      );
      expect(dropped, 1);
    },
  );

  test(
    'the server did not delete it: the receipt, its photos and its hidden attempt stay',
    () async {
      for (final code in ['unavailable', 'not-found', 'permission-denied']) {
        var dropped = false;
        await expectLater(
          run(
            (_) async =>
                throw FirebaseFunctionsException(code: code, message: ''),
            onDeleted: () => dropped = true,
          ),
          throwsA(isA<FirebaseFunctionsException>()),
        );
        expect((await receipts().doc('R').get()).exists, isTrue);
        expect(
          (await receipts().doc('refused').get()).data()!['superseded_by'],
          'R',
        );
        expect(
          (await receipts().doc('R').collection('pending_photos').get()).docs,
          hasLength(1),
        );
        expect(files, isEmpty);
        expect(dropped, isFalse);
      }
    },
  );

  test(
    'a gift with no stock row is reported by name, and goes through once agreed',
    () async {
      await expectLater(
        run(
          (_) async => throw FirebaseFunctionsException(
            code: 'failed-precondition',
            message: '',
            details: {
              'reason': 'stock_row_missing',
              'gifts': ['شنطة'],
            },
          ),
        ),
        throwsA(
          isA<ReceiptStockRowMissing>().having((e) => e.gifts, 'gifts', [
            'شنطة',
          ]),
        ),
      );
      expect(files, isEmpty);
      await run(serverDeletes, withoutReturn: true);
      expect(calls.last, {'receiptId': 'R', 'withoutReturn': true});
      expect(files, ['r1.jpg']);
    },
  );
}
