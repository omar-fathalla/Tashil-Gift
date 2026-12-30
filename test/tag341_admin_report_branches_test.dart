import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/campaign_reports_screen.dart';
import 'package:al_mraay/features/admin/presentation/widgets/branch_chain_analytics_charts.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/portal_branch_scope.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-341: the admin reports split a campaign's sales over its branches the
/// way the company portal does, also when one branch's name is part of
/// another's («كفر الدوار» and «كفر الدوار مول»).

typedef _Numbers = Map<String, (int, double)>;

const _unknown = 'فرع غير محدد';
var _runs = 0;

class _World {
  _World(this.campaign, {this.chainBranches = const []});

  final Map<String, dynamic> campaign;

  /// (id, chain, name, city)
  final List<(String, String, String, String)> chainBranches;
  final db = FakeFirebaseFirestore();

  /// The screen keeps documents in static maps, so every world is new.
  final String slug = 'tag341-${++_runs}';
  late final String id = '$slug-c';
  var _receipts = 0;

  Future<void> init() => db.collection('events').doc(id).set({
        'eventName': 'Camp',
        'targetCompany': slug,
        'companySlug': slug,
        'isActive': true,
        'isAllBranches': false,
        ...campaign,
      });

  Future<void> addChainBranches() async {
    for (final (id, chain, name, city) in chainBranches) {
      await db.collection('branches').doc(id).set({'retailChainId': chain, 'branchName': name, 'city': city});
    }
  }

  Future<void> receipt(double total, {String branch = '', String? id, String? number, String? chain}) {
    final n = ++_receipts;
    return db.collection('receipts_transactions').doc('$slug-$n').set({
      'campaignId': this.id,
      'companySlug': slug,
      'targetCompany': slug,
      'status': 'accepted',
      'is_valid': true,
      'receipt_number': number ?? 'n$n',
      'timestamp': Timestamp.fromDate(DateTime.now().subtract(Duration(minutes: n))),
      'target_company_total': total,
      'branch_detected': branch,
      'branch_id': ?id,
      'store_chain_detected': ?chain,
    });
  }

  /// The index the company portal builds for this campaign.
  Future<PortalBranchIndex> portalIndex() async {
    final event = EventModel.fromFirestore(await db.collection('events').doc(id).get());
    final chain = [
      for (final (id, chain, name, city) in chainBranches)
        if (PortalBranchIndex.chainIdsOf(event.retailChainId).contains(chain))
          PortalBranchIndex.chainOption(id: id, branchName: name, city: city)!,
    ];
    return PortalBranchIndex.build([event], chainBranches: {event.retailChainId: chain});
  }

  Widget app({PortalBranchIndex? portal}) => ProviderScope(
        key: UniqueKey(),
        overrides: [firestoreProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(builder: (context) {
              final screen = CampaignReportsScreen(
                initialEventId: id,
                isEmbedded: true,
                lockedCompanySlug: portal == null ? null : slug,
                lockedCompanyName: portal == null ? null : slug,
              );
              return portal == null
                  ? screen
                  : PortalBranchScope(index: portal, branch: null, onPick: () {}, onClear: () {}, child: screen);
            }),
          ),
        ),
      );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Names as the chart writes them: «فرع» in front, the city left out.
_Numbers _chart(WidgetTester tester) => {
      for (final i in tester.widget<BranchChainDonutChart>(find.byType(BranchChainDonutChart)).items)
        i.name: (i.receiptCount, i.totalRevenue),
    };

Future<_Numbers> _read(WidgetTester tester, _World w, {PortalBranchIndex? portal, bool chains = false}) async {
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    // Old rows overflow with the wide test font.
    if (!d.toString().contains('A RenderFlex overflowed by')) original?.call(d);
  };
  addTearDown(() => FlutterError.onError = original);
  tester.view.physicalSize = const Size(1280, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(w.app(portal: portal));
  await _settle(tester);
  await tester.tap(find.text('توزيع الفروع والسلاسل').hitTestable().first);
  await _settle(tester);
  if (chains) {
    await tester.tap(find.text('السلاسل').hitTestable().first);
    await _settle(tester);
  }
  return _chart(tester);
}

void main() {
  const pairs = [
    ('كفر الدوار', 'كفر الدوار مول'),
    ('سموحة', 'سموحة ميني'),
    ('نيس', 'نيس2'),
  ];
  for (final (short, long) in pairs) {
    for (final names in [
      [short, long],
      [long, short],
    ]) {
      testWidgets('$names stay two branches and match the portal', (tester) async {
        final ids = [for (final n in names) n == short ? 'c_21' : 'c_211'];
        final w = _World({'branchNames': names, 'branchIds': ids, 'retailChainId': 'c'});
        await w.init();
        await w.receipt(100, branch: short, id: 'c_21');
        await w.receipt(10, branch: short);
        await w.receipt(1000, branch: long, id: 'c_211');
        await w.receipt(2000, branch: 'فرع $long');
        // The saved id wins over the name that was read.
        await w.receipt(4000, branch: short, id: 'c_211');
        // Store 21 and store 211 are two stores.
        await w.receipt(1, number: '5/1/21/301226');
        await w.receipt(8000, number: '6/1/211/301226');

        final admin = await _read(tester, w);
        expect(admin, {'فرع $short': (3, 111.0), 'فرع $long': (4, 15000.0)});
        final portal = await w.portalIndex();
        expect(await _read(tester, w, portal: portal), admin);
      });
    }
  }

  testWidgets('an uncertain branch is shown as such, and the chains do not change', (tester) async {
    final w = _World({
      'branchNames': ['سموحة', 'سموحة ميني'],
      'branchIds': ['c_21', 'c_211'],
      'retailChainId': 'c',
    });
    await w.init();
    await w.receipt(5, branch: 'سموح');
    await w.receipt(7, branch: 'فرع كود 418');
    await w.receipt(20, branch: 'أسواق فتح الله - العجمي');
    await w.receipt(100, branch: 'سموحة', chain: 'كارفور');

    await w.receipt(3, id: 'c_21');

    expect(await _read(tester, w), {_unknown: (3, 32.0), 'فرع سموحة': (2, 103.0)});
    final chains = await _read(tester, w, chains: true);
    expect(chains, _chainsBefore);
  });

  testWidgets('a whole-chain campaign over two chains matches the portal', (tester) async {
    final w = _World(
      {'isAllBranches': true, 'retailChainId': 'c, d', 'branchNames': <String>[], 'branchIds': <String>[]},
      chainBranches: const [
        ('c_1', 'c', 'كفر الدوار', 'البحيرة'),
        ('c_2', 'c', 'كفر الدوار مول', 'البحيرة'),
        ('d_1', 'd', 'المعادي', 'القاهرة'),
        // Two documents of one branch: each keeps its own receipts.
        ('d_2', 'd', 'العجمي', ''),
        ('d_3', 'd', 'العجمي', ''),
        ('e_1', 'e', 'سلسلة تانية', ''),
      ],
    );
    await w.init();
    await w.receipt(1, branch: 'كفر الدوار');
    await w.receipt(10, branch: 'كفر الدوار مول');
    await w.receipt(100, branch: 'فرع المعادي');
    await w.receipt(1000, id: 'c_2');
    await w.receipt(20000, id: 'd_2');
    await w.receipt(30000, id: 'd_3');
    await w.receipt(5000, branch: 'سلسلة تانية');

    // Before the branch list arrives nothing is called uncertain.
    expect((await _read(tester, w)).keys, isNot(contains(_unknown)));

    // The same open page counts again once the list is there.
    await w.addChainBranches();
    await _settle(tester);
    // The embedded page gathers updates for up to 10 seconds (TAG-261).
    await tester.pump(const Duration(seconds: 11));
    final admin = _chart(tester);
    expect(admin, {
      'فرع كفر الدوار': (1, 1.0),
      'فرع كفر الدوار مول': (2, 1010.0),
      'فرع المعادي': (1, 100.0),
      'فرع العجمي': (2, 50000.0),
      _unknown: (1, 5000.0),
    });
    final portal = await w.portalIndex();
    expect(await _read(tester, w, portal: portal), admin);
  });

  test('a chain whose branches are not loaded stays open, never empty', () {
    final e = EventModel(
        id: 'x', eventName: 'x', targetCompany: 'x', minimumSpend: 0, retailChainId: 'c', isAllBranches: true);
    expect(PortalBranchIndex.chainBranchesFrom([e], const []), isEmpty);
    expect(PortalBranchIndex.build([e]).hasOpenEvents, isTrue);
  });
}

/// What the code before this fix showed for the same receipts.
const _chainsBefore = {
  'كارفور': (1, 100.0),
  'أسواق فتح الله': (1, 20.0),
  'فرع كود 418': (1, 7.0),
  'سموح': (1, 5.0),
  _unknown: (1, 3.0),
};
