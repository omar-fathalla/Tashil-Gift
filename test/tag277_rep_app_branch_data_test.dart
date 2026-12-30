// TAG-277: the rep app on the small copies of its campaigns: what the page
// shows, a receipt of another branch, the fallback, a stopped campaign and a
// change of branch. The whole campaign document in these tests holds other
// numbers (90 and more), so a page that read it shows it.
import 'dart:async';
import 'dart:io';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/camera_recovery.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/rep_campaign_source.dart';
import 'package:al_mraay/core/widgets/campaign_suspended_screen.dart';
import 'package:al_mraay/features/client_portal/domain/rep_access.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry_store.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_companies_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_consent_card.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_stock_page.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _smouha = RepBranch(id: 'fathalla_211', name: 'سموحة');
const _nice = RepBranch(id: 'fathalla_212', name: 'نيس');

Map<String, dynamic> _row(RepBranch b, int left) => {
  'giftId': 'cup',
  'name': 'كوب',
  'branchId': b.id,
  'branchName': b.name,
  'giftType': 'product',
  'allocatedQuantity': 100,
  'remainingQuantity': left,
};

final Map<String, dynamic> _fields = {
  'eventName': 'عرض الشتا',
  'targetCompany': 'acme',
  'companySlug': 'acme',
  'isActive': true,
  'isPromoterActive': true,
  'gameType': 'wheel',
  'branchIds': [_smouha.id, _nice.id],
  'branchNames': [_smouha.name, _nice.name],
};

final Map<String, dynamic> _base = {
  ..._fields,
  'repView': {
    'schemaVersion': 1,
    'tracksStock': true,
    'strictBranchStock': true,
    'anyStockLeft': true,
    'gifts': [
      {'giftId': 'cup', 'name': 'كوب', 'giftType': 'product'},
    ],
    'stockBranches': [
      for (final b in [_smouha, _nice]) {'id': b.id, 'name': b.name},
    ],
  },
};

Map<String, dynamic> _doc(RepBranch b, int left) => {
  'schemaVersion': 1,
  'branchId': b.id,
  'branchName': b.name,
  'rows': [_row(b, left)],
};

/// Reads every receipt as one of [branch].
class _Reader extends Fake implements AiReceiptService {
  String branch = '';
  int reads = 0;

  @override
  dynamic noSuchMethod(Invocation call) {
    if (call.memberName != #analyzeReceiptImage) return super.noSuchMethod(call);
    reads++;
    return Future.value(
      AiReceiptAnalysisResult(
        isValid: true,
        receiptNumber: '145/1/${branch == _nice.name ? 212 : 211}/301226',
        targetCompanyTotal: 400,
        branchDetected: branch,
        message: '',
        unfulfilledConditions: const [],
      ),
    );
  }
}

class _Storage extends Fake implements FirebaseStorage {
  @override
  Reference ref([String? path]) => _Ref();
}

class _Ref extends Fake implements Reference {
  @override
  Reference child(String child) => this;
  @override
  UploadTask putFile(File file, [SettableMetadata? metadata]) => _Task();
  @override
  UploadTask putData(_, [SettableMetadata? metadata]) => _Task();
  @override
  Future<String> getDownloadURL() async => 'https://x/y';
}

class _Task extends Fake implements UploadTask {
  @override
  Future<TaskSnapshot> timeout(Duration limit, {FutureOr<TaskSnapshot> Function()? onTimeout}) async => _Snap();
  @override
  Future<bool> cancel() async => true;
}

class _Snap extends Fake implements TaskSnapshot {}

class _Camera extends ImagePickerPlatform {
  _Camera(this.path);
  final String path;
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async => XFile(path);
}

void main() {
  late Directory dir;
  late FakeFirebaseFirestore fs;
  late _Reader reader;
  late RepBranch signedIn;
  late List<String> campaigns;

  /// Paths whose next read is refused, as the rules do for a stopped campaign.
  late StreamController<void> stop;

  DocumentReference<Map<String, dynamic>> view(String doc) => fs.doc('events/ev/rep_view/$doc');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('tag277');
    fs = FakeFirebaseFirestore();
    reader = _Reader();
    signedIn = _smouha;
    campaigns = ['ev'];
    stop = StreamController.broadcast();
    await fs.doc('events/ev').set({
      ..._fields,
      'allocatedPrizes': [_row(_smouha, 97), _row(_nice, 98)],
    });
    await view('base').set(_base);
    await view('b_${_smouha.id}').set(_doc(_smouha, 5));
    await view('b_${_nice.id}').set(_doc(_nice, 0));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> settle(WidgetTester t, [bool Function()? until]) async {
    for (var i = 0; i < 25 || (until != null && !until() && i < 600); i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 4)));
      await t.pump(const Duration(milliseconds: 40));
    }
    if (until != null) expect(until(), isTrue);
  }

  Stream<RepDocAnswer> listen(String path) {
    final out = StreamController<RepDocAnswer>();
    final sub = fs.doc(path).snapshots().listen((d) => out.add((data: d.data(), saved: false)));
    final stopped = stop.stream.listen((_) {
      out.addError(FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'));
    });
    out.onCancel = () {
      sub.cancel();
      stopped.cancel();
    };
    return out.stream;
  }

  Future<void> open(WidgetTester t, {bool saved = true}) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    if (saved) {
      await RepEntryStore().saveSignIn(
        signedIn,
        signedIn: true,
        campaigns: {'acme': ['ev']},
      );
      await RepEntryStore().save(const RepEntry(slug: 'acme'));
      await RepBranchStore().remember(PortalBranchOption(id: signedIn.id, name: signedIn.name));
    }
    final auth = MockFirebaseAuth(signedIn: true, mockUser: MockUser(isAnonymous: true, uid: 'rep-anon'));
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(fs),
          firebaseStorageProvider.overrideWithValue(_Storage()),
          firebaseAuthProvider.overrideWithValue(auth),
          aiReceiptServiceProvider.overrideWithValue(reader),
          cameraRecoveryProvider.overrideWithValue(null),
          repCampaignSourceProvider.overrideWith((ref) {
            final source = RepCampaignSource.using(listen: listen, readSaved: (_) async => null);
            ref.onDispose(source.dispose);
            return source;
          }),
          repAccessServiceProvider.overrideWithValue(
            RepAccessService(
              auth,
              call: (name, _) async => {
                'state': 'active',
                'branch': signedIn.toJson(),
                'companies': [
                  if (campaigns.isNotEmpty) {'slug': 'acme', 'name': 'acme', 'campaignIds': campaigns},
                ],
              },
            ),
          ),
        ],
        child: const RepApp(),
      ),
    );
    await settle(t);
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 2));
  }

  RepReceiptCaptureView page(WidgetTester t) => t.widget(find.byType(RepReceiptCaptureView));

  /// Opens «الرصيد» and gives what is left in the rep's branch.
  Future<void> balance(WidgetTester t) async {
    await t.tap(find.byKey(const ValueKey(E2eIds.repMenu)));
    await settle(t);
    await t.tap(find.byKey(const ValueKey(E2eIds.promoterGiftBalance)));
    await settle(t);
    expect(find.byType(RepStockPage), findsOneWidget);
  }

  Finder left(int n) => find.text(AppStrings('ar').repStockGifts(n));

  Future<void> scan(WidgetTester t, RepBranch receipt) async {
    reader.branch = receipt.name;
    final photo = img.Image(width: 400, height: 600);
    img.fill(photo, color: img.ColorRgb8(200, 200, 200));
    final file = File('${dir.path}/shot.jpg')..writeAsBytesSync(img.encodeJpg(photo));
    ImagePickerPlatform.instance = _Camera(file.path);
    page(t).onCamera();
    await settle(t, () => page(t).partCount == 1);
    page(t).nameController.text = 'منى';
    page(t).phoneController.text = '01000000482';
    page(t).onFieldsChanged();
    (page(t).consent! as RepConsentCard).onAgreed(true);
    await t.pump();
    page(t).onScan();
    await settle(
      t,
      () =>
          find.byType(ReceiptIssueDialog).evaluate().isNotEmpty ||
          fs.dump().contains('"accepted"'),
    );
  }

  testWidgets('the page shows the branch from its own small copy, and follows it', (t) async {
    await open(t);
    await balance(t);
    expect(left(5), findsOneWidget);
    await view('b_${_smouha.id}').set(_doc(_smouha, 4));
    await settle(t);
    expect(left(4), findsOneWidget);
    await close(t);
  });

  testWidgets('a receipt of another branch that is out of gifts stops before the game', (t) async {
    await open(t);
    await scan(t, _nice);
    final issue = t.widget<ReceiptIssueDialog>(find.byType(ReceiptIssueDialog));
    expect(issue.kind, ReceiptIssueKind.branchNoStock);
    expect(reader.reads, 1);
    expect((await fs.collection('receipts_transactions').get()).docs, isEmpty);
    await close(t);
  });

  testWidgets('a receipt of another branch that has gifts goes on', (t) async {
    await view('b_${_smouha.id}').set(_doc(_smouha, 0));
    await view('b_${_nice.id}').set(_doc(_nice, 3));
    await open(t);
    await scan(t, _nice);
    expect(find.byType(ReceiptIssueDialog), findsNothing);
    final saved = (await fs.collection('receipts_transactions').get()).docs.single.data();
    expect(saved['status'], 'accepted');
    expect(saved['branch_id'], _nice.id);
    await close(t);
  });

  testWidgets('the small copy of the branch is missing: the whole campaign is used', (t) async {
    await view('b_${_smouha.id}').delete();
    await open(t);
    await balance(t);
    expect(left(97), findsOneWidget);
    await view('b_${_smouha.id}').set(_doc(_smouha, 6));
    await settle(t);
    expect(left(6), findsOneWidget);
    await close(t);
  });

  testWidgets('the campaign is stopped while the page is open', (t) async {
    await open(t);
    campaigns = [];
    stop.add(null);
    await settle(t);
    expect(find.byType(CampaignSuspendedScreen), findsOneWidget);
    await close(t);
  });

  testWidgets('the server answers with another branch: its stock, not the old one', (t) async {
    await open(t);
    await view('b_${_nice.id}').set(_doc(_nice, 8));
    signedIn = _nice;
    // Back to the app after more than a minute asks the server again.
    await close(t);
    await RepEntryStore().clear();
    await open(t);
    await RepBranchStore().remember(PortalBranchOption(id: _nice.id, name: _nice.name));
    expect(find.byType(RepCompaniesScreen), findsNothing);
    await balance(t);
    expect(left(8), findsOneWidget);
    await close(t);
  });

  // Every place in the rep app that asks for a campaign document by itself.
  // A new one brings the stock of every branch back to the phone: read it with
  // readCampaignData or from RepCampaignSource instead.
  test('no new direct read of a campaign in the rep app', () {
    const allowed = {
      // The web link, a company code or link of the dev build, and «this
      // campaign» of a link: no branch sign-in, so no small copy.
      'lib/features/client_portal/presentation/client_receipt_upload_screen.dart': 3,
      // The whole campaign where there is no small copy.
      'lib/core/services/rep_campaign_source.dart': 1,
      // The web, and a campaign with stock per branch and no branch list: the
      // window shows every branch.
      'lib/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart': 1,
      // The web only.
      'lib/features/client_portal/presentation/widgets/campaign_brief_dialog.dart': 1,
      // Reading a receipt again: admins only.
      'lib/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart': 4,
    };
    final found = <String, int>{};
    for (final folder in ['lib/features/client_portal', 'lib/features/games']) {
      for (final f in Directory(folder).listSync(recursive: true).whereType<File>()) {
        if (f.path.endsWith('.dart')) _count(f, found);
      }
    }
    _count(File('lib/core/services/rep_campaign_source.dart'), found);
    expect(found, allowed);
  });
}

void _count(File file, Map<String, int> found) {
  final n = RegExp(r"collection\(\s*'events'\s*\)").allMatches(file.readAsStringSync()).length;
  if (n > 0) found[file.path] = n;
}
