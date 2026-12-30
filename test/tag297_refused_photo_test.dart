// TAG-297: a receipt refused on the phone keeps the photo that was read, not
// the bigger camera file it was made from.
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/camera_recovery.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reads every receipt as handwritten, and keeps the photos it was given.
class _Reader extends Fake implements AiReceiptService {
  final read = <Uint8List>[];

  @override
  dynamic noSuchMethod(Invocation call) {
    if (call.memberName != #analyzeReceiptImage) return super.noSuchMethod(call);
    read
      ..add(call.positionalArguments.first as Uint8List)
      ..addAll(call.namedArguments[#additionalImagesBytes] as List<Uint8List>);
    return Future.value(
      AiReceiptAnalysisResult(
        isValid: false,
        receiptNumber: '145/1/243/301226',
        targetCompanyTotal: 0,
        isHandwritten: true,
        message: 'handwritten',
        unfulfilledConditions: const ['handwritten'],
      ),
    );
  }
}

class _Storage extends Fake implements FirebaseStorage {
  _Storage({this.fails = false});
  final bool fails;
  final sent = <String, Uint8List>{};
  @override
  Reference ref([String? path]) => _Ref(this, path ?? '');
}

class _Ref extends Fake implements Reference {
  _Ref(this.owner, this.path);
  final _Storage owner;
  final String path;
  @override
  Reference child(String child) => _Ref(owner, child);
  @override
  UploadTask putData(Uint8List data, [SettableMetadata? metadata]) {
    owner.sent[path] = data;
    return _Task(owner.fails);
  }

  @override
  UploadTask putFile(File file, [SettableMetadata? metadata]) =>
      putData(file.readAsBytesSync(), metadata);
  @override
  Future<String> getDownloadURL() async => 'https://x/$path';
}

class _Task extends Fake implements UploadTask {
  _Task(this.fails);
  final bool fails;
  @override
  Future<TaskSnapshot> timeout(
    Duration limit, {
    FutureOr<TaskSnapshot> Function()? onTimeout,
  }) async => fails ? throw TimeoutException('put') : _Snapshot();
  @override
  Future<bool> cancel() async => true;
}

class _Snapshot extends Fake implements TaskSnapshot {}

class _Camera extends ImagePickerPlatform {
  _Camera(this.shots);
  final List<XFile> shots;
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => shots.removeAt(0);
}

/// A landscape camera file, bigger than the scan size.
Uint8List _shot(int seed) {
  final random = Random(seed);
  final photo = img.Image(width: 2048, height: 1536);
  for (final p in photo) {
    final v = 150 + random.nextInt(100);
    p.setRgb(v, v, v);
  }
  return img.encodeJpg(photo, quality: 88);
}

void main() {
  late Directory dir;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('tag297');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> settle(WidgetTester t, bool Function() until) async {
    for (var i = 0; i < 1000 && !until(); i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(until(), isTrue);
  }

  /// Photographs [parts] photos, scans, and gives back the saved receipt.
  Future<Map<String, dynamic>> refuse(
    WidgetTester t, {
    required int parts,
    required _Reader reader,
    required _Storage storage,
    required FakeFirebaseFirestore fs,
    required List<Uint8List> shots,
  }) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    shots.addAll([for (var i = 0; i < parts; i++) _shot(i)]);
    ImagePickerPlatform.instance = _Camera([
      for (final (i, bytes) in shots.indexed)
        XFile((File('${dir.path}/shot$i.jpg')..writeAsBytesSync(bytes)).path),
    ]);
    final event = EventModel(
      id: 'acme-1',
      eventName: 'عرض',
      welcomeTitle: '',
      welcomeMessage: '',
      targetCompany: 'Acme',
      companySlug: 'acme',
      companyLogoUrl: '',
      minimumSpend: 100,
      termsAndConditions: '',
      gameType: 'wheel',
      branchIds: const ['b1'],
      promotionalRules: [
        PromotionalRuleItem.fromMap(const {
          'id': 'r1',
          'conditionType': 'by_spend',
          'minSpend': 100,
          'selectedProductNames': ['شاي'],
          'selectedBarcodes': ['6223000470015'],
          'matchBrandWords': false,
        }),
      ],
      createdAt: DateTime(2026, 12, 1),
    );
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(fs),
          firebaseStorageProvider.overrideWithValue(storage),
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(isAnonymous: true, uid: 'rep-anon'),
            ),
          ),
          aiReceiptServiceProvider.overrideWithValue(reader),
          cameraRecoveryProvider.overrideWithValue(null),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: const [
            WesternDigitsMaterialLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: ClientReceiptUploadScreen(event: event),
        ),
      ),
    );
    RepReceiptCaptureView view() =>
        t.widget<RepReceiptCaptureView>(find.byType(RepReceiptCaptureView));
    await settle(t, () => find.byType(RepReceiptCaptureView).evaluate().isNotEmpty);
    view().onCamera();
    await settle(t, () => view().partCount == 1);
    for (var part = 2; part <= parts; part++) {
      view().onAddPart!(t.element(find.byType(RepReceiptCaptureView)));
      final camera = find.text(AppStrings('ar').captureNextPartCamera);
      await settle(t, () => camera.evaluate().isNotEmpty);
      await t.pump(const Duration(seconds: 1));
      await t.tap(camera);
      await settle(t, () => view().partCount == part);
    }
    view().nameController.text = 'منى';
    view().phoneController.text = '01000000482';
    view().onFieldsChanged();
    await t.pump();
    view().onScan();
    final receipts = <Map<String, dynamic>>[];
    fs.collection('receipts_transactions').snapshots().listen(
      (s) => receipts
        ..clear()
        ..addAll(s.docs.map((d) => {...d.data(), 'id': d.id})),
    );
    await settle(t, () => receipts.isNotEmpty);
    return receipts.single;
  }

  for (final parts in [1, 2]) {
    testWidgets('$parts photo(s): the refused receipt keeps the bytes that were read', (t) async {
      final reader = _Reader();
      final storage = _Storage();
      final shots = <Uint8List>[];
      final receipt = await refuse(
        t,
        parts: parts,
        reader: reader,
        storage: storage,
        fs: FakeFirebaseFirestore(),
        shots: shots,
      );
      expect(receipt['status'], 'rejected');
      expect(receipt['parts_count'], parts);
      expect(reader.read, hasLength(parts));
      expect(storage.sent, hasLength(parts));
      final paths = [
        ...?(receipt['storage_paths'] as List?)?.cast<String>(),
        if (parts == 1) receipt['storage_path'] as String,
      ];
      for (var i = 0; i < parts; i++) {
        final kept = storage.sent[paths[i]]!;
        expect(kept, orderedEquals(reader.read[i]));
        expect(kept.length, lessThan(shots[i].length));
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 40));
    });
  }

  testWidgets('the upload fails: the same bytes wait beside the receipt', (t) async {
    final reader = _Reader();
    final fs = FakeFirebaseFirestore();
    final receipt = await refuse(
      t,
      parts: 1,
      reader: reader,
      storage: _Storage(fails: true),
      fs: fs,
      shots: [],
    );
    expect(receipt['status'], 'rejected');
    final upload = receipt['photo_upload'] as Map;
    expect(upload['pending'], isTrue);
    expect(((upload['failures'] as List).single as Map)['bytes'], reader.read.single.length);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 40));
  });
}
