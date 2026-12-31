// TAG-301: on the rep screen of the app, the photo is prepared before the
// scan, a slow server does not hold the branches, and the web is unchanged.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/branch_device_copy.dart';
import 'package:al_mraay/core/services/campaign_branch_cache.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/core/utils/receipt_engine_prep.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Source, Timestamp;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _photo = () {
  final image = img.Image(width: 900, height: 1200);
  for (final p in image) {
    final v = (p.x * 7 + p.y * 13) % 200;
    p.setRgb(v, v, v);
  }
  return img.encodeJpg(image, quality: 98);
}();

BranchModel _branch(String id, String name) =>
    BranchModel.fromMap({'branchName': name, 'retailChainId': 'c'}, id);

class _Ai extends Fake implements AiReceiptService {
  final reads = <({Uint8List bytes, List<BranchModel> branches})>[];
  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName != #analyzeReceiptImage) return super.noSuchMethod(i);
    reads.add((
      bytes: i.positionalArguments.first as Uint8List,
      branches: i.namedArguments[#registeredBranches] as List<BranchModel>,
    ));
    return Future<AiReceiptAnalysisResult>.error(StateError('stop here'));
  }
}

class _Chains extends Fake implements RetailChainsService {
  Completer<void> server = Completer<void>();
  int phoneReads = 0;
  int webReads = 0;
  @override
  Future<List<BranchModel>> getCampaignBranches({
    List<String> branchIds = const [],
    String retailChainId = '',
  }) async {
    webReads++;
    await server.future;
    return [_branch('b1', 'سيرفر')];
  }

  @override
  Future<List<BranchModel>> campaignBranchesFrom(
    Source source, {
    List<String> branchIds = const [],
    String retailChainId = '',
    void Function()? onPhoneCopy,
  }) async {
    if (source == Source.cache) {
      phoneReads++;
      return [_branch('b1', 'الموبايل')];
    }
    await server.future;
    return [_branch('b1', 'سيرفر')];
  }
}

class _Picker extends ImagePickerPlatform {
  _Picker(this.path);
  final String path;
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile(path);
}

void main() {
  late _Ai ai;
  late _Chains chains;
  late File file;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CampaignBranchCache.clear();
    ai = _Ai();
    chains = _Chains();
    file = File('${Directory.systemTemp.createTempSync('tag301').path}/r.jpg')
      ..writeAsBytesSync(_photo);
    ImagePickerPlatform.instance = _Picker(file.path);
  });
  tearDown(() => file.parent.deleteSync(recursive: true));

  Future<void> settle(WidgetTester t, bool Function() until) async {
    for (var i = 0; i < 400 && !until(); i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  RepReceiptCaptureView view(WidgetTester t) =>
      t.widget<RepReceiptCaptureView>(find.byType(RepReceiptCaptureView));

  Future<void> open(WidgetTester t, {required bool app}) async {
    t.view.physicalSize = const Size(400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final fs = FakeFirebaseFirestore();
    await fs.collection('events').doc('e1').set({
      'eventName': 'تجربة',
      'targetCompany': 'acme',
      'companySlug': 'acme',
      'isActive': true,
      'isPromoterActive': true,
      'gameType': 'wheel',
      'branchIds': ['b1'],
      'branchNames': ['سموحة'],
      'retailChainId': 'c',
      'endDate': Timestamp.fromDate(DateTime.utc(2099)),
      'promotionalRules': [
        PromotionalRuleItem.fromMap({
          'id': 'r1',
          'conditionType': 'by_spend',
          'minSpend': 100,
          'matchBrandWords': false,
          'selectedProductNames': ['كاكاو'],
          'selectedProductBarcodes': ['6221000000001'],
        }).toMap(),
      ],
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(fs),
          firebaseAuthProvider.overrideWithValue(
            MockFirebaseAuth(
              signedIn: true,
              mockUser: MockUser(isAnonymous: true, uid: 'rep'),
            ),
          ),
          aiReceiptServiceProvider.overrideWithValue(ai),
          retailChainsServiceProvider.overrideWithValue(chains),
        ],
        child: MaterialApp(
          home: ClientReceiptUploadScreen(
            companySlug: 'acme',
            appHost: app
                ? RepAppHost(onLoadState: (_) {}, onChangeCompany: () {})
                : null,
          ),
        ),
      ),
    );
    await settle(t, () => find.byType(RepReceiptCaptureView).evaluate().isNotEmpty);
  }

  Future<void> scan(WidgetTester t) async {
    view(t).onCamera();
    await settle(t, () => view(t).partCount == 1);
    view(t).phoneController.text = '01000000482';
    view(t).nameController.text = 'منى';
    view(t).onFieldsChanged();
    await t.pump();
    view(t).onScan();
    await settle(t, () => ai.reads.isNotEmpty);
  }

  Future<void> close(WidgetTester t) async {
    if (!chains.server.isCompleted) chains.server.complete();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  Future<String> scopeKey() async => CampaignBranchScope.fromEvents(
    [
      EventModel.fromFirestoreMap('e1', {
        'branchIds': ['b1'],
        'retailChainId': 'c',
      }),
    ],
    primary: EventModel.fromFirestoreMap('e1', {}),
  ).cacheKey;

  testWidgets('app: the engine image is sent, with the phone branches when the server is slow', (t) async {
    await BranchDeviceCopy().answered(await scopeKey(), [_branch('b1', 'x')]);
    await open(t, app: true);
    await scan(t);
    expect(ai.reads.single.branches.single.branchName, 'الموبايل');
    expect(chains.phoneReads, 1);
    final expected = await t.runAsync(() => prepareReceiptInApp(_photo));
    expect(ai.reads.single.bytes, expected!.bytes);
    await close(t);
  });

  testWidgets('app: a server that answered in time wins, and is noted', (t) async {
    chains.server.complete();
    await open(t, app: true);
    await scan(t);
    expect(ai.reads.single.branches.single.branchName, 'سيرفر');
    expect(chains.phoneReads, 0);
    final noted = await BranchDeviceCopy().read(
      await scopeKey(),
      () async => [_branch('b1', 'x')],
    );
    expect(noted, isNotNull);
    await close(t);
  });

  testWidgets('app: no earlier server answer, so the scan waits', (t) async {
    await open(t, app: true);
    view(t).onCamera();
    await settle(t, () => view(t).partCount == 1);
    view(t).phoneController.text = '01000000482';
    view(t).nameController.text = 'منى';
    view(t).onFieldsChanged();
    await t.pump();
    view(t).onScan();
    for (var i = 0; i < 60; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(ai.reads, isEmpty);
    chains.server.complete();
    await settle(t, () => ai.reads.isNotEmpty);
    expect(ai.reads.single.branches.single.branchName, 'سيرفر');
    expect(chains.phoneReads, 0);
    await close(t);
  });

  testWidgets('web link: never reads or notes a phone copy', (t) async {
    chains.server.complete();
    await open(t, app: false);
    await scan(t);
    expect(chains.webReads, greaterThan(0));
    expect(chains.phoneReads, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(BranchDeviceCopy.storageKey), isNull);
    await close(t);
  });
}
