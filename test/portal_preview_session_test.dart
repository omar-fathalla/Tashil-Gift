// TAG-92: the brand portal "Promoter" tab embeds the rep upload screen on the
// portal's own Firebase app. In preview mode the screen must never sign the
// brand manager out (or in anonymously), and scanning/saving is disabled with
// a persistent notice. The /promoter link keeps the 2.0.148 behaviour.
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Counts every call that would change the session.
class _SpyAuth extends MockFirebaseAuth {
  _SpyAuth({super.signedIn, super.mockUser});
  int signOutCalls = 0;
  int anonymousCalls = 0;

  @override
  Future<void> signOut() {
    signOutCalls++;
    return super.signOut();
  }

  @override
  Future<UserCredential> signInAnonymously() {
    anonymousCalls++;
    return super.signInAnonymously();
  }
}

_SpyAuth _signedInAs(String role) => _SpyAuth(
  signedIn: true,
  mockUser: MockUser(
    uid: '$role-1',
    email: '$role@demo.local',
    customClaim: {'role': role},
  ),
);

Future<FakeFirebaseFirestore> _firestoreWithCampaign() async {
  final fs = FakeFirebaseFirestore();
  await fs.collection('events').doc('e1').set({
    'eventName': 'حملة المعاينة',
    'targetCompany': 'Acme',
    'companySlug': 'acme',
    'isActive': true,
    'isPromoterActive': true,
    'gameType': 'directGift',
    'minimumSpend': 100,
    'allocatedPrizes': <dynamic>[],
  });
  return fs;
}

Widget _app({
  required FakeFirebaseFirestore firestore,
  required FirebaseAuth auth,
  required bool preview,
}) {
  return ProviderScope(
    overrides: [
      firestoreProvider.overrideWithValue(firestore),
      firebaseAuthProvider.overrideWithValue(auth),
    ],
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ClientReceiptUploadScreen(
        companySlug: 'acme',
        initialEventId: 'e1',
        isPortalPreview: preview,
      ),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() {
    // Tall window so the whole form (and the audit button) is built.
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = const Size(
      1200,
      4000,
    );
    binding.platformDispatcher.views.first.devicePixelRatio = 1.0;
  });
  tearDown(() {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.platformDispatcher.views.first.resetPhysicalSize();
    binding.platformDispatcher.views.first.resetDevicePixelRatio();
  });

  group('portal preview (isPortalPreview: true)', () {
    testWidgets('partner session is never signed out or swapped', (
      tester,
    ) async {
      final auth = _signedInAs('partner');
      final fs = await _firestoreWithCampaign();

      await tester.pumpWidget(_app(firestore: fs, auth: auth, preview: true));
      await _settle(tester);

      expect(auth.signOutCalls, 0);
      expect(auth.anonymousCalls, 0);
      expect(auth.currentUser?.uid, 'partner-1');
      expect(auth.currentUser?.isAnonymous, isFalse);
      // The campaign still loads with the portal's own session.
      expect(find.text('الحد الأدنى للمشاركة: 100.0 ج.م'), findsOneWidget);
    });

    testWidgets('preview notice is always shown and there is no scan button', (
      tester,
    ) async {
      final auth = _signedInAs('partner');
      final fs = await _firestoreWithCampaign();

      await tester.pumpWidget(_app(firestore: fs, auth: auth, preview: true));
      await _settle(tester);

      expect(
        find.byKey(const ValueKey('portal-preview-notice')),
        findsOneWidget,
      );
      expect(find.text(kPortalPreviewTitleAr), findsOneWidget);
      expect(find.text(kPortalPreviewBodyAr), findsOneWidget);
      // The scan/save button never renders in preview (it needs a picked
      // image on the promoter link; the processing entry points also return
      // early in preview).
      expect(find.byKey(const ValueKey('receipt-audit-button')), findsNothing);
      final receipts = await fs.collection('receipts_transactions').get();
      expect(receipts.docs, isEmpty);
    });

    testWidgets(
      'no session: fails the load instead of signing in anonymously',
      (tester) async {
        final auth = _SpyAuth(signedIn: false);
        final fs = await _firestoreWithCampaign();

        await tester.pumpWidget(_app(firestore: fs, auth: auth, preview: true));
        await _settle(tester);

        expect(auth.anonymousCalls, 0);
        expect(auth.signOutCalls, 0);
        expect(auth.currentUser, isNull);
        expect(find.text('تعذر بدء الجلسة. حاول مرة أخرى.'), findsOneWidget);
      },
    );
  });

  group('promoter link (default, isPortalPreview: false)', () {
    testWidgets('partner identity still moves to an anonymous session', (
      tester,
    ) async {
      final auth = _signedInAs('partner');
      final fs = await _firestoreWithCampaign();

      await tester.pumpWidget(_app(firestore: fs, auth: auth, preview: false));
      await _settle(tester);

      // 2.0.148 behaviour: sign the partner out, then sign in anonymously.
      // (firebase_auth_mocks cannot turn a non-anonymous mock user into an
      // anonymous one, so the calls are what is checked here.)
      expect(auth.signOutCalls, greaterThanOrEqualTo(1));
      expect(auth.anonymousCalls, greaterThanOrEqualTo(1));
      expect(find.byKey(const ValueKey('portal-preview-notice')), findsNothing);
    });

    testWidgets('staff/admin session is kept', (tester) async {
      final auth = _signedInAs('admin');
      final fs = await _firestoreWithCampaign();

      await tester.pumpWidget(_app(firestore: fs, auth: auth, preview: false));
      await _settle(tester);

      expect(auth.signOutCalls, 0);
      expect(auth.anonymousCalls, 0);
      expect(auth.currentUser?.uid, 'admin-1');
    });
  });
}
