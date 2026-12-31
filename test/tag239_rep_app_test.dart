// TAG-239: the rep app: start page, saved company, "change company", and one
// anonymous uid.
import 'dart:io';

import 'package:al_mraay/core/config/app_env.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/rep_app_session.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/core/widgets/campaign_suspended_screen.dart';
import 'package:al_mraay/core/widgets/portal_data_error_view.dart';
import 'package:al_mraay/core/widgets/tashil_gift_logo.dart';
import 'package:al_mraay/features/client_portal/domain/rep_access.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry_store.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_home_page.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_start_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' as legacy show MaterialApp;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CountingAuth extends MockFirebaseAuth {
  _CountingAuth({super.signedIn, super.mockUser});
  int signIns = 0;

  @override
  Future<UserCredential> signInAnonymously() {
    signIns++;
    return super.signInAnonymously();
  }
}

/// The phone's own copy, empty: what a first open without network gets.
class _OfflineSnapshot extends Fake
    implements QuerySnapshot<Map<String, dynamic>> {
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => const [];
  @override
  SnapshotMetadata get metadata => _FromCache();
}

class _FromCache extends Fake implements SnapshotMetadata {
  @override
  bool get isFromCache => true;
}

// ignore: subtype_of_sealed_class
class _OfflineQuery extends Fake
    implements CollectionReference<Map<String, dynamic>> {
  @override
  dynamic noSuchMethod(Invocation i) {
    if (i.memberName == #where) return this;
    if (i.memberName == #snapshots) {
      return Stream<QuerySnapshot<Map<String, dynamic>>>.value(
        _OfflineSnapshot(),
      );
    }
    return super.noSuchMethod(i);
  }
}

class _OfflineFirestore extends Fake implements FirebaseFirestore {
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) =>
      _OfflineQuery();
}

Future<FakeFirebaseFirestore> _firestore() async {
  final fs = FakeFirebaseFirestore();
  Future<void> add(String id, String slug, {bool reps = true}) =>
      fs.collection('events').doc(id).set({
        'eventName': 'Campaign $slug',
        'targetCompany': slug,
        'companySlug': slug,
        'isActive': true,
        'isPromoterActive': reps,
        'gameType': 'directGift',
        'allocatedPrizes': <dynamic>[],
      });
  await add('Ev1', 'acme');
  await add('Ev2', 'paused', reps: false);
  return fs;
}

final _field = find.descendant(
  of: find.byKey(const ValueKey(E2eIds.repEntryField)),
  matching: find.byType(TextField),
);
final _submit = find.byKey(const ValueKey(E2eIds.repEntrySubmit));
final _change = find.text('تغيير الشركة');

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(
  WidgetTester tester, {
  FirebaseFirestore? firestore,
  Widget? home,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(isAnonymous: true, uid: 'rep-anon'),
  );
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(firestore ?? await _firestore()),
        firebaseAuthProvider.overrideWithValue(auth),
        repAccessServiceProvider.overrideWithValue(
          RepAccessService(auth, call: (_, _) async => {'chains': <Object>[]}),
        ),
      ],
      child: RepApp(home: home ?? const RepHomePage(allowLink: true)),
    ),
  );
  await _settle(tester);
  // TAG-270: the code or link page is one tap away, in dev builds only.
  final link = find.text('دخول بلينك');
  if (link.evaluate().isEmpty) return;
  await tester.tap(link);
  await _settle(tester);
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(_field, text);
  await tester.tap(_submit);
  await _settle(tester);
}

Future<void> _tapChange(WidgetTester tester) async {
  // TAG-278: on the normal page it is in the menu.
  final menu = find.byKey(const ValueKey(E2eIds.repMenu));
  if (menu.evaluate().isNotEmpty) {
    await tester.tap(menu);
    await _settle(tester);
  }
  await tester.ensureVisible(_change);
  await tester.pump();
  await tester.tap(_change);
  await _settle(tester);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('first time: the code opens the company and is saved', (t) async {
    await _open(t);
    expect(find.byType(RepStartScreen), findsOneWidget);
    await _type(t, ' ACME ');
    expect(find.byType(RepReceiptCaptureView), findsOneWidget);
    expect(await RepEntryStore().load(), const RepEntry(slug: 'acme'));
  });

  testWidgets('a saved company opens at once', (t) async {
    await RepEntryStore().save(const RepEntry(eventId: 'Ev1'));
    await _open(t);
    expect(find.byType(RepStartScreen), findsNothing);
    expect(find.byType(RepReceiptCaptureView), findsOneWidget);
  });

  testWidgets('an unknown code: message, text kept, nothing saved', (t) async {
    await _open(t);
    await _type(t, 'nobody');
    expect(find.byType(RepStartScreen), findsOneWidget);
    expect(find.text('مفيش حملة شغالة بالكود ده'), findsOneWidget);
    expect(t.widget<TextField>(_field).controller!.text, 'nobody');
    expect(await RepEntryStore().load(), isNull);
    // Typing again clears the message, and a right code still opens.
    await _type(t, 'acme');
    expect(find.byType(RepReceiptCaptureView), findsOneWidget);
  });

  testWidgets('no network on the first open is not "no campaign"', (t) async {
    await _open(t, firestore: _OfflineFirestore());
    await _type(t, 'acme');
    expect(find.byType(RepStartScreen), findsNothing);
    expect(find.byType(PortalDataErrorView), findsOneWidget);
    expect(find.textContaining('تحقق من الاتصال'), findsOneWidget);
    expect(await RepEntryStore().load(), isNull);
  });

  testWidgets('a refused link says why', (t) async {
    await _open(
      t,
      home: RepStartScreen(
        env: AppEnvironment.dev,
        onEntry: (_, _) => fail('must not open'),
      ),
    );
    for (final (input, message) in [
      ('', 'اكتب الكود أو الصق اللينك الأول'),
      ('https://example.com/c/1', 'الكود أو اللينك ده غير صالح'),
      ('https://tashil-gift-dev.web.app/portal/1', 'ده مش لينك مندوب'),
      ('https://gift.sw-point.com/c/1', 'اللينك ده مش بتاع النسخة دي'),
    ]) {
      await _type(t, input);
      expect(find.text(message), findsOneWidget, reason: input);
    }
  });

  testWidgets('change company from the normal page', (t) async {
    await RepEntryStore().save(const RepEntry(slug: 'acme'));
    await _open(t);
    await _tapChange(t);
    expect(find.byType(RepStartScreen), findsOneWidget);
    // Kept until another company opens (TAG-270): back returns to it.
    expect(await RepEntryStore().load(), const RepEntry(slug: 'acme'));
    expect(await t.binding.handlePopRoute(), isTrue);
    await _settle(t);
    expect(find.byType(RepReceiptCaptureView), findsOneWidget);
  });

  testWidgets('a started receipt asks first', (t) async {
    await RepEntryStore().save(const RepEntry(slug: 'acme'));
    await _open(t);
    await t.enterText(find.byType(TextField).first, 'Mona');
    await t.pump(const Duration(milliseconds: 500));
    await _tapChange(t);
    expect(find.text('تغيّر الشركة؟'), findsOneWidget);
    await t.tap(find.text('إلغاء'));
    await _settle(t);
    expect(find.byType(RepReceiptCaptureView), findsOneWidget);
    expect(await RepEntryStore().load(), const RepEntry(slug: 'acme'));

    await _tapChange(t);
    await t.tap(
      find.descendant(of: find.byType(AlertDialog), matching: _change),
    );
    await _settle(t);
    expect(find.byType(RepStartScreen), findsOneWidget);
  });

  testWidgets('change company from a paused campaign', (t) async {
    await RepEntryStore().save(const RepEntry(slug: 'paused'));
    await _open(t);
    expect(find.byType(CampaignSuspendedScreen), findsOneWidget);
    await _tapChange(t);
    expect(find.byType(RepStartScreen), findsOneWidget);
  });

  testWidgets('a paused campaign opened for the first time is not saved', (
    t,
  ) async {
    await _open(t);
    await _type(t, 'paused');
    expect(find.byType(CampaignSuspendedScreen), findsOneWidget);
    expect(await RepEntryStore().load(), isNull);
  });

  testWidgets('a saved company whose campaign ended keeps a way out', (
    t,
  ) async {
    await RepEntryStore().save(const RepEntry(slug: 'gone'));
    await _open(t);
    expect(find.byType(PortalDataErrorView), findsOneWidget);
    expect(await RepEntryStore().load(), const RepEntry(slug: 'gone'));
    await _tapChange(t);
    expect(find.byType(RepStartScreen), findsOneWidget);
  });

  testWidgets('the web page has no change company button', (t) async {
    for (final slug in ['acme', 'paused', 'gone']) {
      await _open(t, home: ClientReceiptUploadScreen(companySlug: slug));
      expect(find.byType(RepStartScreen), findsNothing);
      expect(_change, findsNothing, reason: slug);
    }
  });

  testWidgets('the start page in English and Hindi, left to right', (t) async {
    await _open(t);
    for (final (label, submit) in [('English', 'Enter'), ('हिन्दी (Hindi UAE)', 'प्रवेश करें')]) {
      await t.tap(find.byIcon(Icons.language));
      await _settle(t);
      await t.tap(find.text(label));
      await _settle(t);
      expect(find.text(submit), findsOneWidget);
      expect(Directionality.of(t.element(_submit)), TextDirection.ltr);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('paste fills the field', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? {'text': ' acme '}
          : null,
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await _open(t);
    await t.tap(find.byIcon(Icons.content_paste));
    await _settle(t);
    expect(t.widget<TextField>(_field).controller!.text, 'acme');
  });

  test('a stored session keeps its uid: no second sign-in', () async {
    final auth = _CountingAuth(
      signedIn: true,
      mockUser: MockUser(isAnonymous: true, uid: 'rep-1'),
    );
    await pumpEventQueue();
    auth.signIns = 0; // the mock signs its own user in this way
    await startRepAppSession(auth);
    await startRepAppSession(auth);
    expect(auth.signIns, 0);
    expect(auth.currentUser!.uid, 'rep-1');
  });

  test('no session: one sign-in, and the next open keeps it', () async {
    final auth = _CountingAuth();
    await startRepAppSession(auth);
    await pumpEventQueue();
    final uid = auth.currentUser!.uid;
    await startRepAppSession(auth);
    await pumpEventQueue();
    expect(auth.signIns, 1);
    expect(auth.currentUser!.uid, uid);
  });

  test('the rep app has no admin screen, and company screens by one door', () {
    final directive = RegExp(
      r'''^(?:import|export|part)\s+['"]([^'"]+)['"]([^;]*);''',
      multiLine: true,
    );
    final found = <String, String>{'lib/main_rep.dart': ''};
    final directly = <(String, String)>[];
    final queue = ['lib/main_rep.dart'];
    while (queue.isNotEmpty) {
      final file = queue.removeLast();
      for (final m in directive.allMatches(File(file).readAsStringSync())) {
        final uri = m[1]!;
        if (!uri.startsWith('package:al_mraay/') && uri.contains(':')) continue;
        final path = uri.startsWith('package:al_mraay/')
            ? 'lib/${uri.substring('package:al_mraay/'.length)}'
            : 'lib${Uri.parse(file.substring(3)).resolve(uri).path}';
        directly.add((file, path));
        if (found.containsKey(path)) continue;
        found[path] = file;
        queue.add(path);
      }
    }
    expect(
      found.keys,
      contains('lib/features/client_portal/presentation/rep_home_page.dart'),
    );
    // The campaign and gift models the rep's scan and games run on. They sit in
    // the admin folder, and have no screen. Nothing else of that folder.
    const adminModels = {
      'lib/features/admin/domain/allocated_prize.dart',
      'lib/features/admin/data/campaign_content_repository.dart',
      'lib/features/admin/domain/campaign_branding.dart',
      'lib/features/admin/domain/campaign_status_toggle.dart',
      'lib/features/admin/domain/chain_product_model.dart',
      'lib/features/admin/domain/company_gift_model.dart',
      'lib/features/admin/domain/event_model.dart',
      'lib/features/admin/domain/linked_gift_cleanup.dart',
      'lib/features/admin/domain/playable_chances.dart',
      'lib/features/admin/domain/promotional_rule.dart',
      'lib/features/admin/domain/rep_stock.dart',
      'lib/features/admin/domain/retail_chain_model.dart',
    };
    // Never, whoever imports them.
    expect({
      for (final e in found.entries)
        if (e.key == 'lib/main.dart' ||
            (e.key.startsWith('lib/features/admin/') &&
                !adminModels.contains(e.key)) ||
            e.key.startsWith('lib/features/auth/'))
          e.key: e.value,
    }, isEmpty, reason: 'file: imported by');
    // TAG-324: company screens come in through accountScreen() only.
    const door =
        'lib/features/app_account/presentation/account_screens.dart';
    const portal = 'lib/features/company_portal/presentation/';
    // A small file the rep page shares with the portals.
    const shared = '${portal}widgets/portal_branch_scope.dart';
    expect(found.keys, contains(door));
    expect([
      for (final (file, path) in directly)
        if (path.startsWith(portal) &&
            path != shared &&
            file != door &&
            !file.startsWith(portal))
          '$path imported by $file',
    ], isEmpty);
  });

  test('the name under the icon is exactly "Tashil Gift" in every flavor', () {
    final labels = RegExp(r'\["appLabel"\] = "([^"]*)"')
        .allMatches(File('android/app/build.gradle.kts').readAsStringSync())
        .map((m) => m[1]);
    expect(labels, ['Tashil Gift', 'Tashil Gift']);
  });

  testWidgets('the app uses the default Material 3 purple, the web keeps its own colour', (tester) async {
    await _open(tester);
    final app = tester.widget<legacy.MaterialApp>(find.byType(legacy.MaterialApp));
    for (final (theme, brightness) in [
      (app.theme!, Brightness.light),
      (app.darkTheme!, Brightness.dark),
    ]) {
      expect(
        theme.colorScheme.primary,
        ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4), brightness: brightness).primary,
      );
    }
    expect(AppTheme.defaultSeedColor, const Color(0xFF5C631D));
  });

  testWidgets('the rep page header shows the app logo, not the web letter', (tester) async {
    await _open(tester);
    await _type(tester, 'acme');
    expect(find.byType(RepReceiptCaptureView), findsOneWidget);
    final logo = find.byType(TashilGiftLogo);
    expect(logo, findsWidgets);
    expect(find.descendant(of: logo, matching: find.text('G')), findsNothing);
    expect(find.descendant(of: logo, matching: find.byType(Image)), findsWidgets);
  });
}
