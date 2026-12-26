import 'dart:convert';

import 'package:al_mraay/core/utils/receipt_image_download.dart';
import 'package:al_mraay/core/utils/receipt_image_storage.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _link =
    'https://firebasestorage.googleapis.com/v0/b/bucket/o/receipts%2F2027%2Fev%2F1_2_263.jpg?alt=media&token=t';

String _path(String uploadId, {int part = 1, int total = 1}) =>
    ReceiptImageStorage.path(
      companySlug: '2027',
      folder: 'ev',
      cleanReceiptNumber: '1_2_263',
      uploadId: uploadId,
      part: part,
      totalParts: total,
    );

void main() {
  group('file names', () {
    test('two attempts of one paper in the same millisecond differ', () {
      final now = DateTime(2026, 12, 26, 10);
      final a = _path(ReceiptImageStorage.newUploadId(now));
      final b = _path(ReceiptImageStorage.newUploadId(now));
      expect(a, isNot(b));
      expect(a, startsWith('receipts/2027/ev/1_2_263_u'));
      expect(a, endsWith('.jpg'));
    });

    test('the parts of one attempt share its id', () {
      expect(
        [for (var p = 1; p <= 2; p++) _path('9_x', part: p, total: 2)],
        [
          'receipts/2027/ev/1_2_263_u9_x_part1.jpg',
          'receipts/2027/ev/1_2_263_u9_x_part2.jpg',
        ],
      );
    });
  });

  group('files a deleted receipt takes with it', () {
    test('every part counts, and an old document falls back to its link', () {
      expect(
        ReceiptImageStorage.pathsOf({
          'storage_path': 'a_part1.jpg',
          'storage_paths': ['a_part1.jpg', 'a_part2.jpg'],
        }),
        {'a_part1.jpg', 'a_part2.jpg'},
      );
      expect(ReceiptImageStorage.pathsOf({'image_url': _link}), {
        'receipts/2027/ev/1_2_263.jpg',
      });
      expect(
        ReceiptImageStorage.pathsOf({'image_url': 'data:image/jpeg;base64,AA'}),
        isEmpty,
      );
    });

    test('a file another receipt uses stays', () async {
      final db = FakeFirebaseFirestore();
      final receipts = db.collection('receipts_transactions');
      await receipts.doc('accepted').set({'storage_path': 'shared.jpg'});
      await receipts.doc('parts').set({
        'storage_path': 'p1.jpg',
        'storage_paths': ['p1.jpg', 'p2.jpg'],
      });
      expect(
        await ReceiptImageStorage.unusedPaths(db, [
          'shared.jpg',
          'p2.jpg',
          'mine.jpg',
        ], deletedDocId: 'refused'),
        ['mine.jpg'],
      );
    });

    test('the deleted receipt itself does not keep its file', () async {
      final db = FakeFirebaseFirestore();
      await db.collection('receipts_transactions').doc('refused').set({
        'storage_path': 'mine.jpg',
      });
      expect(
        await ReceiptImageStorage.unusedPaths(db, [
          'mine.jpg',
        ], deletedDocId: 'refused'),
        ['mine.jpg'],
      );
    });

    test('a failed check keeps the file', () async {
      expect(
        await ReceiptImageStorage.keepUnused(
          ['a.jpg', 'b.jpg'],
          (path) async => path == 'a.jpg' ? throw StateError('offline') : false,
        ),
        ['b.jpg'],
      );
    });
  });

  group('download', () {
    Future<ReceiptImageFetch> fetch(int code, {String type = 'image/jpeg'}) =>
        fetchReceiptImage(
          _link,
          client: MockClient(
            (_) async =>
                http.Response.bytes([1, 2], code, headers: {'content-type': type}),
          ),
        );

    test('200 gives the bytes and the type', () async {
      final image = await fetch(200, type: 'image/png');
      expect(image.status, ReceiptImageStatus.ok);
      expect(image.bytes, [1, 2]);
      expect(image.mimeType, 'image/png');
    });

    test('403 and 404 mean the file is gone, 500 does not', () async {
      expect((await fetch(403)).status, ReceiptImageStatus.missing);
      expect((await fetch(404)).status, ReceiptImageStatus.missing);
      expect((await fetch(500)).status, ReceiptImageStatus.unavailable);
    });

    test('no network is not a missing file', () async {
      final image = await fetchReceiptImage(
        _link,
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      expect(image.status, ReceiptImageStatus.unavailable);
    });

    test('an embedded image needs no request', () async {
      final image = await fetchReceiptImage(
        'data:image/webp;base64,${base64Encode([7])}',
        client: MockClient((_) async => fail('no request expected')),
      );
      expect(image.bytes, [7]);
      expect(image.extension, 'webp');
    });

    testWidgets('a missing file shows a message', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (c) {
                context = c;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      final status = await downloadReceiptImage(
        context,
        url: _link,
        receiptNumber: '1/2/263',
        isAr: true,
        client: MockClient((_) async => http.Response('{}', 403)),
      );
      await tester.pump();
      expect(status, ReceiptImageStatus.missing);
      expect(find.text('صورة الفاتورة مش موجودة على السيرفر'), findsOneWidget);
    });
  });
}
