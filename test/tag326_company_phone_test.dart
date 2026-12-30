// TAG-326: the product company in the phone app shows the numbers of its web
// portal, asks only for what its session may read, and can change nothing.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_mraay/core/design/m3_scope.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/core/widgets/tashil_gift_logo.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/campaign_reports_screen.dart';
import 'package:al_mraay/features/app_account/domain/account_models.dart';
import 'package:al_mraay/features/app_account/presentation/company_frame.dart';
import 'package:al_mraay/features/company_portal/domain/company_phone_data.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_vouchers_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/daily_branch_sales_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/phone/company_phone_page.dart';
import 'package:al_mraay/features/company_portal/presentation/phone/phone_numbers.dart';
import 'package:al_mraay/features/company_portal/presentation/phone/phone_parts.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/portal_branch_scope.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _fixture = jsonDecode(File('test/fixtures/company_phone.json').readAsStringSync()) as Map<String, dynamic>;
final _ar = AppStrings('ar');

class _Metadata implements SnapshotMetadata {
  @override
  bool get isFromCache => true;
  @override
  bool get hasPendingWrites => false;
}

/// The copy the phone keeps, before the server answered.
class _Saved implements QuerySnapshot<Object?> {
  _Saved(this.docs);
  @override
  final List<QueryDocumentSnapshot<Object?>> docs;
  @override
  SnapshotMetadata get metadata => _Metadata();
  @override
  int get size => docs.length;
  @override
  List<DocumentChange<Object?>> get docChanges => const [];
}

/// Records which documents the pages were given, and can hold a collection
/// back or refuse it.
class _Source extends LiveQuerySource {
  final given = <String>{};
  final held = <String>{};
  final refused = <String>{};
  int largest = 0;
  bool offline = false;

  @override
  Stream<QuerySnapshot> watch(Query query) => query.snapshots().asyncExpand((s) async* {
        final from = {for (final d in s.docs) d.reference.parent.id};
        if (from.any(held.contains)) return;
        if (from.any(refused.contains)) {
          throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
        }
        given.addAll([for (final d in s.docs) d.reference.path]);
        if (from.contains('receipts_transactions') && s.docs.length > largest) largest = s.docs.length;
        yield offline ? _Saved(s.docs) : s;
      });

  @override
  Future<QuerySnapshot> fetchFromServer(Query query) => offline
      ? Future.error(FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'))
      : query.get();
}

var _runs = 0;

class _World {
  _World({this.locked, this.scale = 1, this.access = 'read'});

  final db = FakeFirebaseFirestore();
  final source = _Source();
  final slug = 'noor';
  final String? locked;
  final String access;

  /// Multiplies the sales, so that two companies have close numbers.
  final double scale;

  /// The web screens keep documents in static maps: every world has new ids.
  final String id = 'camp${++_runs}';

  late final auth = MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(
      uid: 'person-1',
      customClaim: {'role': 'partner', 'companySlug': slug, 'partnerAccess': access, 'lockedEventId': ?locked},
    ),
  );

  Future<void> campaign(
    String id, {
    String? name,
    bool receipts = true,
    bool docs = false,
    bool? ready,
    bool active = true,
    DateTime? start,
    int copies = 1,
  }) async {
    final event = _fixture['campaign'] as Map<String, dynamic>;
    await db.collection('events').doc(id).set({
      ...event,
      'eventName': name ?? event['eventName'],
      'companySlug': slug,
      'targetCompany': slug,
      'isActive': active,
      'isManagerActive': true,
      'startDate': Timestamp.fromDate(start ?? DateTime(2026, 12, 19)),
    });
    for (final g in _fixture['gifts'] as List) {
      await db.collection('company_gifts').doc('${g['id']}').set({...g as Map<String, dynamic>, 'companySlug': slug});
    }
    Map<String, dynamic> own(Object raw) => {...raw as Map<String, dynamic>, 'campaignId': id, 'companySlug': slug};
    if (receipts) {
      for (var c = 0; c < copies; c++) {
        for (final (i, r) in (_fixture['receipts'] as List).indexed) {
          final receipt = own(r as Object);
          await db.collection('receipts_transactions').doc('$id-$c-$i').set({
            ...receipt,
            if (c > 0) 'receipt_number': '${receipt['receipt_number']}-$c',
            'target_company_total': (receipt['target_company_total'] as num) * scale,
            'timestamp':
                Timestamp.fromDate(DateTime.parse(receipt['timestamp'] as String).subtract(Duration(minutes: c))),
          });
        }
      }
    }
    if (docs) {
      for (final e in (_fixture['docs'] as Map<String, dynamic>).entries) {
        await db.collection('daily_campaign_branch_sales').doc('$id-${e.key}').set(own(e.value as Object));
      }
    }
    if (ready != null) {
      await db
          .collection('daily_campaign_branch_sales')
          .doc('state_$id')
          .set({'campaignId': id, 'companySlug': slug, 'kind': 'state', 'ready': ready});
    }
  }

  Widget scope(Widget child, {String language = 'ar'}) => ProviderScope(
        key: UniqueKey(),
        overrides: [
          firestoreProvider.overrideWithValue(db),
          firebaseAuthProvider.overrideWithValue(auth),
          liveQuerySourceProvider.overrideWithValue(source),
          localeProvider.overrideWith((ref) => Locale(language)),
        ],
        child: Consumer(
          builder: (_, ref, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4))),
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF6750A4),
                brightness: Brightness.dark,
              ),
            ),
            locale: ref.watch(localeProvider),
            supportedLocales: const [Locale('ar'), Locale('en'), Locale('hi')],
            localizationsDelegates: [
              WesternDigitsMaterialLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: child,
          ),
        ),
      );

  Widget phone({String language = 'ar'}) =>
      scope(M3Scope(child: CompanyPhonePage(slug, extra: extra)), language: language);

  /// As it opens in the app, with the header and the menu (TAG-369).
  Widget framed({String language = 'ar'}) => scope(
        AppLogoScope(
          asset: 'assets/branding/rep_app_logo.png',
          child: RepAppScope(
            child: M3Scope(
              child: CompanyFrame(
                open: OpenAccount(
                  personId: 'p1',
                  personName: 'سارة محمود',
                  company: AccountCompany(slug: slug, name: 'شركة النور', role: 'brand_manager', access: 'read'),
                ),
                onSwitch: () {},
                onSignOut: () {},
                onDelete: () {},
                page: (extra) => CompanyPhonePage(slug, extra: extra),
              ),
            ),
          ),
        ),
        language: language,
      );

  /// The page picked in the menu.
  final extra = ValueNotifier<PhonePage?>(null);

  Widget web(Widget screen, PortalBranchOption? branch) {
    final campaign = _fixture['campaign'] as Map<String, dynamic>;
    return scope(
      Scaffold(
        body: PortalBranchScope(
          index: PortalBranchIndex.build([
            EventModel(
              id: id,
              eventName: 'Camp',
              targetCompany: slug,
              companySlug: slug,
              minimumSpend: 0,
              isAllBranches: false,
              branchIds: List<String>.from(campaign['branchIds'] as List),
              branchNames: List<String>.from(campaign['branchNames'] as List),
            ),
          ]),
          branch: branch,
          onPick: () {},
          onClear: () {},
          child: screen,
        ),
      ),
    );
  }
}

/// The header and the menu carry their ids for screen tests.
Finder _id(String id) => find.byKey(ValueKey(id));

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void _size(WidgetTester t, Size size) {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _openPhone(WidgetTester t, _World w, {
  String language = 'ar',
  Size size = const Size(390, 4000),
  bool framed = false,
}) async {
  _size(t, size);
  await t.pumpWidget(framed ? w.framed(language: language) : w.phone(language: language));
  await _settle(t);
}

String _plain(String s) => s.replaceAll(RegExp('[\u2066-\u2069]'), '');

/// Label and value of the cards, of the page or under [of].
Map<String, String> _figures(WidgetTester t, {Finder? of}) => {
      for (final c in t.widgetList<PhoneFigureCards>(
        of == null ? find.byType(PhoneFigureCards) : find.descendant(of: of, matching: find.byType(PhoneFigureCards), matchRoot: true),
      ))
        for (final f in c.figures) f.label: _plain(f.value ?? '…'),
    };

Map<String, String> _campaignRows(WidgetTester t, String id) => {
      for (final r in t.widgetList<PhoneRow>(
        find.descendant(of: find.byKey(ValueKey('phone_campaign_$id')), matching: find.byType(PhoneRow)),
      ))
        r.name: _plain(r.value),
    };

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await _settle(t);
}

Future<void> _page(WidgetTester t, PhonePage page) async {
  final extra = t.widget<CompanyPhonePage>(find.byType(CompanyPhonePage)).extra;
  final s = _ar;
  switch (page) {
    case PhonePage.vouchers || PhonePage.stock:
      extra.value = page;
      await _settle(t);
    default:
      await _tap(
        t,
        find.descendant(
          of: find.byWidgetPredicate((w) => w.runtimeType.toString() == 'NavigationBar'),
          matching: find.text(switch (page) {
            PhonePage.indicators => s.phoneIndicators,
            PhonePage.receipts => s.phoneReceipts,
            PhonePage.sales => s.phoneSales,
            _ => s.phoneBalances,
          }),
        ),
      );
  }
}

Future<void> _pick(WidgetTester t, String button, String option) async {
  await _tap(t, find.byKey(ValueKey(button)));
  await t.tap(find.text(option).last);
  await _settle(t);
}

/// Every number written on the screen.
Set<num> _numbers(WidgetTester t) => {
      for (final w in t.widgetList<Text>(find.byType(Text)))
        for (final m in RegExp(r'\d[\d,]*(\.\d+)?').allMatches(w.data ?? w.textSpan?.toPlainText() ?? ''))
          num.parse(m[0]!.replaceAll(',', '')),
    };

num _number(String text) => num.parse(RegExp(r'\d[\d,]*(\.\d+)?').firstMatch(text)![0]!.replaceAll(',', ''));

void main() {
  const mini = PortalBranchOption(id: 'fathalla_202', name: 'فرع سموحة ميني (الإسكندرية)');

  // What the receipts of the fixture add up to, worked out by hand.
  final expected = {
    (PhonePage.indicators, false): ['7', '9', '3,921.35 ج.م', '28'],
    (PhonePage.receipts, false): ['7', '3,921.35 ج.م'],
    (PhonePage.sales, false): ['3,921.35 ج.م', '7', '9', '250 ج.م'],
    (PhonePage.balances, false): ['140', '8', '132'],
    (PhonePage.vouchers, false): ['66', '4', '62', '250 ج.م'],
    (PhonePage.stock, false): ['140', '8', '132'],
    (PhonePage.indicators, true): ['2', '2', '1,108 ج.م', '8'],
    (PhonePage.receipts, true): ['2', '1,108 ج.م'],
    (PhonePage.sales, true): ['1,108 ج.م', '2', '2', '100 ج.م'],
    (PhonePage.balances, true): ['40', '2', '38'],
    (PhonePage.vouchers, true): ['17', '1', '16', '100 ج.م'],
    (PhonePage.stock, true): ['40', '2', '38'],
  };

  Widget webOf(PhonePage page, _World w) => switch (page) {
        PhonePage.indicators =>
          CampaignReportsScreen(lockedCompanySlug: w.slug, lockedCompanyName: w.slug, initialEventId: w.id, isEmbedded: true),
        PhonePage.receipts =>
          InvoicesLogScreen(lockedCompanySlug: w.slug, lockedCompanyName: w.slug, initialEventId: w.id, isEmbedded: true),
        PhonePage.sales => DailyBranchSalesScreen(lockedCompanySlug: w.slug, initialEventId: w.id),
        PhonePage.balances => BranchStockBalancesScreen(
            lockedCompanySlug: w.slug, lockedCompanyName: w.slug, initialEventId: w.id, isEmbedded: true, isReadOnly: true),
        PhonePage.vouchers => CompanyVouchersReportScreen(
            lockedCompanySlug: w.slug, lockedCompanyName: w.slug, initialEventId: w.id, isEmbedded: true),
        PhonePage.stock => CompanyPrizesStockReportScreen(
            lockedCompanySlug: w.slug, lockedCompanyName: w.slug, initialEventId: w.id, isEmbedded: true),
      };

  group('the same numbers', () {
    for (final page in PhonePage.values) {
      for (final branch in [null, mini]) {
        testWidgets('${page.name}, branch ${branch?.id}: web, receipts and ready totals', (t) async {
          final original = FlutterError.onError;
          FlutterError.onError = (d) {
            // Old web rows overflow with the wide test font.
            if (!d.toString().contains('A RenderFlex overflowed by')) original?.call(d);
          };
          addTearDown(() => FlutterError.onError = original);

          Future<List<String>> phone({required bool summary}) async {
            final w = _World();
            await w.campaign(w.id, receipts: !summary, docs: summary, ready: summary ? true : null);
            await _openPhone(t, w);
            await _page(t, page);
            if (!summary) await _tap(t, find.byKey(ValueKey(E2eIds.companyLoad(w.id))));
            if (branch != null) await _pick(t, E2eIds.companyBranch, branch.name);
            final out = _figures(t).values.toList();
            if (branch != null) {
              expect(find.text(_ar.portalBranchUnknownAccepted(1)), findsOneWidget);
            }
            await t.pumpWidget(const SizedBox());
            return out;
          }

          final fromReceipts = await phone(summary: false);
          expect(fromReceipts, expected[(page, branch != null)]);
          expect(await phone(summary: true), fromReceipts);

          final w = _World();
          await w.campaign(w.id);
          _size(t, const Size(1400, 6000));
          await t.pumpWidget(w.web(webOf(page, w), branch));
          await _settle(t);
          if (page == PhonePage.receipts) {
            // The web page opens on today.
            await t.tap(find.textContaining('كل الأيام').hitTestable().first);
            await _settle(t);
          }
          final web = _numbers(t);
          for (final (i, f) in fromReceipts.indexed) {
            // The web report has no gifts: they are the ones of its sales page.
            if (page == PhonePage.indicators && i == 1) continue;
            // Some web cards write one decimal.
            final n = _number(f), short = num.parse(n.toStringAsFixed(1));
            expect(web.contains(n) || web.contains(short), isTrue, reason: '$f of ${page.name} not in $web');
          }
          await t.pumpWidget(const SizedBox());
        });
      }
    }
  });

  testWidgets('the upload day is Cairo\'s on any phone, in the number and in the list', (t) async {
    final w = _World();
    await w.campaign(w.id, receipts: true, docs: false, ready: false);
    final all = (await w.db.collection('receipts_transactions').get()).docs;
    // 23 December in Cairo: the first and the last minute, given in UTC.
    final inside = [DateTime.utc(2026, 12, 22, 22), DateTime.utc(2026, 12, 23, 21, 59)];
    final outside = [DateTime.utc(2026, 12, 22, 21, 59), DateTime.utc(2026, 12, 23, 22)];
    final accepted = [for (final d in all) if (d.data()['status'] == 'accepted') d.reference];
    for (final d in all) {
      await d.reference.update({'timestamp': Timestamp.fromDate(DateTime.utc(2026, 12, 20, 12))});
    }
    for (final (i, at) in [...inside, ...outside].indexed) {
      await accepted[i].update({'timestamp': Timestamp.fromDate(at)});
    }
    await _openPhone(t, w);
    final data = CompanyPhoneData(
      ProviderScope.containerOf(t.element(find.byType(CompanyPhonePage))),
      companySlug: w.slug,
      onChanged: () {},
    );
    await _settle(t);
    final event = data.events.single;
    data.show([event]);
    data.loadReceipts(event.id);
    for (final need in CampaignNeed.values) {
      data.stateOf(event.id, need);
    }
    await _settle(t);
    final day = DateTime(2026, 12, 23);
    expect(data.uploads(event, day: day).accepted, 2);
    final listed = (await data.receiptsQuery(eventId: event.id, day: day).get()).docs;
    expect({for (final d in listed) d.id}, {accepted[0].id, accepted[1].id});
    data.dispose();
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('one day: the printed day, and the upload day for the receipts', (t) async {
    final w = _World();
    await w.campaign(w.id, receipts: false, docs: true, ready: true);
    await _openPhone(t, w);
    final data = CompanyPhoneData(
      ProviderScope.containerOf(t.element(find.byType(CompanyPhonePage))),
      companySlug: w.slug,
      onChanged: () {},
    );
    await _settle(t);
    final event = data.events.single;
    data.show([event]);
    for (final need in CampaignNeed.values) {
      data.stateOf(event.id, need);
    }
    await _settle(t);
    // Printed on 22, uploaded on 23.
    expect(data.report(event, day: '2026-12-22', isAr: true).totalSalesVolume, 925);
    expect(data.uploads(event, day: DateTime(2026, 12, 22)).sales, 507);
    expect(data.uploads(event, day: DateTime(2026, 12, 23)).accepted, 3);
    data.dispose();
    await t.pumpWidget(const SizedBox());
  });

  group('what is downloaded', () {
    testWidgets('no page asks for all the receipts by itself', (t) async {
      final w = _World();
      await w.campaign(w.id, ready: false, copies: 9);
      await _openPhone(t, w);
      expect(find.text(_ar.phoneNeedsReceipts), findsOneWidget);
      for (final page in PhonePage.values) {
        await _page(t, page);
        expect(find.byKey(ValueKey(E2eIds.companyLoad(w.id))), findsOneWidget, reason: page.name);
      }
      expect(w.source.largest, lessThanOrEqualTo(50));
      await _page(t, PhonePage.receipts);
      expect(w.source.largest, 50);

      // Older ones are a tap away, then the whole campaign is another.
      await _tap(t, find.byKey(const ValueKey('phone_older')));
      expect(w.source.largest, 72);
      expect(find.byKey(const ValueKey('phone_older')), findsNothing);
      await _tap(t, find.byKey(ValueKey(E2eIds.companyLoad(w.id))));
      expect(_figures(t)[_ar.phoneAccepted], '63');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('all campaigns: the total waits until every campaign is ready', (t) async {
      final w = _World();
      final other = '${w.id}b';
      await w.campaign(w.id, receipts: false, docs: true, ready: true);
      await w.campaign(other, name: 'حملة تانية', ready: false, active: false);
      await _openPhone(t, w);
      // It opens on the running campaign.
      expect(_figures(t)[_ar.phoneAccepted], '7');
      await _pick(t, E2eIds.companyCampaign, _ar.phoneAllCampaigns);
      final total = find.byKey(const ValueKey('phone_total'));
      expect(_figures(t, of: total).values.toSet(), {'…'});
      expect(_campaignRows(t, w.id)[_ar.phoneAccepted], '7');
      expect(_campaignRows(t, other), isEmpty);

      await _tap(t, find.byKey(ValueKey(E2eIds.companyLoad(other))));
      expect(_campaignRows(t, other)[_ar.phoneAccepted], '7');
      expect(_figures(t, of: total)[_ar.phoneAccepted], '14');
      expect(_figures(t, of: total)[_ar.phoneSales], '7,842.7 ج.م');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a settled campaign counts its balances from the receipts', (t) async {
      final w = _World();
      await w.campaign(w.id, docs: true, ready: true);
      await w.db.collection('campaign_stock_settlements').doc('s1').set({
        'campaignId': w.id,
        'companySlug': w.slug,
        'settledAt': Timestamp.fromDate(DateTime(2026, 12, 22)),
      });
      await _openPhone(t, w);
      await _page(t, PhonePage.balances);
      expect(find.byKey(ValueKey(E2eIds.companyLoad(w.id))), findsOneWidget);
      await _tap(t, find.byKey(ValueKey(E2eIds.companyLoad(w.id))));
      // Only what was given after the settlement.
      expect(_figures(t)[_ar.phoneGivenOut], '4');
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('refused by the server: a message and a retry, never a zero', (t) async {
      final w = _World();
      await w.campaign(w.id, docs: true, ready: true);
      w.source.refused.add('daily_campaign_branch_sales');
      await _openPhone(t, w);
      expect(find.text(_ar.phoneFailed), findsWidgets);
      expect(find.byType(PhoneFigureCards), findsNothing);
      w.source.refused.clear();
      await _tap(t, find.text(_ar.repSignInRetry).first);
      expect(_figures(t)[_ar.phoneAccepted], '7');
      await t.pumpWidget(const SizedBox());
    });
  });

  testWidgets('no internet: the saved numbers show and say they are saved', (t) async {
    final w = _World();
    await w.campaign(w.id, docs: true, ready: true);
    w.source.offline = true;
    await _openPhone(t, w);
    expect(find.text(_ar.repStockSaved), findsOneWidget);
    expect(_figures(t)[_ar.phoneAccepted], '7');
    await t.pump(const Duration(seconds: 11));
    expect(find.text(_ar.phoneSlow), findsOneWidget);
    await _tap(t, find.text(_ar.phoneRefresh));
    expect(find.text(_ar.phoneFailed), findsOneWidget);
    expect(_figures(t)[_ar.phoneAccepted], '7');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a token that may edit still finds nothing to edit here', (t) async {
    final w = _World(access: 'ops');
    await w.campaign(w.id, docs: true, ready: true);
    await _openPhone(t, w);
    for (final page in PhonePage.values) {
      await _page(t, page);
      expect(find.byType(EditableText), findsNothing, reason: page.name);
    }
    await t.pumpWidget(const SizedBox());
  });

  group('what the session may see', () {
    for (final locked in [true, false]) {
      testWidgets('a session of ${locked ? 'one campaign: only it' : 'the company: all of it'}', (t) async {
        final w = _World(locked: locked ? 'camp${_runs + 1}' : null);
        final other = '${w.id}b';
        await w.campaign(w.id, receipts: true, docs: true, ready: true);
        await w.campaign(other, name: 'حملة تانية', docs: true, ready: true, start: DateTime(2026, 12));
        await w.db.collection('gift_stock_movements').doc('m1').set({'companySlug': w.slug});
        await _openPhone(t, w);
        for (final page in PhonePage.values) {
          await _page(t, page);
        }
        // With ep_lock the server refuses any query that could return the
        // other campaign; without it, nothing of it may be asked for either.
        final others = w.source.given.where((p) => p.contains(other));
        if (locked) {
          expect(others, isEmpty);
          expect(find.byKey(const ValueKey(E2eIds.companyCampaign)), findsNothing);
        } else {
          expect(others, contains('events/$other'));
        }
        expect(w.source.given.where((p) => p.startsWith('gift_stock_movements')), isEmpty);
        await t.pumpWidget(const SizedBox());
      });
    }

    testWidgets('nothing is asked for when the session cannot be read', (t) async {
      final w = _World();
      await w.campaign(w.id);
      await w.auth.signOut();
      await _openPhone(t, w);
      expect(find.text(_ar.phoneFailed), findsOneWidget);
      expect(w.source.given, isEmpty);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('a stopped portal shows a message and no numbers', (t) async {
      final w = _World();
      await w.campaign(w.id);
      await w.db.collection('events').doc(w.id).update({'isManagerActive': false});
      await _openPhone(t, w);
      expect(find.text(_ar.phoneSuspended), findsOneWidget);
      expect(find.byType(PhoneFigureCards), findsNothing);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('another company never starts from the last one\'s numbers', (t) async {
      final a = _World();
      await a.campaign('same', docs: false);
      await _openPhone(t, a);
      await _tap(t, find.byKey(const ValueKey('e2e-company-load-same')));
      expect(_figures(t)[_ar.phoneSales], '3,921.35 ج.م');
      await t.pumpWidget(const SizedBox());

      // The same campaign id, and a server that does not answer yet.
      final b = _World(scale: 1.01);
      await b.campaign('same');
      b.source.held.addAll(['events', 'receipts_transactions']);
      await _openPhone(t, b);
      expect(find.byType(PhoneFigureCards), findsNothing);
      b.source.held.clear();
      await t.pumpWidget(const SizedBox());
      await _openPhone(t, b);
      await _tap(t, find.byKey(const ValueKey('e2e-company-load-same')));
      expect(_figures(t)[_ar.phoneSales], isNot('3,921.35 ج.م'));
      await t.pumpWidget(const SizedBox());
    });
  });

  testWidgets('a receipt opens with its customer, reason and nothing to press', (t) async {
    final w = _World();
    await w.campaign(w.id, docs: true, ready: true);
    await _openPhone(t, w);
    await _page(t, PhonePage.receipts);
    await _tap(t, find.text(_ar.phoneRefused));
    await _tap(t, find.byKey(ValueKey('phone_receipt_${w.id}-0-5')));
    expect(find.textContaining('01000000009'), findsOneWidget);
    expect(find.textContaining('أقل من الحد الأدنى'), findsOneWidget);
    expect(find.byWidgetPredicate((x) => '${x.runtimeType}'.contains('FilledButton')), findsNothing);
    // The phone's back closes the receipt, not the app.
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.text(_ar.phoneOlder), findsNothing);
    expect(find.byKey(const ValueKey('phone_back')), findsNothing);
    expect(find.byType(CompanyPhonePage), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a page from the menu opens over the tab, and back returns to it', (t) async {
    final w = _World();
    await w.campaign(w.id, docs: true, ready: true);
    await _openPhone(t, w);
    await _page(t, PhonePage.receipts);
    await _tap(t, find.byKey(ValueKey('phone_receipt_${w.id}-0-1')));
    // From an open receipt: the receipt closes, so one back is enough.
    await _page(t, PhonePage.vouchers);
    expect(find.text(_ar.phoneVouchers), findsOneWidget);
    await _page(t, PhonePage.stock);
    expect(find.text(_ar.phoneStock), findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(find.byKey(const ValueKey('phone_back')), findsNothing);
    expect(find.byKey(ValueKey('phone_receipt_${w.id}-0-1')), findsOneWidget);
    // The bar leaves a menu page too.
    await _page(t, PhonePage.stock);
    await _page(t, PhonePage.sales);
    expect(w.extra.value, isNull);
    expect(find.byKey(const ValueKey('phone_back')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the menu opens vouchers and stock, and back closes the menu before the page', (t) async {
    final w = _World();
    await w.campaign(w.id, docs: true, ready: true);
    await _openPhone(t, w, framed: true, size: const Size(390, 844));
    final menu = _id(E2eIds.repMenu);
    final back = find.byKey(const ValueKey('phone_back'));
    expect(find.text('شركة النور'), findsOneWidget);
    for (final id in [E2eIds.companyVouchers, E2eIds.companyStock]) {
      await _tap(t, menu);
      await _tap(t, _id(id));
      expect(back, findsOneWidget, reason: id);
      expect(_id(id), findsNothing, reason: 'the menu closed');
    }
    await _tap(t, menu);
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(_id(E2eIds.companyStock), findsNothing);
    expect(back, findsOneWidget);
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(back, findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a campaign that was deleted says so, and no other takes its place', (t) async {
    final w = _World();
    await w.campaign(w.id, docs: true, ready: true);
    await w.campaign('${w.id}b', name: 'حملة تانية', docs: true, ready: true, start: DateTime(2026, 12));
    await _openPhone(t, w);
    await w.db.collection('events').doc(w.id).delete();
    await t.pump(const Duration(seconds: 11));
    await _settle(t);
    expect(find.text(_ar.phoneCampaignGone), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  test('the phone files reach no web page, no writing and no default Firebase app', () {
    final folder = Directory('lib/features/company_portal/presentation/phone');
    final files = [
      ...folder.listSync().whereType<File>(),
      File('lib/features/company_portal/domain/company_phone_data.dart'),
    ];
    expect(files.length, greaterThan(4));
    for (final f in files) {
      final text = f.readAsStringSync();
      for (final import in RegExp("import '([^']+)'").allMatches(text).map((m) => m[1]!)) {
        expect(import, isNot(matches('_screen.dart|admin/presentation|validation/')), reason: f.path);
      }
      expect(
        text,
        isNot(matches(RegExp(
          r'\.instance\b|scoped(Firestore|Functions|Auth|Storage)|\.(update|delete|add)\(\{|\.set\(|httpsCallable|updateBranchAllocations|runTransaction|\.batch\(',
        ))),
        reason: f.path,
      );
    }
  });

  for (final (language, dark) in [('ar', false), ('en', false), ('hi', false), ('ar', true)]) {
    final shots = Platform.environment['TAG326_SHOTS'];
    testWidgets('every page fits a 320 phone with large text, $language${dark ? ' dark' : ''}', (t) async {
      // The test font is much wider than the app's.
      await t.runAsync(() => _loadFonts(icons: shots != null));
      final w = _World();
      final s = AppStrings(language);
      await w.campaign(w.id, docs: true, ready: true);
      await w.campaign('${w.id}b', name: 'حملة تانية', ready: false, start: DateTime(2026, 12));
      if (dark) {
        t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      }
      t.platformDispatcher.textScaleFactorTestValue = shots == null || language != 'ar' ? 1.3 : 1;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await _openPhone(t, w, language: language, size: Size(language == 'ar' ? 360 : 320, 780), framed: true);
      Future<void> shot(String name) async {
        expect(t.takeException(), isNull, reason: name);
        if (language != 'ar') {
          // Names, campaigns and refusal reasons are data and stay as they are.
          for (final x in t.widgetList<Text>(find.byType(Text))) {
            final text = x.data ?? '';
            if (RegExp('[\u0621-\u064A]').hasMatch(text)) {
              expect('${jsonEncode(_fixture)}حملة تانية شركة النور سارة محمود العربية', contains(text.split(' ').first), reason: text);
            }
          }
        }
        if (shots == null) return;
        await t.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
        });
        await t.pump();
        await t.runAsync(() async {
          final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
          final image = await layer.toImage(Offset.zero & t.view.physicalSize, pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$shots/$language${dark ? '-dark' : ''}-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      final bar = find.byWidgetPredicate((x) => x.runtimeType.toString() == 'NavigationBar');
      Future<void> tab(String label) => _tap(t, find.descendant(of: bar, matching: find.text(label)));
      await shot('1-indicators');
      await _pick(t, E2eIds.companyCampaign, s.phoneAllCampaigns);
      await shot('2-all-campaigns');
      await _pick(t, E2eIds.companyCampaign, 'مهرجان النور');
      await _tap(t, find.byKey(const ValueKey(E2eIds.companyBranch)));
      await shot('3-branches');
      await t.binding.handlePopRoute();
      await _settle(t);
      await tab(s.phoneReceipts);
      await shot('4-receipts');
      await _tap(t, find.byKey(ValueKey('phone_receipt_${w.id}-0-1')));
      await shot('5-receipt');
      await _tap(t, find.byKey(const ValueKey('phone_back')));
      await tab(s.phoneSales);
      await shot('6-sales');
      await tab(s.phoneBalances);
      await shot('7-balances');
      final menu = _id(E2eIds.repMenu);
      for (final (name, id) in [('8-vouchers', E2eIds.companyVouchers), ('9-stock', E2eIds.companyStock)]) {
        await _tap(t, menu);
        await _tap(t, _id(id));
        await shot(name);
        await _tap(t, find.byKey(const ValueKey('phone_back')));
      }
      await _tap(t, menu);
      await shot('0-menu');
      await t.pumpWidget(const SizedBox());
    });
  }
}

Future<void> _loadFonts({required bool icons}) async {
  Future<void> load(String name, String path) =>
      (FontLoader(name)..addFont(File(path).readAsBytes().then(ByteData.sublistView))).load();
  for (final f in ['Cairo', 'Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700', 'Roboto']) {
    await load(f, 'assets/fonts/cairo/Cairo-Variable.ttf');
  }
  if (!icons) return;
  await load(
    'MaterialIcons',
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}
