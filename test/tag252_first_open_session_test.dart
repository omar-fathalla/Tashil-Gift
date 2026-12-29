// TAG-252: the rep page opens before the anonymous sign-in ends. There must
// be one sign-in only, and no read before it ends.
import 'dart:async';

import 'package:al_mraay/core/services/anonymous_session_policy.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/rep_session_guard.dart';
import 'package:al_mraay/core/widgets/campaign_suspended_screen.dart';
import 'package:al_mraay/core/widgets/portal_data_error_view.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Each sign-in waits for [gate]; a null error means it succeeds.
class _SlowAuth extends MockFirebaseAuth {
  _SlowAuth({super.signedIn, super.mockUser});
  Completer<Object?> gate = Completer<Object?>();
  int signIns = 0;

  @override
  Future<UserCredential> signInAnonymously() async {
    signIns++;
    final error = await gate.future;
    if (error != null) throw error;
    return super.signInAnonymously();
  }
}

/// Counts the reads the page starts.
class _CountingFirestore extends FakeFirebaseFirestore {
  int reads = 0;

  @override
  CollectionReference<Map<String, dynamic>> collection(String path) {
    reads++;
    return super.collection(path);
  }
}

Future<_CountingFirestore> _firestore() async {
  final fs = _CountingFirestore();
  await fs.collection('events').doc('e1').set({
    'eventName': 'A',
    'targetCompany': 'Acme',
    'companySlug': 'acme',
    'isActive': true,
    'isPromoterActive': true,
    'gameType': 'directGift',
    'allocatedPrizes': <dynamic>[],
  });
  fs.reads = 0;
  return fs;
}

Widget _app(FirebaseFirestore fs, FirebaseAuth auth) => ProviderScope(
  overrides: [
    firestoreProvider.overrideWithValue(fs),
    firebaseAuthProvider.overrideWithValue(auth),
  ],
  child: const MaterialApp(
    locale: Locale('ar'),
    supportedLocales: [Locale('ar'), Locale('en')],
    localizationsDelegates: [
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: ClientReceiptUploadScreen(companySlug: 'acme'),
  ),
);

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('only rep links open before the session', () {
    Uri u(String path) => Uri.parse('https://gift.sw-point.com$path');
    for (final p in ['/c/2027', '/C/2027', '/client/x', '/promoter/x',
      '/submit', '/e/1', '/event/1', '/#/c/2027']) {
      expect(routeOpensBeforeAnonymousSession(u(p)), isTrue, reason: p);
      expect(routeNeedsAnonymousSession(u(p)), isTrue, reason: p);
    }
    for (final p in ['/', '/admin', '/login', '/portal/x', '/p/x',
      '/company/x', '/brand/x', '/ops/x', '/agency/x', '/operations/x',
      '/ep/1', '/event-portal/1']) {
      expect(routeOpensBeforeAnonymousSession(u(p)), isFalse, reason: p);
    }
  });

  test('callers during a sign-in join it; a later one starts a new one', () async {
    final auth = _SlowAuth();
    final first = signInAnonymouslyOnce(auth);
    final second = ensureRepAnonymousSession(auth);
    auth.gate.complete(null);
    await first;
    expect(await second, isTrue);
    expect(auth.signIns, 1);

    await auth.signOut();
    await ensureRepAnonymousSession(auth);
    expect(auth.signIns, 2);
  });

  test('a failed sign-in fails every caller, and the next one tries again', () async {
    final auth = _SlowAuth();
    final first = signInAnonymouslyOnce(auth);
    final second = signInAnonymouslyOnce(auth);
    final error = FirebaseAuthException(code: 'network-request-failed');
    final failures = Future.wait([
      expectLater(first, throwsA(error)),
      expectLater(second, throwsA(error)),
    ]);
    auth.gate.complete(error);
    await failures;
    auth.gate = Completer<Object?>()..complete(null);
    await signInAnonymouslyOnce(auth);
    expect(auth.signIns, 2);
    expect(auth.currentUser, isNotNull);
  });

  testWidgets('sign-in slower than 8 s: loading, one sign-in, no early read', (
    tester,
  ) async {
    final fs = await _firestore();
    final auth = _SlowAuth();
    unawaited(signInAnonymouslyOnce(auth)); // what main() does
    await tester.pumpWidget(_app(fs, auth));
    await _settle(tester);
    await tester.pump(const Duration(seconds: 12));

    expect(find.byType(RepCampaignLoadingView), findsOneWidget);
    expect(find.byType(CampaignSuspendedScreen), findsNothing);
    expect(find.byType(PortalDataErrorView), findsNothing);
    expect(fs.reads, 0);

    auth.gate.complete(null);
    await _settle(tester);
    expect(auth.signIns, 1);
    expect(fs.reads, greaterThan(0));
    expect(find.byType(RepCampaignLoadingView), findsNothing);
    expect(find.byType(RepReceiptCaptureView), findsOneWidget);
  });

  testWidgets('sign-in fails: session message, and retry opens the page', (
    tester,
  ) async {
    final fs = await _firestore();
    final auth = _SlowAuth();
    unawaited(signInAnonymouslyOnce(auth).catchError((Object _) {}));
    await tester.pumpWidget(_app(fs, auth));
    auth.gate.complete(FirebaseAuthException(code: 'network-request-failed'));
    await _settle(tester);

    expect(find.text('تعذر بدء الجلسة. حاول مرة أخرى.'), findsOneWidget);
    expect(find.byType(CampaignSuspendedScreen), findsNothing);
    expect(fs.reads, 0);

    auth.gate = Completer<Object?>()..complete(null);
    await tester.tap(find.text('إعادة المحاولة'));
    await _settle(tester);
    expect(auth.signIns, 2);
    expect(find.byType(RepReceiptCaptureView), findsOneWidget);
  });

  testWidgets('a saved session is kept: no sign-in, same uid', (tester) async {
    final fs = await _firestore();
    final auth = _SlowAuth(
      signedIn: true,
      mockUser: MockUser(isAnonymous: true, uid: 'saved-rep'),
    );
    // The mock signs its saved user in from its constructor.
    auth.gate.complete(null);
    await tester.pump();
    auth.signIns = 0;
    await tester.pumpWidget(_app(fs, auth));
    await _settle(tester);
    expect(auth.signIns, 0);
    expect(auth.currentUser!.uid, 'saved-rep');
    expect(find.byType(RepReceiptCaptureView), findsOneWidget);
  });
}
