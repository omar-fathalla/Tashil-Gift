import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/features/admin/presentation/create_event_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

// TAG-96 (QA-05): offline on web, a normal `.get()` on `branches` answers from
// the local cache (here: empty) without an error, so the campaign page showed
// an empty chain instead of «تعذر تحميل فروع السلسلة...».
//
// fake_cloud_firestore ignores GetOptions, so the `branches` collection below
// acts like the web SDK offline: cache reads give an empty snapshot marked
// `isFromCache`, server reads throw `unavailable`. Every other collection goes
// to the normal fake.

const _branchesFailed = 'تعذر تحميل فروع السلسلة. اتأكد من النت وافتح السلسلة تاني.';

class _OfflineFirestore extends Fake implements FirebaseFirestore {
  _OfflineFirestore(this.inner);

  final FakeFirebaseFirestore inner;
  final serverReads = <String>[];
  final cacheReads = <String>[];

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    if (collectionPath == 'branches') return _OfflineBranches(this, 'branches');
    return inner.collection(collectionPath);
  }
}

// ignore: subtype_of_sealed_class
class _OfflineBranches extends Fake implements CollectionReference<Map<String, dynamic>> {
  _OfflineBranches(this.db, this.label);

  final _OfflineFirestore db;
  final String label;

  @override
  Query<Map<String, dynamic>> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) =>
      _OfflineBranches(db, 'branches where $field == $isEqualTo');

  @override
  Future<QuerySnapshot<Map<String, dynamic>>> get([GetOptions? options]) async {
    if (options?.source == Source.server) {
      db.serverReads.add(label);
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable', message: 'offline');
    }
    db.cacheReads.add(label);
    return _EmptyCachedSnapshot();
  }
}

class _EmptyCachedSnapshot extends Fake implements QuerySnapshot<Map<String, dynamic>> {
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => const [];

  @override
  SnapshotMetadata get metadata => _FromCache();
}

class _FromCache extends Fake implements SnapshotMetadata {
  @override
  bool get isFromCache => true;

  @override
  bool get hasPendingWrites => false;
}

Matcher get _unavailable =>
    throwsA(isA<FirebaseException>().having((e) => e.code, 'code', 'unavailable'));

void main() {
  group('RetailChainsService offline', () {
    late _OfflineFirestore db;
    late RetailChainsService service;

    setUp(() {
      db = _OfflineFirestore(FakeFirebaseFirestore());
      service = RetailChainsService(db);
    });

    test('one chain, fromServer: the offline error reaches the caller', () async {
      await expectLater(service.getBranchesForChain('dev-chain-a', fromServer: true), _unavailable);
      expect(db.serverReads, ['branches where retailChainId == dev-chain-a']);
      expect(db.cacheReads, isEmpty);
    });

    test('several chains, fromServer: getAllBranches also reads the server', () async {
      await expectLater(service.getBranchesForChain('dev-chain-a, dev-chain-b', fromServer: true), _unavailable);
      await expectLater(service.getBranchesForChain('dev-chain-a، dev-chain-b', fromServer: true), _unavailable);
      await expectLater(service.getAllBranches(fromServer: true), _unavailable);
      expect(db.serverReads, ['branches', 'branches', 'branches']);
      expect(db.cacheReads, isEmpty);
    });

    test('without fromServer the other callers keep the cache (old behaviour)', () async {
      expect(await service.getBranchesForChain('dev-chain-a'), isEmpty);
      expect(await service.getBranchesForChain('dev-chain-a, dev-chain-b'), isEmpty);
      expect(await service.getAllBranches(), isEmpty);
      expect(db.serverReads, isEmpty);
      expect(db.cacheReads, ['branches where retailChainId == dev-chain-a', 'branches', 'branches']);
    });
  });

  group('campaign page, chain picked while offline (QA-05)', () {
    setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

    // Debug-only layout hints the page already raises (see TAG-36 test).
    void ignoreLayoutHints() {
      final original = FlutterError.onError;
      FlutterError.onError = (details) {
        final text = details.exceptionAsString();
        if (text.contains('ListTile background color or ink splashes may be invisible') ||
            text.contains('A RenderFlex overflowed by')) {
          return;
        }
        original?.call(details);
      };
      addTearDown(() => FlutterError.onError = original);
    }

    testWidgets('picking dev-chain-a shows «تعذر تحميل فروع السلسلة...»', (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      ignoreLayoutHints();

      final fake = FakeFirebaseFirestore();
      await fake.collection('retail_chains').doc('dev-chain-a').set({
        'name': 'dev-chain-a',
        'slug': 'dev-chain-a',
        'branchesCount': 3,
      });
      final offline = _OfflineFirestore(fake);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreProvider.overrideWithValue(fake),
            retailChainsServiceProvider.overrideWithValue(RetailChainsService(offline)),
            firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'admin1'))),
          ],
          child: const MaterialApp(home: CreateEventScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      final step = find.byKey(const ValueKey('campaign-step-1'));
      await tester.ensureVisible(step);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(step);
      await tester.pump(const Duration(milliseconds: 300));

      final dropdown = find.byWidgetPredicate((w) => w is DropdownButtonFormField<String?>);
      await tester.ensureVisible(dropdown.first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(dropdown.first);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('dev-chain-a').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(_branchesFailed), findsOneWidget);
      expect(offline.serverReads, ['branches where retailChainId == dev-chain-a']);
      expect(offline.cacheReads, isEmpty, reason: 'the campaign page must not trust the offline cache');

      // The loading state ended: no branches spinner is left on the page.
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });
}
