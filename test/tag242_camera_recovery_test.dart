// TAG-242: a photo taken while Android closed the app comes back once, to the
// page that asked for it, for 15 minutes.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/camera_recovery.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry_store.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/leave_scan_question.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_home_page.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

final _photo = XFile(
  (File('${Directory.systemTemp.createTempSync('tag242').path}/lost.png')
        ..writeAsBytesSync(base64Decode(_png)))
      .path,
);
LostDataResponse _lost() =>
    LostDataResponse(file: _photo, files: [_photo], type: RetrieveType.image);

class _Picker extends ImagePickerPlatform {
  _Picker(this.pick);
  final Future<XFile?> Function() pick;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) => pick();
}

Future<bool> _marked() async =>
    (await SharedPreferences.getInstance()).containsKey(CameraRecovery.key);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// File reads finish outside the test's own clock.
Future<void> _realIo(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _openApp(WidgetTester t, CameraRecovery recovery) async {
  t.view.physicalSize = const Size(360, 780);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final fs = FakeFirebaseFirestore();
  await fs.collection('events').doc('Ev1').set({
    'eventName': 'Campaign',
    'targetCompany': 'acme',
    'companySlug': 'acme',
    'isActive': true,
    'isPromoterActive': true,
    'gameType': 'directGift',
    'allocatedPrizes': <dynamic>[],
  });
  await RepEntryStore().save(const RepEntry(slug: 'acme'));
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(fs),
        firebaseAuthProvider.overrideWithValue(
          MockFirebaseAuth(
            signedIn: true,
            mockUser: MockUser(isAnonymous: true, uid: 'rep-anon'),
          ),
        ),
        cameraRecoveryProvider.overrideWithValue(recovery),
      ],
      child: const RepApp(home: RepHomePage(allowLink: true)),
    ),
  );
  await _settle(t);
}

int _photos(WidgetTester t) => t
    .widget<RepReceiptCaptureView>(find.byType(RepReceiptCaptureView))
    .partCount;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  /// Opens the camera for `acme`, then a new start [later] finds [lost].
  Future<CameraRecovery> restart({
    LostDataResponse? lost,
    bool append = false,
    Duration later = const Duration(minutes: 1),
    void Function()? onRetrieve,
  }) async {
    final at = DateTime.utc(2026, 12, 29, 12);
    await CameraRecovery(
      retrieve: () async => LostDataResponse.empty(),
      now: () => at,
    ).opening(slug: 'acme', append: append);
    return CameraRecovery(
      retrieve: () async {
        onRetrieve?.call();
        return lost ?? _lost();
      },
      now: () => at.add(later),
    )..start();
  }

  test('the same page gets the photo, once', () async {
    final r = await restart();
    final shot = await r.take(slug: 'ACME ');
    expect(shot!.kind, RecoveredShotKind.photo);
    expect(shot.file, same(_photo));
    expect(await r.take(slug: 'acme'), isNull);
    expect(await _marked(), isFalse);
  });

  test('another company or campaign does not get it', () async {
    final r = await restart();
    expect(await r.take(slug: 'other'), isNull);
    expect(await r.take(slug: 'acme', eventId: 'Ev2'), isNull);
    expect(await r.take(slug: 'acme'), isNotNull);
  });

  test('older than 15 minutes, or from the future, is dropped', () async {
    for (final later in [
      const Duration(minutes: 15, seconds: 1),
      const Duration(minutes: -1),
    ]) {
      expect(await (await restart(later: later)).take(slug: 'acme'), isNull);
    }
    final edge = await restart(later: const Duration(minutes: 15));
    expect(await edge.take(slug: 'acme'), isNotNull);
  });

  test('an extra part is not used alone', () async {
    final shot = await (await restart(append: true)).take(slug: 'acme');
    expect(shot!.kind, RecoveredShotKind.partOnly);
    expect(shot.file, isNull);
  });

  test('a picker error is reported', () async {
    final r = await restart(
      lost: LostDataResponse(exception: PlatformException(code: 'x')),
    );
    expect((await r.take(slug: 'acme'))!.kind, RecoveredShotKind.failed);
  });

  test('nothing was open: the picker is still emptied, once', () async {
    var asked = 0;
    final r = CameraRecovery(
      retrieve: () async {
        asked++;
        return _lost();
      },
    );
    r
      ..start()
      ..start();
    expect(await r.take(slug: 'acme'), isNull);
    expect(asked, 1);
  });

  testWidgets('the photo is on the rep page after a restart', (t) async {
    await _openApp(t, await restart());
    await _realIo(t);
    expect(_photos(t), 1);
  });

  // TAG-243
  testWidgets('back during a scan asks, and the scan goes on', (t) async {
    final app = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        app.add(call.method);
        return null;
      },
    );
    await _openApp(t, await restart());
    await _realIo(t);
    final view = t.widget<RepReceiptCaptureView>(
      find.byType(RepReceiptCaptureView),
    );
    view.nameController.text = 'Ali';
    view.phoneController.text = '01000000000';
    view.onFieldsChanged();
    await t.pump();
    t
        .widget<RepReceiptCaptureView>(find.byType(RepReceiptCaptureView))
        .onScan();
    await t.pump();
    final question = find.byType(LeaveScanQuestion);
    expect(question, findsNothing);
    await t.binding.handlePopRoute();
    await t.pump();
    expect(question, findsOneWidget);
    expect(app, isNot(contains('SystemNavigator.pop')));
    t.widget<LeaveScanQuestion>(question).onStay();
    await t.pump();
    expect(question, findsNothing);
    await t.binding.handlePopRoute();
    await t.pump();
    t.widget<LeaveScanQuestion>(question).onLeave();
    await t.pump();
    expect(app, contains('SystemNavigator.pop'));
    // The scan ends (here with an error) and the question is gone. It reads the
    // photo in real time, so on a busy machine it may start its waits late.
    final ended = find.byType(ReceiptIssueDialog);
    for (var i = 0; i < 100 && ended.evaluate().isEmpty; i++) {
      await _realIo(t);
      await t.pump(const Duration(minutes: 3));
    }
    expect(ended, findsOneWidget);
    expect(question, findsNothing);
  });

  testWidgets('a lost photo that is gone from the phone says so', (t) async {
    final gone = XFile('/nowhere/lost.png');
    final r = await restart(
      lost: LostDataResponse(file: gone, type: RetrieveType.image),
    );
    await _openApp(t, r);
    await _realIo(t);
    expect(_photos(t), 0);
    expect(find.textContaining('مقدرناش نفتح الكاميرا'), findsOneWidget);
  });

  testWidgets('a lost extra part asks for the whole receipt again', (t) async {
    final r = await restart(append: true);
    await _openApp(t, r);
    expect(find.textContaining('صوّر الفاتورة من الأول'), findsOneWidget);
    expect(_photos(t), 0);
  });

  testWidgets('a photo, a cancel and an error all clear the mark', (t) async {
    final old = ImagePickerPlatform.instance;
    addTearDown(() => ImagePickerPlatform.instance = old);
    final r = CameraRecovery(retrieve: () async => LostDataResponse.empty())
      ..start();
    await _openApp(t, r);
    var openWhenAsked = false;
    for (final (pick, photos) in <(Future<XFile?> Function(), int)>[
      (() async => null, 0),
      (() async => throw PlatformException(code: 'no_camera'), 0),
      (() async => _photo, 1),
    ]) {
      openWhenAsked = false;
      ImagePickerPlatform.instance = _Picker(() async {
        openWhenAsked = await _marked();
        return pick();
      });
      t
          .widget<RepReceiptCaptureView>(find.byType(RepReceiptCaptureView))
          .onCamera();
      await _realIo(t);
      expect(openWhenAsked, isTrue);
      expect(await _marked(), isFalse);
      expect(_photos(t), photos);
    }
  });

  test('the web page never asks the picker for a lost photo', () {
    expect(ProviderContainer().read(cameraRecoveryProvider), isNull);
    expect(
      File('lib/main.dart').readAsStringSync(),
      isNot(contains('camera_recovery')),
    );
  });
}
