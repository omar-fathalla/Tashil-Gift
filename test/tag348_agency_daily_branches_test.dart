import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/presentation/daily_branch_sales_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/portal_branch_scope.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-348: «المبيعات اليومية» of the agency portal (`/ops/`, `/ep/`) splits
/// the sales over the branches as the brand portal does, also when one
/// branch's name is part of another's.

const _unknown = 'فرع غير محدد';
var _runs = 0;

/// Noon in Cairo on the date the screen opens on, the machine's own: "now" can
/// be another day in Cairo, and CI runs in the zone where it is noon.
Timestamp _cairoNoon() {
  final now = DateTime.now();
  return Timestamp.fromDate(DateTime.utc(now.year, now.month, now.day, 10));
}

class _BranchesFail extends RetailChainsService {
  _BranchesFail(super.db);
  @override
  Future<List<BranchModel>> getAllBranches({bool fromServer = false, bool withDuplicates = false}) async =>
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
}

class _World {
  _World(this.campaign, {this.chain = const []});

  final Map<String, dynamic> campaign;

  /// (id, name) of the documents in `branches`.
  final List<(String, String)> chain;
  final db = FakeFirebaseFirestore();

  /// The screen keeps documents in static maps, so every world is new.
  final String slug = 'tag348-${++_runs}';
  late final String id = '$slug-c';
  var _receipts = 0;

  Future<void> init() async {
    await db.collection('events').doc(id).set({
      'eventName': 'Camp',
      'targetCompany': slug,
      'companySlug': slug,
      'isActive': true,
      'isAllBranches': false,
      ...campaign,
    });
    for (final (id, name) in chain) {
      await db.collection('branches').doc(id).set({'retailChainId': 'ch', 'branchName': name});
    }
  }

  Future<void> receipt(double total, {String branch = '', String? id, String? number}) {
    final n = ++_receipts;
    return db.collection('receipts_transactions').doc('$slug-$n').set({
      'campaignId': this.id,
      'companySlug': slug,
      'targetCompany': slug,
      'status': 'accepted',
      'is_valid': true,
      'receipt_number': number ?? 'n$n',
      'timestamp': _cairoNoon(),
      'target_company_total': total,
      'branch_detected': branch,
      'branch_id': ?id,
    });
  }

  Future<PortalBranchIndex> portalIndex() async {
    final event = EventModel.fromFirestore(await db.collection('events').doc(id).get());
    return PortalBranchIndex.build([event], chainBranches: {
      if (chain.isNotEmpty) 'ch': [for (final (id, name) in chain) PortalBranchOption(id: id, name: name)],
    });
  }

  Widget app({PortalBranchIndex? portal, bool locked = false, bool branchesFail = false}) {
    final screen = DailyBranchSalesScreen(
      lockedCompanySlug: slug,
      initialEventId: id,
      lockedEventId: locked ? id : null,
    );
    return ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(db),
        liveQuerySourceProvider.overrideWithValue(LiveQuerySource()),
        if (branchesFail) retailChainsServiceProvider.overrideWithValue(_BranchesFail(db)),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: portal == null
              ? screen
              : PortalBranchScope(index: portal, branch: null, onPick: () {}, onClear: () {}, child: screen),
        ),
      ),
    );
  }
}

Future<List<String>> _read(WidgetTester tester, Widget app, {bool today = false}) async {
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    // Old rows overflow with the wide test font.
    if (!d.toString().contains('A RenderFlex overflowed by')) original?.call(d);
  };
  addTearDown(() => FlutterError.onError = original);
  tester.view.physicalSize = const Size(1280, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  await settle();
  if (today) {
    await tester.tap(find.text('اليوم').hitTestable().first);
    await settle();
  }
  return [for (final t in tester.widgetList<Text>(find.byType(Text))) t.data ?? t.textSpan?.toPlainText() ?? '']
    ..sort();
}

bool _has(List<String> texts, String part) => texts.any((t) => t.contains(part));

void main() {
  const pairs = [
    [('ch_1', 'سموحة'), ('ch_2', 'سموحة ميني')],
    [('ch_1', 'كفر الدوار'), ('ch_2', 'كفر الدوار مول')],
  ];

  for (final pair in pairs) {
    for (final branches in [pair, pair.reversed.toList()]) {
      testWidgets('${branches.first.$2} first: the same numbers as the brand portal', (tester) async {
        final w = _World({
          'branchIds': [for (final b in branches) b.$1],
          'branchNames': [for (final b in branches) b.$2],
        });
        await w.init();
        final (short, long) = (pair[0], pair[1]);
        await w.receipt(101, id: short.$1, branch: long.$2); // the id wins
        await w.receipt(202, branch: short.$2);
        await w.receipt(1003, id: long.$1);
        await w.receipt(2004, branch: 'فرع ${long.$2}');
        await w.receipt(5005, branch: '${short.$2} الجديدة'); // no such branch

        for (final today in [false, true]) {
          final portal = await _read(tester, w.app(portal: await w.portalIndex()), today: today);
          final ops = await _read(tester, w.app(), today: today);
          final ep = await _read(tester, w.app(locked: true), today: today);
          expect(ops, portal);
          expect(_has(ops, '303'), isTrue, reason: '$ops');
          expect(_has(ops, '3,007') || _has(ops, '3007'), isTrue, reason: '$ops');
          expect(_has(ops, _unknown), isTrue);
          for (final sum in ['303', _unknown]) {
            expect(_has(ep, sum), isTrue, reason: sum);
          }
          // Nothing is lost from the total.
          expect(_has(ops, '8,315') || _has(ops, '8315'), isTrue, reason: '$ops');
        }
      });
    }
  }

  testWidgets('a whole-chain campaign takes the chain branches', (tester) async {
    final w = _World({'isAllBranches': true, 'retailChainId': 'ch'}, chain: pairs[0]);
    await w.init();
    await w.receipt(101, branch: 'سموحة');
    await w.receipt(202, id: 'ch_1');
    await w.receipt(1003, branch: 'سموحة ميني');
    final ops = await _read(tester, w.app());
    expect(ops, await _read(tester, w.app(portal: await w.portalIndex())));
    expect(_has(ops, '303'), isTrue, reason: '$ops');
  });

  testWidgets('the branches could not be read: names stay apart', (tester) async {
    final w = _World({'isAllBranches': true, 'retailChainId': 'ch'}, chain: pairs[0]);
    await w.init();
    await w.receipt(101, branch: 'سموحة');
    await w.receipt(1003, branch: 'سموحة ميني');
    final ops = await _read(tester, w.app(branchesFail: true));
    expect(_has(ops, '101'), isTrue, reason: '$ops');
    expect(_has(ops, '1,104') || _has(ops, '1104'), isTrue, reason: '$ops');
    expect(_has(ops, 'سموحة ميني'), isTrue);
  });
}
