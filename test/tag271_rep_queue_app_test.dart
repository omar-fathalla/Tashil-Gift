// TAG-271: the whole offline trip in the rep app, on the real queue: no
// network, kept, sent, opened, and the game only with the customer there.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_mraay/core/design/bidi.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_sign_in_screen.dart';
import 'package:al_mraay/core/services/app_check_guard.dart';
import 'package:al_mraay/core/services/camera_recovery.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/server_receipt_scan.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/client_portal/domain/rep_access.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry_store.dart';
import 'package:al_mraay/features/client_portal/domain/rep_queue.dart';
import 'package:al_mraay/features/client_portal/domain/rep_saved_receipt.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_controller.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_item.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_lock.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_pages.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_store.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_strings.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:rep_queue_native/rep_queue_native.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);
const _s = RepQueueStrings('ar');

class _Cipher implements RepQueueCipher {
  Duration slow = Duration.zero;
  @override
  Future<Uint8List> seal(Uint8List plain) async {
    if (slow > Duration.zero) await Future<void>.delayed(slow);
    return Uint8List.fromList([for (final b in plain) b ^ 0x5a]);
  }

  @override
  Future<Uint8List> open(Uint8List sealed) => seal(sealed);
}

/// Reads the files at once, and gives the first answer only when told.
class _SlowFirstLoad extends RepQueueStore {
  _SlowFirstLoad(super.dir, super.cipher);
  final read = Completer<void>();
  final answer = Completer<void>();
  @override
  Future<List<RepQueueItem>> load() async {
    final items = await super.load();
    if (read.isCompleted) return items;
    read.complete();
    await answer.future;
    return items;
  }
}

class _Native extends RepQueueNative {
  _Native();
  bool online = true;
  @override
  Future<bool> isOnline() async => online;
  @override
  Future<int> freeBytes() async => 1 << 30;
}

class _Back implements RepQueueBack {
  final records = <String>[];
  bool on = true;
  String phone = '01000000482';
  @override
  Future<String?> uid() async => 'rep-anon';
  @override
  Future<bool> signIn() async => true;
  @override
  Future<void> uploadPhoto(RepQueueItem item, int part, Uint8List bytes) async {}
  @override
  Future<void> createRecord(RepQueueItem item) async => records.add('${item.id} ${item.phone}');
  @override
  Future<DateTime?> now() async => DateTime.now();
  @override
  Future<String?> customerPhone(String captureId) async => phone;
  @override
  Future<List<Uint8List>> photos(List<String> paths) async => [for (final _ in paths) _photo];
  @override
  Future<bool?> enabled() async => on;
}

class _Camera extends ImagePickerPlatform {
  int opened = 0;
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    opened++;
    return null;
  }
}

/// Files, isolates and the queue's own work run outside the test's clock, so
/// a slow machine needs more rounds: with [until], they go on until it is true
/// (the check that follows then says what is missing).
Future<void> _settle(WidgetTester t, [int rounds = 40, bool Function()? until]) async {
  for (var i = 0; i < rounds || (i < 1000 && !(until?.call() ?? true)); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await t.pump(const Duration(milliseconds: 60));
  }
}

bool Function() _shown(Finder what) => () => what.evaluate().isNotEmpty;

Map<String, dynamic> _event(String slug, {String gameType = 'wheel'}) => {
  'eventName': 'عرض $slug',
  'targetCompany': slug,
  'companySlug': slug,
  'isActive': true,
  'isPromoterActive': true,
  'gameType': gameType,
  'endDate': Timestamp.fromDate(DateTime.utc(2099, 1, 9, 10)),
  'prizes': ['كوب', 'شنطة'],
  'allocatedPrizes': <dynamic>[],
};

Map<String, dynamic> _receipt(String capture, {Map<String, dynamic> more = const {}}) => {
  'campaignId': 'acme-1',
  'companySlug': 'acme',
  'submittedByUid': 'rep-anon',
  'capture_id': capture,
  'status': 'accepted',
  'is_valid': true,
  'receipt_number': '145/1/243/291226',
  'target_company_total': 400,
  'total_value': 400,
  'extracted_products': <dynamic>[],
  'branch_detected': 'سموحة',
  'chances_earned': 2,
  ...more,
};

void main() {
  late Directory dir;
  late _Native native;
  late _Back back;
  late _Cipher cipher;
  late FakeFirebaseFirestore fs;
  late RepQueueController queue;
  late _Camera camera;
  var locks = 0;

  setUpAll(() async {
    final bytes = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final family in [
      'Cairo',
      for (final w in ['regular', '500', '600', '700', '800']) 'Cairo_$w',
    ]) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    final icons = File(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')
            ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
          .load();
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({RepQueueController.enabledKey: true});
    dir = Directory.systemTemp.createTempSync('rep_queue_app');
    native = _Native();
    back = _Back();
    camera = _Camera();
    ImagePickerPlatform.instance = camera;
    queue = RepQueueController(
      store: RepQueueStore(dir, cipher = _Cipher()),
      server: back,
      native: native,
      schedule: ({bool fresh = false}) async {},
      lock: RepQueueLock(name: 'app-test-${locks++}'),
    );
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> keepOnDisk(
    String id, {
    RepQueueStatus status = RepQueueStatus.arrived,
    String slug = 'acme',
    String name = 'أحمد',
    String hash = '',
    void Function(RepQueueItem)? change,
  }) async {
    final item = RepQueueItem(
      id: id,
      uid: 'rep-anon',
      slug: slug,
      campaignId: '$slug-1',
      campaignName: 'عرض $slug',
      auto: false,
      cutoffMs: DateTime.utc(2027, 1, 9, 22).millisecondsSinceEpoch,
      capturedAtMs: DateTime.utc(2026, 12, 29, 10).millisecondsSinceEpoch,
      sha256: ['$id$hash'],
      name: name,
      phone: '01000000482',
    );
    item.status = status;
    change?.call(item);
    await queue.store.add(item, [_photo]);
  }

  Future<void> openApp(
    WidgetTester t, {
    Map<String, Map<String, dynamic>> receipts = const {},
    String? codeOf,
  }) async {
    t.view.physicalSize = const Size(360, 780);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    fs = FakeFirebaseFirestore();
    await fs.collection('events').doc('acme-1').set(_event('acme'));
    await fs.collection('events').doc('zeta-1').set(_event('zeta'));
    for (final r in receipts.entries) {
      await fs.collection('receipts_transactions').doc(r.key).set(r.value);
    }
    const branch = RepBranch(id: 'smouha', name: 'سموحة');
    await RepEntryStore().saveSignIn(branch, signedIn: true);
    await RepEntryStore().save(const RepEntry(slug: 'acme'));
    final auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(isAnonymous: true, uid: 'rep-anon'),
    );
    await t.runAsync(queue.start);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(fs),
          firebaseAuthProvider.overrideWithValue(auth),
          repAccessServiceProvider.overrideWithValue(
            RepAccessService(
              auth,
              call: (_, _) async => {
                'state': 'active',
                'branch': branch.toJson(),
                if (codeOf != null) 'company': {'slug': codeOf, 'name': codeOf},
                'companies': [
                  for (final slug in codeOf == null ? ['acme', 'zeta'] : [codeOf]) {'slug': slug, 'name': slug},
                ],
              },
            ),
          ),
          cameraRecoveryProvider.overrideWithValue(null),
          repQueueProvider.overrideWithValue(queue),
        ],
        child: const RepApp(),
      ),
    );
    await _settle(t);
  }

  Future<void> closeApp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      queue.dispose();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await t.pump(const Duration(seconds: 40));
  }

  Future<void> tap(WidgetTester t, Finder what, {bool Function()? until}) async {
    await _settle(t, 0, _shown(what));
    await t.ensureVisible(what);
    await t.pump();
    await t.tap(what);
    await _settle(t, 40, until);
  }

  RepReceiptCaptureView view(WidgetTester t) =>
      t.widget<RepReceiptCaptureView>(find.byType(RepReceiptCaptureView));

  testWidgets('no network: the photo is kept, sent later, and the page is free', (t) async {
    native.online = false;
    final file = File('${dir.path}/../tag271-shot.png')..writeAsBytesSync(_photo);
    addTearDown(() => file.existsSync() ? file.deleteSync() : null);
    ImagePickerPlatform.instance = _OneShot(XFile(file.path));
    await openApp(t);
    expect(find.text(_s.offlineBanner), findsOneWidget);
    view(t).onCamera();
    await _settle(t, 40, () => view(t).partCount == 1);
    expect(view(t).partCount, 1);
    view(t).nameController.text = 'منى';
    view(t).onFieldsChanged();
    await t.pump();

    // The phone number is the only way to call the customer back.
    view(t).onScan();
    await _settle(t, 40, _shown(find.text(_s.phoneMissing)));
    expect(find.text(_s.phoneMissing), findsOneWidget);
    expect(view(t).partCount, 1);

    view(t).phoneController.text = '٠١٠٠٠٠٠٠٤٨٢';
    view(t).onFieldsChanged();
    await t.pump();
    view(t).onScan();
    await _settle(t);
    await tap(t, find.text(_s.checkYes), until: _shown(find.text(_s.keptTitle)));
    expect(find.text(_s.keptTitle), findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t, 3);
    expect(find.text(_s.keptTitle), findsOneWidget, reason: 'the rep says it first');
    await tap(t, find.text(_s.told), until: () => view(t).partCount == 0 && !file.existsSync());

    expect(view(t).partCount, 0);
    expect(view(t).phoneController.text, isEmpty);
    expect(file.existsSync(), isFalse, reason: 'the camera copy is gone');
    expect(queue.items.single.phone, '01000000482');
    expect(queue.items.single.status, RepQueueStatus.waiting);
    expect(queue.items.single.consent, isNull, reason: 'TAG-272: nobody was asked');
    expect(back.records, isEmpty);
    expect(lastPlayDayOf(queue.items.single), '9/1');

    native.online = true;
    await t.runAsync(queue.checkOffline);
    await _settle(t, 40, () => queue.items.single.status == RepQueueStatus.arrived);
    expect(back.records.single, endsWith(' 01000000482'));
    expect(queue.items.single.status, RepQueueStatus.arrived);
    expect(queue.items.single.phone, '01000000482', reason: 'TAG-314: on the list until it is closed');
    expect((await fs.collection('receipts_transactions').get()).docs, isEmpty);
    await closeApp(t);
  });

  testWidgets('a saved receipt is not read again; the game waits for the customer', (t) async {
    await t.runAsync(() => keepOnDisk('cap-00001'));
    await openApp(t, receipts: {'r1': _receipt('cap-00001')});
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(_s.actionCheck), until: _shown(find.text(_s.customerHere)));
    expect(find.text(_s.customerHere), findsOneWidget);
    expect(find.byType(SpinTheWheelScreen), findsNothing);
    expect(queue.items.single.chances, 2);

    // Not here yet: the receipt stays accepted, and nothing was opened.
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(queue.items.single.status, RepQueueStatus.accepted);
    expect(find.byType(SpinTheWheelScreen), findsNothing);
    expect(view(t).phoneController.text, isEmpty);

    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(_s.actionOpen));
    await tap(t, find.text(_s.customerHere), until: _shown(find.byType(SpinTheWheelScreen)));
    final wheel = t.widget<SpinTheWheelScreen>(find.byType(SpinTheWheelScreen));
    expect(wheel.transactionId, 'r1');
    expect(wheel.totalChances, 2);
    expect(wheel.customerPhone, '01000000482');

    // Both chances were played: the customer's data leaves the phone.
    await fs.collection('receipts_transactions').doc('r1').update({
      'game_played': true,
      'game_type': 'wheel',
      'claimed_gifts': [
        {'quantity': 1},
        {'quantity': 1},
      ],
      'prizes_won': ['كوب', 'شنطة'],
      'remaining_chances': 0,
    });
    Navigator.of(t.element(find.byType(SpinTheWheelScreen))).pop();
    await _settle(t, 40, () => queue.items.isEmpty);
    expect(queue.items, isEmpty);
    await closeApp(t);
  });

  testWidgets('one chance left: the wheel goes on from the gift already won', (t) async {
    await t.runAsync(() => keepOnDisk('cap-00001', status: RepQueueStatus.accepted));
    await openApp(
      t,
      receipts: {
        'r1': _receipt(
          'cap-00001',
          more: {
            'game_played': true,
            'game_type': 'wheel',
            'claimed_gifts': [
              {'quantity': 1},
            ],
            'prizes_won': ['كوب'],
            'remaining_chances': 1,
          },
        ),
      },
    );
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(_s.actionOpen));
    await tap(t, find.text(_s.customerHere), until: _shown(find.byType(SpinTheWheelScreen)));
    final wheel = t.widget<SpinTheWheelScreen>(find.byType(SpinTheWheelScreen));
    expect(wheel.wonPrizes, ['كوب']);
    expect(wheel.totalChances, 2);
    Navigator.of(t.element(find.byType(SpinTheWheelScreen))).pop();
    await _settle(t, 40, () => queue.items.single.chances == 1);
    expect(queue.items.single.status, RepQueueStatus.accepted);
    expect(queue.items.single.chances, 1);
    await closeApp(t);
  });

  testWidgets('TAG-307: refused by the server on a Hindi phone: Arabic and the code are kept', (t) async {
    ClientReceiptUploadScreen.debugServerScan = ServerReceiptScan(
      call: (data, _) async => data['mode'] == 'status'
          ? {'on': true}
          : {
              'on': true,
              'scanId': 's1',
              'result': {'isValid': false, 'isThermalPosReceipt': true, 'receiptNumber': '1/2/3', 'message': 'x'},
              'issue': {
                'code': 'returnSlip',
                'title': {'ar': 'دي فاتورة مرتجع', 'en': 'Return slip', 'hi': 'वापसी की रसीद'},
                'hint': {'ar': 'أ', 'en': 'A', 'hi': 'ह'},
                'action': 'retake',
              },
            },
    );
    addTearDown(() => ClientReceiptUploadScreen.debugServerScan = null);
    const s = RepQueueStrings('hi');
    await t.runAsync(() => keepOnDisk('cap-00001'));
    await openApp(t);
    ProviderScope.containerOf(t.element(find.byType(RepReceiptCaptureView))).read(localeProvider.notifier).state =
        const Locale('hi');
    await _settle(t);
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(s.actionCheck), until: _shown(find.byType(ReceiptIssueDialog)));
    expect(find.text('वापसी की रसीद'), findsWidgets);
    final kept = queue.items.single;
    expect(kept.status, RepQueueStatus.refused);
    expect([kept.reason, kept.reasonCode], ['دي فاتورة مرتجع', 'returnSlip']);
    await closeApp(t);
  });

  testWidgets('another rep\'s receipt of the same photo is not played', (t) async {
    await t.runAsync(() => keepOnDisk('cap-00001', status: RepQueueStatus.accepted));
    await openApp(
      t,
      receipts: {
        'r1': _receipt('cap-00001', more: {'submittedByUid': 'someone'}),
      },
    );
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(_s.actionOpen));
    await tap(t, find.text(_s.customerHere));
    expect(find.byType(SpinTheWheelScreen), findsNothing);
    await closeApp(t);
  });

  testWidgets('a receipt of another company opens that company', (t) async {
    await t.runAsync(
      () => keepOnDisk('cap-00002', slug: 'zeta', status: RepQueueStatus.accepted),
    );
    await openApp(
      t,
      receipts: {
        'r2': _receipt('cap-00002', more: {'campaignId': 'zeta-1', 'companySlug': 'zeta'}),
      },
    );
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(_s.actionOpen));
    await tap(t, find.text(_s.customerHere), until: _shown(find.byType(SpinTheWheelScreen)));
    expect(
      t.widget<SpinTheWheelScreen>(find.byType(SpinTheWheelScreen)).transactionId,
      'r2',
    );
    Navigator.of(t.element(find.byType(SpinTheWheelScreen))).pop();
    await _settle(t);
    expect(
      t.widget<ClientReceiptUploadScreen>(find.byType(ClientReceiptUploadScreen)).companySlug,
      'zeta',
    );
    await closeApp(t);
  });

  testWidgets('TAG-317: a receipt of another company waits for its own code', (t) async {
    await t.runAsync(() async {
      await keepOnDisk('cap-00002', slug: 'zeta', status: RepQueueStatus.accepted);
      await keepOnDisk('old', slug: 'zeta', status: RepQueueStatus.duplicate);
      await keepOnDisk('w', slug: 'zeta', status: RepQueueStatus.waiting);
    });
    await openApp(
      t,
      codeOf: 'acme',
      receipts: {
        'r2': _receipt('cap-00002', more: {'campaignId': 'zeta-1', 'companySlug': 'zeta'}),
      },
    );
    // Still sent.
    await _settle(t, 40, () => queue.itemOf('w')!.status == RepQueueStatus.arrived);
    expect(queue.itemOf('w')!.status, RepQueueStatus.arrived);

    // TAG-374: nothing to do for this company, and no customer on the list.
    expect(find.byKey(const ValueKey('rep-queue-card')), findsNothing);
    await tap(t, find.byKey(const ValueKey(E2eIds.repMenu)));
    await tap(t, find.textContaining(_s.listTitle), until: _shown(find.byType(RepQueueListPage)));
    expect(find.text('عرض zeta'), findsNWidgets(3));
    expect(find.text(_s.otherCompanyLine), findsNWidgets(3));
    expect(find.text('أحمد'), findsNothing);
    expect(find.textContaining('482'), findsNothing);
    // TAG-390: the arrived one has no «افحصها», it can't be checked here.
    expect(find.text(_s.actionCheck), findsNothing);
    expect(find.text(_s.actionOpen), findsNWidgets(3));
    await tap(t, find.text(_s.actionOpen).first);
    expect(find.byType(RepQueueItemPage), findsNothing);
    expect(find.textContaining('وهي لشركة تانية'), findsOneWidget);
    Navigator.of(t.element(find.byType(RepQueueListPage))).popUntil((r) => r.isFirst);
    await _settle(t, 100);

    final context = t.element(find.byType(ClientReceiptUploadScreen));
    await t.runAsync(() => queue.open(context, 'cap-00002'));
    await _settle(t);
    expect(find.textContaining('وهي لشركة تانية'), findsOneWidget);
    expect(find.byType(SpinTheWheelScreen), findsNothing);

    // Photographing again deletes the kept one first: refused before that.
    await t.runAsync(() => queue.photographAgain(context, 'old'));
    await _settle(t);
    expect(queue.itemOf('old'), isNotNull);
    expect(
      t.widget<ClientReceiptUploadScreen>(find.byType(ClientReceiptUploadScreen)).companySlug,
      'acme',
    );
    await closeApp(t);
  });

  testWidgets('TAG-374: a receipt of an old sign-in shows its photo and survives a retake', (t) async {
    await t.runAsync(() => keepOnDisk('x', status: RepQueueStatus.wrongRep));
    await openApp(t);
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(_s.actionOpen), until: _shown(find.byType(Image)));
    expect(find.byType(Image), findsOneWidget);
    expect(find.text(_s.wrongRepKept), findsOneWidget);
    await tap(t, find.text(_s.photographAgain), until: () => view(t).nameController.text == 'أحمد');
    expect(view(t).nameController.text, 'أحمد');
    expect(queue.itemOf('x'), isNotNull);
    expect(File('${dir.path}/x_0.photo').existsSync(), isTrue);
    await closeApp(t);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('TAG-374: a Wi-Fi with no internet, ${platform.name}', (t) async {
      debugDefaultTargetPlatformOverride = platform;
      final file = File('${dir.path}/../tag374-${platform.name}.png')..writeAsBytesSync(_photo);
      addTearDown(() => file.existsSync() ? file.deleteSync() : null);
      ImagePickerPlatform.instance = _OneShot(XFile(file.path));
      // The phone says it is online; the device check gets no answer.
      ClientReceiptUploadScreen.debugAppCheckGuard = AppCheckGuard(
        isApp: true,
        limit: const Duration(milliseconds: 100),
        getToken: (_) => Completer<String?>().future,
      );
      addTearDown(() => ClientReceiptUploadScreen.debugAppCheckGuard = null);
      await openApp(t);
      view(t).onCamera();
      await _settle(t, 40, () => view(t).partCount == 1);
      view(t).nameController.text = 'منى';
      view(t).phoneController.text = '01000000482';
      view(t).onFieldsChanged();
      await t.pump();
      view(t).onScan();
      await _settle(t, 40, _shown(find.byType(ReceiptIssueDialog)));
      expect(find.byType(ReceiptIssueDialog), findsOneWidget);
      if (platform == TargetPlatform.android) {
        expect(find.text('احفظها'), findsNothing);
      } else {
        expect(queue.items, isEmpty, reason: 'never kept alone');
        await tap(t, find.text('احفظها'), until: _shown(find.text(_s.checkYes)));
        await tap(t, find.text(_s.checkYes), until: _shown(find.text(_s.keptTitle)));
        await tap(t, find.text(_s.told), until: () => view(t).partCount == 0);
        expect(queue.items.single.phone, '01000000482');
        expect(view(t).partCount, 0);
      }
      debugDefaultTargetPlatformOverride = null;
      await closeApp(t);
    });
  }

  testWidgets('a paused campaign keeps the receipt as it was', (t) async {
    await t.runAsync(() => keepOnDisk('cap-00001', change: (i) {}));
    await openApp(t);
    await fs.collection('events').doc('acme-2').set({..._event('acme'), 'eventName': 'تاني'});
    await fs.collection('events').doc('acme-1').update({'isPromoterActive': false});
    await _settle(t);
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(_s.actionCheck));
    expect(queue.items.single.status, RepQueueStatus.arrived);
    expect(find.byType(SpinTheWheelScreen), findsNothing);
    await closeApp(t);
  });

  testWidgets('photograph again: same customer, camera open, old one gone', (t) async {
    await t.runAsync(
      () => keepOnDisk(
        'cap-00001',
        status: RepQueueStatus.refused,
        change: (i) => i
          ..reason = 'المبلغ أقل من الحد'
          ..counted = 310
          ..required = 345,
      ),
    );
    await openApp(t);
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(_s.actionOpen), until: _shown(find.text('310')));
    expect(find.text('310'), findsOneWidget);
    await tap(
      t,
      find.text(_s.photographAgain),
      until: () => camera.opened == 1 && queue.items.isEmpty,
    );
    expect(camera.opened, 1);
    expect(view(t).nameController.text, 'أحمد');
    expect(view(t).phoneController.text, '01000000482');
    expect(queue.items, isEmpty);
    await closeApp(t);
  });

  testWidgets('TAG-294: photograph again right after opening it: it does not come back', (t) async {
    await t.runAsync(
      () => keepOnDisk(
        'cap-00001',
        status: RepQueueStatus.refused,
        change: (i) => i..reason = 'المبلغ أقل من الحد',
      ),
    );
    await openApp(t);
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    // Marking it as seen is still being written when it is removed.
    cipher.slow = const Duration(milliseconds: 300);
    await t.tap(find.text(_s.actionOpen));
    await _settle(t, 6);
    await t.tap(find.text(_s.photographAgain));
    await _settle(t, 100);
    expect(camera.opened, 1);
    expect(queue.items, isEmpty);
    expect(await t.runAsync(() => queue.store.load()), isEmpty);
    expect(dir.listSync(), isEmpty);
    await closeApp(t);
  });

  test('TAG-294: a slow older load does not replace a newer one', () async {
    final store = _SlowFirstLoad(dir, _Cipher());
    final late = RepQueueController(
      store: store,
      server: back,
      native: native,
      schedule: ({bool fresh = false}) async {},
      lock: RepQueueLock(name: 'app-test-${locks++}'),
    );
    addTearDown(late.dispose);
    await keepOnDisk('cap-00001');
    final older = late.debugEnable(online: false);
    await store.read.future;
    await late.close('cap-00001');
    expect(late.items, isEmpty);
    store.answer.complete();
    await older;
    expect(late.items, isEmpty);
  });

  testWidgets('with a form open, an opened receipt asks before replacing it', (t) async {
    await t.runAsync(() => keepOnDisk('cap-00001'));
    await openApp(t, receipts: {'r1': _receipt('cap-00001')});
    view(t).nameController.text = 'منى';
    view(t).onFieldsChanged();
    await t.pump();
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await tap(t, find.text(_s.actionCheck), until: _shown(find.text(_s.replaceTitle)));
    expect(find.text(_s.replaceTitle), findsOneWidget);
    await tap(t, find.text(_s.cancel), until: _shown(find.text(_s.listTitle)));
    expect(find.text(_s.listTitle), findsWidgets);
    expect(queue.opened.value, isNull);
    await closeApp(t);
  });

  testWidgets('the switch is off: no banner and no card', (t) async {
    SharedPreferences.setMockInitialValues({RepQueueController.enabledKey: false});
    back.on = native.online = false;
    await openApp(t);
    expect(find.text(_s.offlineBanner), findsNothing);
    expect(find.byKey(const ValueKey('rep-queue-card')), findsNothing);
    await closeApp(t);
  });

  testWidgets('TAG-314: name, full phone and one line for every status', (t) async {
    await t.runAsync(() async {
      for (final status in RepQueueStatus.values) {
        await keepOnDisk(
          status.name,
          status: status,
          name: 'عميل ${status.name}',
          change: (i) => i.reason = status == RepQueueStatus.refused ? 'الصورة مش واضحة' : null,
        );
      }
      // Kept by an older version: no number on the phone.
      await queue.store.update('arrived', (i) => i.phone = null);
    });
    back.phone = '01000000613';
    await openApp(t);
    t.view.physicalSize = const Size(360, 3000);
    await tap(t, find.byKey(const ValueKey('rep-queue-card')));
    await _settle(t, 40, _shown(find.text(Bidi.ltr('01000000613'))));
    for (final status in RepQueueStatus.values) {
      expect(find.text('عميل ${status.name}'), findsOneWidget, reason: status.name);
    }
    expect(find.text(Bidi.ltr('01000000613')), findsOneWidget);
    expect(find.textContaining('آخر 3'), findsNothing);
    expect(queue.itemOf('arrived')!.phone, '01000000613');
    // What is sent on its own is sent by now; the others say what is wrong.
    for (final line in [
      'وصلت، ولسه ما اتفحصتش', 'اتقبلت، مستنية العميل ييجي يلعب', 'الفرع مفيهوش رصيد هدايا دلوقتي',
      'الصورة مش واضحة', 'اترفعت قبل كده', 'وصلت بعد ما الحملة خلصت', 'اتصورت من تسجيل دخول قديم',
      'صورة الفاتورة ضاعت من الموبايل',
    ]) {
      expect(find.text(line), findsAtLeastNWidgets(1), reason: line);
    }
    expect('${queue.itemOf('arrived')}', isNot(contains('0100')));
    expect(t.takeException(), isNull);
    await closeApp(t);
  });

  testWidgets('TAG-314: signing out keeps the receipts and still sends them', (t) async {
    await t.runAsync(() async {
      await keepOnDisk('w', status: RepQueueStatus.waiting);
      await keepOnDisk('d', status: RepQueueStatus.duplicate);
    });
    native.online = false;
    await openApp(t);
    await tap(t, find.byKey(const ValueKey(E2eIds.repMenu)));
    await tap(t, find.byKey(const ValueKey(E2eIds.repSignOut)), until: _shown(find.text('تسجيل خروج؟')));
    expect(find.textContaining('فيه فاتورة واحدة مستنية'), findsOneWidget);
    await tap(t, find.text('خروج'), until: _shown(find.byType(RepSignInScreen)));
    expect(find.byType(RepSignInScreen), findsOneWidget);
    expect(queue.items, hasLength(2));
    native.online = true;
    await t.runAsync(queue.checkOffline);
    await _settle(t, 40, () => queue.itemOf('w')!.status == RepQueueStatus.arrived);
    expect(back.records.single, 'w 01000000482');
    await closeApp(t);
  });

  group('chances left on a saved receipt', () {
    final played = {
      'status': 'accepted',
      'game_played': true,
      'game_type': 'scratch',
      'chances_earned': 3,
      'remaining_chances': 1,
      'claimed_gifts': [
        {'quantity': 2},
      ],
      'prizes_won': ['أ', 'ب'],
    };
    test('like the server', () {
      expect(repChancesLeft({'status': 'accepted', 'chances_earned': 2})!.left, 2);
      expect(repChancesLeft(played)!.left, 1);
      expect(repChancesLeft(played)!.won, ['أ', 'ب']);
      for (final (key, value) in [
        ('status', 'rejected'),
        ('is_valid', false),
        ('claim_status', 'pending_review'),
        ('game_type', 'directGift'),
        ('remaining_chances', 0),
        ('prizes_won', ['أ']),
      ]) {
        expect(repChancesLeft({...played, key: value}), isNull, reason: key);
      }
      expect(repChancesLeft({'status': 'accepted', 'chances_earned': 0}), isNull);
    });
  });

  for (final dark in [false, true]) {
    testWidgets('every page fits a 360dp phone, dark: $dark', (t) async {
      await t.runAsync(() async {
        await keepOnDisk('w', status: RepQueueStatus.waiting, name: 'هدى');
        await keepOnDisk('a', status: RepQueueStatus.accepted, change: (i) => i.chances = 1);
        await keepOnDisk('n', name: 'منى');
        await keepOnDisk(
          'r',
          status: RepQueueStatus.refused,
          name: 'سارة عبد الرحمن محمد السيد',
          change: (i) => i
            ..reason = 'المبلغ أقل من الحد'
            ..counted = 310.5
            ..required = 345,
        );
        await keepOnDisk(
          'e',
          status: RepQueueStatus.campaignEnded,
          name: 'كريم',
          change: (i) => i.arrivedAtMs = DateTime.utc(2027, 1, 10, 7).millisecondsSinceEpoch,
        );
        await keepOnDisk(
          's',
          status: RepQueueStatus.waitingStock,
          change: (i) => i.branch = 'سموحة',
        );
        await keepOnDisk('d', status: RepQueueStatus.duplicate);
        await keepOnDisk('x', status: RepQueueStatus.wrongRep);
        await keepOnDisk('l', status: RepQueueStatus.photoLost);
      });
      native.online = false;
      await openApp(t);
      final context = t.element(find.byType(RepReceiptCaptureView));
      if (dark) {
        ProviderScope.containerOf(context).read(themeModeProvider.notifier).state = ThemeMode.dark;
      }
      Future<void> shot(String name) async {
        await _settle(t, 12);
        expect(t.takeException(), isNull, reason: name);
        final out = Platform.environment['TAG271_SHOTS'];
        if (out == null) return;
        final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
        await t.runAsync(() async {
          final image = await layer.toImage(Offset.zero & const Size(360, 780), pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$out/$name${dark ? '-dark' : ''}.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      await shot('1-home');
      final item = queue.itemOf('w')!;
      for (final (name, page) in <(String, Widget)>[
        ('2-check', RepQueueCheckPage(strings: _s, photos: [_photo])),
        ('3-kept', RepQueueKeptPage(strings: _s, item: item)),
        ('4-list', RepQueueListPage(queue: queue, formStarted: () => false)),
        for (final (n, id) in [('5', 'a'), ('6', 'r'), ('7', 'e'), ('8', 's'), ('9', 'd'), ('10', 'x'), ('11', 'l')])
          ('$n-$id', RepQueueItemPage(queue: queue, id: id)),
      ]) {
        unawaited(pushQueuePage<void>(context, (_) => page));
        await shot(name);
        Navigator.of(context).pop();
        await _settle(t, 3);
      }
      await closeApp(t);
    });
  }
}

class _OneShot extends ImagePickerPlatform {
  _OneShot(this.file);
  final XFile file;
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => file;
}
