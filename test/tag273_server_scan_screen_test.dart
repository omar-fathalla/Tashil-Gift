// TAG-273: on the rep screen of the app, a campaign that is on is read by the
// server and not by the phone, and the web link never asks the server.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:al_mraay/core/scan/refusal.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/campaign_branch_cache.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/core/services/server_receipt_scan.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/utils/receipt_engine_prep.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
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
  late bool on;
  late List<Map<String, dynamic>> calls;
  late Map<String, Object?>? issue;
  late Map<String, Object?> changes;

  Future<Map<String, dynamic>> answer(Map<String, dynamic> data, Duration _) async {
    calls.add(data);
    if (!on || data['mode'] == 'status') return {'on': on};
    return {
      'on': true,
      'scanId': 's1',
      'result': <String, dynamic>{
        ...(jsonDecode(File('test/fixtures/receipt_reading_parity.json').readAsStringSync())['cases'] as List)
            .firstWhere((c) => c['name'] == 'below the minimum, read as accepted')['expected'] as Map,
        ...changes,
      },
      if (issue != null) 'issue': issue,
      'members': <String, Object?>{},
      'catalog_load': {'status': 'ok'},
    };
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CampaignBranchCache.clear();
    ai = _Ai();
    chains = _Chains()..server.complete();
    on = false;
    calls = [];
    issue = null;
    changes = {};
    ClientReceiptUploadScreen.debugServerScan = ServerReceiptScan(call: answer);
    file = File('${Directory.systemTemp.createTempSync('tag301').path}/r.jpg')
      ..writeAsBytesSync(_photo);
    ImagePickerPlatform.instance = _Picker(file.path);
  });
  tearDown(() {
    ClientReceiptUploadScreen.debugServerScan = null;
    file.parent.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester t, bool Function() until) async {
    for (var i = 0; i < 400 && !until(); i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  RepReceiptCaptureView view(WidgetTester t) =>
      t.widget<RepReceiptCaptureView>(find.byType(RepReceiptCaptureView));

  Future<void> open(WidgetTester t, {required bool app, String lang = 'ar'}) async {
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
          'selectedBarcodes': ['6221000000001'],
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
          localeProvider.overrideWith((_) => Locale(lang)),
        ],
        child: MaterialApp(
          builder: (_, child) => app ? RepAppScope(child: child!) : child!,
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
  }

  Future<void> close(WidgetTester t) async {
    if (!chains.server.isCompleted) chains.server.complete();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 60));
  }

  testWidgets('app, switched on: the server reads, the phone does not', (t) async {
    on = true;
    await open(t, app: true);
    await scan(t);
    await settle(t, () => find.byType(ReceiptIssueDialog).evaluate().isNotEmpty);
    expect(ai.reads, isEmpty);
    final asked = calls.where((c) => c['mode'] == 'scan').single;
    expect(asked['eventIds'], ['e1']);
    final sent = await t.runAsync(() => prepareReceiptInApp(_photo));
    expect(base64Decode((asked['images'] as List).single['data'] as String), sent!.bytes);
    // The page shows the reading that the server sent.
    expect(find.textContaining('295/8/224/151226'), findsWidgets);
    await close(t);
  });

  testWidgets('app, switched off: the phone reads', (t) async {
    await open(t, app: true);
    await scan(t);
    await settle(t, () => ai.reads.isNotEmpty);
    expect(ai.reads, hasLength(1));
    expect(calls.map((c) => c['mode']), ['status']);
    await close(t);
  });

  testWidgets('web link: the server is never asked', (t) async {
    on = true;
    await open(t, app: false);
    await scan(t);
    await settle(t, () => ai.reads.isNotEmpty);
    expect(ai.reads, hasLength(1));
    expect(calls, isEmpty);
    await close(t);
  });

  // TAG-307: the refusal's words come with the server's answer.
  Future<ReceiptIssueDialog> refused(WidgetTester t, String lang) async {
    on = true;
    await open(t, app: true, lang: lang);
    await scan(t);
    await settle(t, () => find.byType(ReceiptIssueDialog).evaluate().isNotEmpty);
    return t.widget<ReceiptIssueDialog>(find.byType(ReceiptIssueDialog));
  }

  const newReason = {
    'code': 'returnSlip',
    'title': {'ar': 'دي فاتورة مرتجع', 'en': 'This is a return slip', 'hi': 'यह वापसी की रसीद है'},
    'hint': {'ar': 'صوّر [فاتورة البيع](https://x.y).', 'en': 'Take the sale receipt.', 'hi': 'बिक्री की रसीद की फोटो लें।'},
    'action': 'retake',
  };

  for (final (lang, button) in [('ar', 'صوّر تاني'), ('en', 'Retake'), ('hi', 'फिर खींचें')]) {
    testWidgets('a reason this app does not know, $lang: its text and button', (t) async {
      issue = newReason;
      // Without the new reason this amount would only ask for a new photo.
      changes = {'targetCompanyTotal': 95.0, 'unfulfilledConditions': ['أقل من الحد الأدنى']};
      final dialog = await refused(t, lang);
      expect(dialog.kind, ReceiptIssueKind.generic);
      expect(find.text((newReason['title'] as Map)[lang] as String), findsOneWidget);
      expect(find.text((newReason['hint'] as Map)[lang] as String), findsOneWidget, reason: 'plain text');
      expect(find.widgetWithText(FilledButton, button), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, button));
      await t.pump(const Duration(seconds: 1));
      expect(view(t).partCount, 0);
      await close(t);
    });
  }

  testWidgets('below the minimum: the numbers stay, under the server title', (t) async {
    changes = {'targetCompanyTotal': 50.0, 'unfulfilledConditions': ['أقل من الحد الأدنى']};
    issue = {
      'code': 'belowMinimum',
      'title': {'ar': 'المبلغ ناقص', 'en': 'Amount too low', 'hi': 'राशि कम है'},
      'hint': {'ar': 'نص عام', 'en': 'General text', 'hi': 'सामान्य पाठ'},
      'action': 'close',
    };
    final dialog = await refused(t, 'hi');
    expect(find.text('राशि कम है'), findsOneWidget);
    expect(dialog.subtitleOverride, allOf(contains('100'), contains('ज़रूरी राशि')));
    expect(find.text('सामान्य पाठ'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'समझ गया'), findsOneWidget);
    await close(t);
  });

  testWidgets('an answer without a message: the app\'s own, all in Hindi', (t) async {
    final dialog = await refused(t, 'hi');
    final own = refusalTexts[dialog.kind]!;
    expect(dialog.lang, 'hi');
    expect(find.text(own.title['hi']!), findsOneWidget);
    expect(find.text(receiptIssueSpecs[dialog.kind]!.titleEn), findsNothing);
    await close(t);
  });

  testWidgets('and in English and Arabic as before', (t) async {
    final dialog = await refused(t, 'en');
    expect([dialog.titleOverride, dialog.lang], [null, null]);
    expect(find.text(receiptIssueSpecs[dialog.kind]!.titleEn), findsOneWidget);
    await close(t);
  });

  // A line the server gave a barcode by the company's spelling: the phone's own
  // rules do not know the name and count it by the barcode (TAG-308).
  for (final (barcode, counted) in [('6221000000001', true), ('', false)]) {
    testWidgets('a spelled name, barcode "$barcode": counted $counted', (t) async {
      changes = {
        'isValid': true,
        'targetCompanyTotal': 150.0,
        'unfulfilledConditions': <String>[],
        'extractedProducts': [
          {'name': 'كندرلا دبلومات', 'price': 150, 'quantity': 1, 'barcode': barcode, 'isTargetCompany': true},
        ],
      };
      on = true;
      await open(t, app: true);
      await scan(t);
      await settle(t, () => find.byType(ReceiptIssueDialog).evaluate().isNotEmpty);
      // Counted: past the rules, and stopped only where a test cannot save.
      final kind = t.widget<ReceiptIssueDialog>(find.byType(ReceiptIssueDialog)).kind;
      expect(kind, counted ? ReceiptIssueKind.generic : ReceiptIssueKind.promoNotMet);
      await close(t);
    });
  }
}
