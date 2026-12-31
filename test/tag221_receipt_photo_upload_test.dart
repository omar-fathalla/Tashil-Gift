import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:al_mraay/core/update/app_update_checker.dart' show UpdatePromptGuard;
import 'package:al_mraay/core/utils/receipt_photo_upload.dart';
import 'package:al_mraay/core/widgets/interactive_receipt_viewer_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Storage extends Fake implements FirebaseStorage {
  _Storage(this.outcomes, {this.urlFails = const {}});

  /// By path: the upload's result.
  final Map<String, Future<void> Function()> outcomes;
  final Set<String> urlFails;
  final cancelled = <String>[];

  @override
  Reference ref([String? path]) => _Ref(this, '');
}

class _Ref extends Fake implements Reference {
  _Ref(this.owner, this.path);
  final _Storage owner;
  final String path;

  @override
  Reference child(String child) => _Ref(owner, child);
  @override
  UploadTask putData(Uint8List data, [SettableMetadata? metadata]) =>
      _Task(owner, path, (owner.outcomes[path] ?? () async {})());
  @override
  Future<String> getDownloadURL() async =>
      owner.urlFails.contains(path) ? throw _error('unknown') : 'https://x/$path';
}

class _Task extends Fake implements UploadTask {
  _Task(this.owner, this.path, Future<void> done)
    : _done = done.then((_) => _Snapshot());
  final _Storage owner;
  final String path;
  final Future<TaskSnapshot> _done;

  @override
  Future<TaskSnapshot> timeout(Duration limit, {FutureOr<TaskSnapshot> Function()? onTimeout}) =>
      _done.timeout(limit, onTimeout: onTimeout);
  @override
  Future<bool> cancel() async {
    owner.cancelled.add(path);
    return true;
  }
}

class _Snapshot extends Fake implements TaskSnapshot {}

FirebaseException _error(String code) =>
    FirebaseException(plugin: 'firebase_storage', code: code);

Uint8List _photo(int size, [int seed = 0]) =>
    Uint8List.fromList(List.generate(size, (i) => (i * 7 + seed) % 256));

Future<ReceiptPhotoUpload> _upload(_Storage storage, List<Uint8List> photos) =>
    ReceiptPhotoUpload.run(
      storage: storage,
      uploadId: 'u1',
      photos: photos,
      pathOf: (part) => 'p$part',
      metadataOf: (_) => SettableMetadata(contentType: 'image/jpeg'),
      putTimeout: const Duration(milliseconds: 40),
    );

void main() {
  group('upload', () {
    test('a good upload writes the same fields as before, nothing pending', () async {
      final one = await _upload(_Storage({}), [_photo(10)]);
      expect(one.receiptFields, {'image_url': 'https://x/p1', 'storage_path': 'p1'});
      expect(one.pendingDocs, isEmpty);

      final two = await _upload(_Storage({}), [_photo(10), _photo(10)]);
      expect(two.receiptFields, {
        'image_url': 'https://x/p1',
        'storage_path': 'p1',
        'image_urls': ['https://x/p1', 'https://x/p2'],
        'storage_paths': ['p1', 'p2'],
      });
    });

    test('links keep the order of the photos, not of the uploads', () async {
      final storage = _Storage({
        'p1': () => Future.delayed(const Duration(milliseconds: 20)),
      });
      final r = await _upload(storage, [_photo(5), _photo(5)]);
      expect(r.urls, ['https://x/p1', 'https://x/p2']);
    });

    test('a refused part and a stuck part wait for the server', () async {
      final storage = _Storage({
        'p1': () async => throw _error('unauthorized'),
        'p3': () => Completer<void>().future,
      }, urlFails: {'p4'});
      final r = await _upload(storage, [for (var i = 0; i < 4; i++) _photo(100, i)]);
      expect(r.receiptFields['image_url'], 'https://x/p2');
      expect(r.receiptFields['image_urls'], ['', 'https://x/p2', '', '']);
      final info = r.receiptFields['photo_upload'] as Map;
      expect([info['id'], info['pending'], info['parts'], info['total']], ['u1', true, [1, 3, 4], 4]);
      expect(
        [for (final f in info['failures'] as List) '${f['part']}/${f['stage']}/${f['code']}'],
        ['1/put/unauthorized', '3/put/timeout', '4/url/unknown'],
      );
      // Only the stuck one is stopped.
      expect(storage.cancelled, ['p3']);
    });
  });

  group('saving', () {
    test('the receipt never holds the photo, whatever its size', () async {
      final db = FakeFirebaseFirestore();
      final bytes = _photo(2000001);
      final r = await _upload(_Storage({'p1': () async => throw _error('unknown')}), [bytes]);
      final ref = db.collection('receipts_transactions').doc('R');
      await r.saveReceipt(ref, {'status': 'accepted', ...r.receiptFields});
      await pumpEventQueue(); // a large photo follows the receipt

      final saved = (await ref.get()).data()!;
      expect(saved.containsKey('image_url'), isFalse);
      expect(jsonEncode(saved).length, lessThan(1000));
      final docs = (await ref.collection('pending_photos').get()).docs;
      expect(docs.map((d) => d.id), unorderedEquals(['u1_p1_0', 'u1_p1_1', 'u1_p1_2']));
      for (final d in docs) {
        expect((d['bytes'] as Blob).bytes.length, lessThanOrEqualTo(900000));
      }
      expect(PendingReceiptPhotos.joinParts([for (final d in docs) d.data()]), {1: bytes});
    });

    // TAG-397: a small photo used to travel with the receipt and hold it.
    for (final size in [5, 100000, 500000]) {
      test('a receipt whose $size byte photo cannot be saved is still saved', () async {
        final db = FakeFirebaseFirestore(
          securityRules: '''
service cloud.firestore {
  match /databases/{database}/documents {
    match /receipts_transactions/{id} { allow read, write: if true; }
  }
}''',
        );
        final ref = db.collection('receipts_transactions').doc('R');
        final r = await _upload(_Storage({'p1': () async => throw _error('unknown')}), [_photo(size)]);
        Object? notSaved;
        await r.saveReceipt(ref, r.receiptFields, onPhotosNotSaved: (e) => notSaved = e);
        await pumpEventQueue();
        expect(notSaved, isNotNull);
        expect(UpdatePromptGuard.isBusy, isFalse);
        expect((await ref.get()).exists, isTrue);
      });
    }

    test('parts beyond one write are recorded as failed, not pending', () {
      FailedReceiptPhoto part(int n, int size) => FailedReceiptPhoto(
        part: n, bytes: Uint8List(size), stage: 'put', code: 'x', elapsed: Duration.zero,
      );
      final r = ReceiptPhotoUpload(
        uploadId: 'u1', urls: const ['', ''], paths: const ['a', 'b'],
        failed: [part(1, 5000000), part(2, 2000000)],
      );
      final info = r.receiptFields['photo_upload'] as Map;
      expect(info['parts'], [1]);
      expect(info['failures'], hasLength(2));
    });
  });

  group('reading', () {
    late FakeFirebaseFirestore db;
    late DocumentReference<Map<String, dynamic>> ref;
    setUp(() {
      db = FakeFirebaseFirestore();
      ref = db.collection('receipts_transactions').doc('R');
    });

    test('a waiting part is shown from its own document, in its place', () async {
      final r = await _upload(
        _Storage({'p2': () async => throw _error('unknown')}),
        [_photo(5), _photo(1000000), _photo(5)],
      );
      await r.saveReceipt(ref, r.receiptFields);
      await pumpEventQueue();
      final seen = await PendingReceiptPhotos.resolve(db, 'R', (await ref.get()).data()!);
      final urls = PendingReceiptPhotos.urlsOf(seen);
      expect([urls[0], urls[2]], ['https://x/p1', 'https://x/p3']);
      expect(base64Decode(urls[1].split(',').last), _photo(1000000));
    });

    test('a list read before the server moved the photo gets the new link', () async {
      final r = await _upload(_Storage({'p1': () async => throw _error('unknown')}), [_photo(5)]);
      final stale = {'receipt_number': '1', ...r.receiptFields};
      await ref.set({
        ...stale,
        'image_url': 'https://x/moved',
        'photo_upload': {'id': 'u1', 'pending': false},
      });
      final seen = await PendingReceiptPhotos.resolve(db, 'R', stale);
      expect(PendingReceiptPhotos.urlsOf(seen), ['https://x/moved']);
    });

    test('old receipts and half-saved photos are left as they are', () async {
      final old = {'image_url': 'data:image/jpeg;base64,AAAA'};
      expect(await PendingReceiptPhotos.resolve(db, 'R', old), same(old));

      final r = await _upload(_Storage({'p1': () async => throw _error('unknown')}), [_photo(1000000)]);
      await r.saveReceipt(ref, r.receiptFields);
      await pumpEventQueue();
      await ref.collection('pending_photos').doc('u1_p1_1').delete();
      final seen = await PendingReceiptPhotos.resolve(db, 'R', (await ref.get()).data()!);
      expect(PendingReceiptPhotos.urlsOf(seen), isEmpty);
    });

    test('deleting a receipt deletes its waiting photos', () async {
      final r = await _upload(_Storage({'p1': () async => throw _error('unknown')}), [_photo(5)]);
      await r.saveReceipt(ref, r.receiptFields);
      await pumpEventQueue();
      await PendingReceiptPhotos.deleteAll(db, 'R');
      expect((await ref.collection('pending_photos').get()).docs, isEmpty);
    });
  });

  testWidgets('the viewer waits for the photo, then shows it', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final urls = Completer<List<String>>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InteractiveReceiptViewerDialog(
            imageUrl: '',
            loadImageUrls: () => urls.future,
          ),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    urls.complete([
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(Image), findsOneWidget);
  });
}
