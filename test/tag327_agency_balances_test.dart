// TAG-327: the ad agency in the phone app: the numbers of one company, and
// changing the balances of one campaign without losing or doubling a gift.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/core/design/m3_scope.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/core/widgets/tashil_gift_logo.dart';
import 'package:al_mraay/features/app_account/domain/account_models.dart';
import 'package:al_mraay/features/app_account/presentation/account_screens.dart';
import 'package:al_mraay/features/app_account/presentation/company_frame.dart';
import 'package:al_mraay/features/company_portal/domain/balance_editor.dart';
import 'package:al_mraay/features/company_portal/presentation/phone/phone_balance_edit.dart';
import 'package:al_mraay/features/company_portal/presentation/phone/phone_parts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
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

/// Firestore as the page sees it. [offline]: only the copy on the phone.
/// [frozen]: the live campaign stopped coming, as on a slow network.
class _Source extends LiveQuerySource {
  bool offline = false;
  bool frozen = false;
  final given = <String>{};

  @override
  Stream<QuerySnapshot> watch(Query query) => query.snapshots().asyncExpand((s) async* {
        if (frozen && s.docs.any((d) => d.reference.parent.id == 'events')) return;
        given.addAll([for (final d in s.docs) d.reference.path]);
        yield offline ? _Saved(s.docs) : s;
      });

  @override
  Future<QuerySnapshot> fetchFromServer(Query query) => offline
      ? Future.error(FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'))
      : query.get();
}

class _Result<T> extends Fake implements HttpsCallableResult<T> {
  @override
  T get data => const {'success': true} as T;
}

/// What `updateBranchAllocations` does with the changed cells.
class _Callable extends Fake implements HttpsCallable {
  _Callable(this.server);
  final _Server server;

  @override
  Future<HttpsCallableResult<T>> call<T>([dynamic parameters]) async {
    await server.receive(parameters);
    return _Result<T>();
  }
}

class _Server extends Fake implements FirebaseFunctions {
  _Server(this.db);
  final FakeFirebaseFirestore db;
  final calls = <Map<String, dynamic>>[];

  /// Thrown before anything is written.
  Object? refusal;

  /// It is written, and the answer never reaches the phone.
  bool loseAnswer = false;
  Completer<void>? hold;

  @override
  HttpsCallable httpsCallable(String name, {HttpsCallableOptions? options}) {
    expect(name, 'updateBranchAllocations');
    return _Callable(this);
  }

  Future<void> receive(dynamic parameters) async {
    calls.add(jsonDecode(jsonEncode(parameters)) as Map<String, dynamic>);
    await hold?.future;
    if (refusal case final r?) throw r;
    final sent = (calls.last['events'] as List).single as Map<String, dynamic>;
    await write(sent['eventId'] as String, [for (final e in sent['edits'] as List) e as Map<String, dynamic>]);
    if (loseAnswer) throw FirebaseFunctionsException(message: 'UNAVAILABLE', code: 'unavailable');
  }

  Future<void> write(String eventId, List<Map<String, dynamic>> edits) async {
    final ref = db.collection('events').doc(eventId);
    final data = (await ref.get()).data()!;
    final rows = [for (final r in data['allocatedPrizes'] as List) Map<String, dynamic>.from(r as Map)];
    for (final e in edits) {
      var row = rows.where((r) => r['giftId'] == e['giftId'] && r['branchId'] == e['branchId']).firstOrNull;
      final stored = (row?['allocatedQuantity'] as num?)?.toInt() ?? 0;
      if (stored == e['to']) continue;
      if (stored != e['from']) {
        throw FirebaseFunctionsException(
          message: 'الرصيد اتغيّر',
          code: 'failed-precondition',
          details: {'reason': 'balance_changed'},
        );
      }
      if (row == null) rows.add(row = {...e, 'remainingQuantity': 0});
      row['remainingQuantity'] = (row['remainingQuantity'] as num) + (e['to'] as num) - stored;
      row['allocatedQuantity'] = e['to'];
    }
    await ref.update({'allocatedPrizes': rows, 'stockRev': ((data['stockRev'] as num?) ?? 0) + 1});
  }
}

var _runs = 0;

class _World {
  _World({this.slug = 'noor', this.access = 'ops', this.locked});

  final String slug;
  final String access;
  final String? locked;
  final String id = 'agency${++_runs}';
  final db = FakeFirebaseFirestore();
  final source = _Source();
  late final server = _Server(db);
  final extra = AccountExtra(null);

  /// The token may say something else than the open company.
  late String tokenSlug = slug;

  late final auth = MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(
      uid: 'person-1',
      customClaim: {'role': 'partner', 'companySlug': tokenSlug, 'partnerAccess': access, 'lockedEventId': ?locked},
    ),
  );

  late final open = OpenAccount(
    personId: 'p1',
    personName: 'سارة محمود',
    company: AccountCompany(slug: slug, name: 'شركة $slug', role: 'agency_ops', access: access, eventId: locked ?? ''),
  );

  Future<void> campaign(String id, {String? name, DateTime? start, Map<String, dynamic> more = const {}}) async {
    await db.collection('events').doc(id).set({
      ..._fixture['campaign'] as Map<String, dynamic>,
      'eventName': ?name,
      'companySlug': slug,
      'targetCompany': slug,
      'isActive': true,
      'isAgencyActive': true,
      'startDate': Timestamp.fromDate(start ?? DateTime(2026, 12, 19)),
      ...more,
    });
    for (final g in _fixture['gifts'] as List) {
      await db.collection('company_gifts').doc('${g['id']}').set({...g as Map<String, dynamic>, 'companySlug': slug});
    }
    for (final e in (_fixture['docs'] as Map<String, dynamic>).entries) {
      await db.collection('daily_campaign_branch_sales').doc('$id-${e.key}').set(
        {...e.value as Map<String, dynamic>, 'campaignId': id, 'companySlug': slug},
      );
    }
    for (final (i, r) in (_fixture['receipts'] as List).indexed) {
      await db.collection('receipts_transactions').doc('$id-$i').set({
        ...r as Map<String, dynamic>,
        'campaignId': id,
        'companySlug': slug,
        'timestamp': Timestamp.fromDate(DateTime.parse(r['timestamp'] as String)),
      });
    }
    await db
        .collection('daily_campaign_branch_sales')
        .doc('state_$id')
        .set({'campaignId': id, 'companySlug': slug, 'kind': 'state', 'ready': true});
  }

  Future<int?> stored(String branch, String gift) async {
    final rows = (await db.collection('events').doc(id).get()).data()!['allocatedPrizes'] as List;
    final row = rows.where((r) => r['branchId'] == branch && r['giftId'] == gift).firstOrNull;
    return (row?['allocatedQuantity'] as num?)?.toInt();
  }

  /// The providers of the account's own Firebase app, over the rep's.
  Widget app({String language = 'ar', FirebaseFunctions? rep}) => ProviderScope(
        key: UniqueKey(),
        overrides: [if (rep != null) firebaseFunctionsProvider.overrideWithValue(rep)],
        child: UncontrolledProviderScope(
          container: ProviderContainer(
            overrides: [
              firestoreProvider.overrideWithValue(db),
              firebaseAuthProvider.overrideWithValue(auth),
              firebaseFunctionsProvider.overrideWithValue(server),
              liveQuerySourceProvider.overrideWithValue(source),
              localeProvider.overrideWith((ref) => Locale(language)),
            ],
          ),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4))),
            darkTheme: ThemeData(
              colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4), brightness: Brightness.dark),
            ),
            locale: Locale(language),
            supportedLocales: const [Locale('ar'), Locale('en'), Locale('hi')],
            localizationsDelegates: [
              WesternDigitsMaterialLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: AppLogoScope(
              asset: 'assets/branding/rep_app_logo.png',
              child: RepAppScope(
                child: M3Scope(
                  child: CompanyFrame(
                    open: open,
                    onSwitch: () {},
                    onSignOut: () {},
                    onDelete: () {},
                    page: (e) => accountScreen(open, extra: e),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

Finder _id(String id) => find.byKey(ValueKey(id));
Finder _text(String s) => find.text(s);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await _settle(t);
}

Future<void> _tab(WidgetTester t, String label) => _tap(
      t,
      find.descendant(
        of: find.byWidgetPredicate((w) => w.runtimeType.toString() == 'NavigationBar'),
        matching: find.text(label),
      ),
    );

Future<void> _open(WidgetTester t, _World w, {FirebaseFunctions? rep, String language = 'ar', Size size = const Size(400, 3000)}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(w.app(rep: rep, language: language));
  await _settle(t);
  await _tab(t, AppStrings(language).phoneBalances);
}

String _cell(_World w, String branch, String gift) => '${w.id}|id:$branch|$gift';

Future<void> _branch(WidgetTester t, String name) =>
    _tap(t, find.descendant(of: _id('phone_branch_$name'), matching: _text(name)).first);

const _smouha = 'فرع سموحة (الإسكندرية)';
const _mini = 'فرع سموحة ميني (الإسكندرية)';

Future<void> _type(WidgetTester t, String cell, String number) async {
  await _tap(t, _id(E2eIds.quotaNumber(cell)));
  await t.enterText(_id(E2eIds.quotaField), number);
  await _settle(t);
}

Future<void> _done(WidgetTester t) => _tap(t, _id(E2eIds.quotaDone));

Future<void> _saveAll(WidgetTester t) async {
  await _tap(t, _id(E2eIds.quotaSave));
  await _tap(t, _id(E2eIds.quotaConfirm));
}

/// The number between − and +.
String _shown(WidgetTester t, String cell) => t
    .widget<Text>(find.descendant(of: _id(E2eIds.quotaNumber(cell)), matching: find.byType(Text)).last)
    .data!
    .replaceAll(RegExp('[\u2066-\u2069]'), '');

String _note(WidgetTester t) => t.widget<Text>(_id('balances_note')).data!;

Future<void> _close(WidgetTester t) => t.pumpWidget(const SizedBox());

void main() {
  testWidgets('one cell changes: the confirmation lists it, and only it is sent', (t) async {
    final w = _World();
    await w.campaign(w.id);
    await _open(t, w);
    await _branch(t, _smouha);
    final cell = _cell(w, 'fathalla_201', 'g1');
    expect(_shown(t, cell), '40');
    await _tap(t, _id(E2eIds.quotaMore(cell)));
    await _tap(t, _id(E2eIds.quotaMore(cell)));
    expect(_shown(t, cell), '42');
    expect(await w.stored('fathalla_201', 'g1'), 40, reason: 'nothing is written before the save');

    await _tap(t, _id(E2eIds.quotaSave));
    for (final text in ['شركة noor', 'مهرجان النور', _ar.agencyYourName]) {
      expect(_text(text), findsWidgets, reason: text);
    }
    final row = t.widget<PhoneRow>(find.byType(PhoneRow).last);
    expect((row.name, row.value), ('كوب', _ar.agencyFromTo(phoneNumber(40), phoneNumber(42))));
    await _tap(t, _id(E2eIds.quotaConfirm));

    expect(w.server.calls.single, {
      'action': 'bulk',
      'companySlug': 'noor',
      'events': [
        {
          'eventId': w.id,
          'edits': [
            {
              'giftId': 'g1', 'name': 'كوب', 'giftType': 'product', 'unitValue': 0,
              'branchId': 'fathalla_201', 'branchName': _smouha, 'from': 40, 'to': 42,
            },
          ],
        },
      ],
    });
    expect(_note(t), _ar.agencySaved);
    expect(_shown(t, cell), '42');
    expect(_id(E2eIds.quotaSave), findsNothing);
    await _close(t);
  });

  testWidgets('a gift the branch never had, a typed number, and never below what was given', (t) async {
    final w = _World();
    await w.campaign(w.id);
    await _open(t, w);
    await _branch(t, _smouha);
    final given = _cell(w, 'fathalla_201', 'g1'), none = _cell(w, 'fathalla_201', 'v100');
    expect(_shown(t, none), '0');
    await _type(t, given, '1');
    expect(find.textContaining('مينفعش أقل من المنصرف'), findsOneWidget);
    await t.tap(_id(E2eIds.quotaDone), warnIfMissed: false);
    await _settle(t);
    expect(_id(E2eIds.quotaField), findsOneWidget, reason: 'it does not close on a wrong number');
    // Arabic digits, as the phone's keyboard may write them.
    await t.enterText(_id(E2eIds.quotaField), '٥٠');
    await _settle(t);
    await _done(t);
    expect(_shown(t, given), '50');
    await _type(t, none, '7');
    await _done(t);
    await _saveAll(t);
    expect(await w.stored('fathalla_201', 'g1'), 50);
    expect(await w.stored('fathalla_201', 'v100'), 7);
    await _close(t);
  });

  testWidgets('somebody else changed the cell first: nothing saved, the new number shows, the person decides', (t) async {
    final w = _World();
    await w.campaign(w.id);
    await _open(t, w);
    await _branch(t, _smouha);
    final cell = _cell(w, 'fathalla_201', 'g1');
    await _type(t, cell, '45');
    await _done(t);
    // The live copy is late, so the phone still believes in 40.
    w.source.frozen = true;
    await w.server.write(w.id, [{'giftId': 'g1', 'branchId': 'fathalla_201', 'from': 40, 'to': 60}]);
    await _settle(t);
    await _saveAll(t);
    expect(_note(t), _ar.agencyChanged);
    expect(await w.stored('fathalla_201', 'g1'), 60);
    expect(_text(_ar.agencyMoved(phoneNumber(40), phoneNumber(60))), findsOneWidget);
    expect(_shown(t, cell), '45');
    // Saving again is from the number of now.
    w.source.frozen = false;
    await _saveAll(t);
    expect(((w.server.calls.last['events'] as List).single['edits'] as List).single['from'], 60);
    expect(await w.stored('fathalla_201', 'g1'), 45);
    await _close(t);
  });

  testWidgets('a number that changes under the open confirmation is not saved over', (t) async {
    final w = _World();
    await w.campaign(w.id);
    await _open(t, w);
    await _branch(t, _smouha);
    await _type(t, _cell(w, 'fathalla_201', 'g1'), '45');
    await _done(t);
    await _tap(t, _id(E2eIds.quotaSave));
    await w.server.write(w.id, [{'giftId': 'g1', 'branchId': 'fathalla_201', 'from': 40, 'to': 60}]);
    await _settle(t);
    await _tap(t, _id(E2eIds.quotaConfirm));
    expect(w.server.calls, isEmpty);
    expect(_note(t), _ar.agencyChanged);
    await _close(t);
  });

  for (final written in [true, false]) {
    testWidgets('the answer was lost, ${written ? 'the save went through' : 'nothing was saved'}: the server says which', (t) async {
      final w = _World();
      await w.campaign(w.id);
      await _open(t, w);
      await _branch(t, _smouha);
      final cell = _cell(w, 'fathalla_201', 'g1');
      await _type(t, cell, '45');
      await _done(t);
      w.source.frozen = true;
      if (written) {
        w.server.loseAnswer = true;
      } else {
        w.server.refusal = TimeoutException('slow');
      }
      await _saveAll(t);
      expect(_note(t), written ? _ar.agencySaved : _ar.agencyLost);
      expect(_shown(t, cell), '45');
      expect(_id(E2eIds.quotaSave), written ? findsNothing : findsOneWidget);
      if (!written) {
        w.server.refusal = null;
        await _saveAll(t);
        expect(_note(t), _ar.agencySaved);
        expect(await w.stored('fathalla_201', 'g1'), 45);
      }
      await _close(t);
    });
  }

  testWidgets('the answer was lost and the server is out of reach: nothing can be changed before it answers', (t) async {
    final w = _World();
    await w.campaign(w.id);
    await _open(t, w);
    await _branch(t, _smouha);
    final cell = _cell(w, 'fathalla_201', 'g1');
    await _type(t, cell, '45');
    await _done(t);
    w.server.loseAnswer = true;
    w.source
      ..frozen = true
      ..offline = true;
    await _saveAll(t);
    expect(_note(t), _ar.agencyUnknown);
    expect(_id(E2eIds.quotaSave), findsNothing);
    await _tap(t, _id(E2eIds.quotaMore(cell)));
    expect(_shown(t, cell), '45');
    await _tap(t, _id(E2eIds.quotaCheck));
    expect(_note(t), _ar.agencyUnknown);
    w.source.offline = false;
    await _tap(t, _id(E2eIds.quotaCheck));
    expect(_note(t), _ar.agencySaved);
    expect(w.server.calls, hasLength(1));
    await _close(t);
  });

  testWidgets('while a save runs nothing changes, and a second one cannot start', (t) async {
    final w = _World();
    await w.campaign(w.id);
    await _open(t, w);
    await _branch(t, _smouha);
    final cell = _cell(w, 'fathalla_201', 'g1');
    await _type(t, cell, '45');
    await _done(t);
    w.server.hold = Completer();
    await _saveAll(t);
    expect(_id(E2eIds.quotaSave), findsNothing);
    await _tap(t, _id(E2eIds.quotaMore(cell)));
    expect(_shown(t, cell), '45');
    w.server.hold!.complete();
    await _settle(t);
    expect(_note(t), _ar.agencySaved);
    expect(w.server.calls, hasLength(1));
    await _close(t);
  });

  testWidgets('a stopped person is told, and keeps nothing saved', (t) async {
    final w = _World();
    await w.campaign(w.id);
    await _open(t, w);
    await _branch(t, _smouha);
    await _type(t, _cell(w, 'fathalla_201', 'g1'), '45');
    await _done(t);
    w.server.refusal = FirebaseFunctionsException(
      message: 'x', code: 'permission-denied', details: {'reason': 'person_inactive'},
    );
    await _saveAll(t);
    expect(_note(t), _ar.agencyNotAllowed);
    expect(await w.stored('fathalla_201', 'g1'), 40);
    await _close(t);
  });

  testWidgets('no internet: the saved numbers show, and nothing can be changed', (t) async {
    final w = _World();
    await w.campaign(w.id);
    w.source.offline = true;
    await _open(t, w);
    expect(_text(_ar.agencyLocked), findsOneWidget);
    await _branch(t, _smouha);
    final cell = _cell(w, 'fathalla_201', 'g1');
    await _tap(t, _id(E2eIds.quotaMore(cell)));
    expect(_shown(t, cell), '40');
    await _tap(t, _id(E2eIds.quotaNumber(cell)));
    expect(_id(E2eIds.quotaField), findsNothing);
    await _close(t);
  });

  testWidgets('«عرض بس»: the same pages without any button to change', (t) async {
    final w = _World(access: 'read');
    await w.campaign(w.id);
    await _open(t, w);
    expect(find.byType(PhoneBalanceCards), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(_id('phone_branch_$_smouha'), findsOneWidget);
    expect(_text(_ar.phoneIndicators), findsNothing);
    // An open branch must not break the way back to the page.
    await _branch(t, _smouha);
    for (final tab in [_ar.phoneReceipts, _ar.phoneSales, _ar.phoneBalances]) {
      await _tab(t, tab);
      expect(find.byType(EditableText), findsNothing);
      expect(t.takeException(), isNull);
    }
    await _close(t);
  });

  testWidgets('typed numbers: other tabs and branches keep them, another campaign asks first', (t) async {
    final w = _World();
    final other = '${w.id}b';
    await w.campaign(w.id);
    await w.campaign(other, name: 'حملة تانية', start: DateTime(2026, 12));
    await _open(t, w);
    await _branch(t, _smouha);
    await _tap(t, _id(E2eIds.quotaMore(_cell(w, 'fathalla_201', 'g1'))));
    await _tab(t, _ar.phoneSales);
    expect(_id(E2eIds.quotaSave), findsNothing);
    await _tab(t, _ar.phoneBalances);
    await _tap(t, _id(E2eIds.companyBranch));
    await t.tap(_text(_mini).last);
    await _settle(t);
    expect(_id(E2eIds.quotaSave), findsOneWidget);

    Future<void> pick(String name, String answer) async {
      await _tap(t, _id(E2eIds.companyCampaign));
      await t.tap(_text(name).last);
      await _settle(t);
      expect(_text(_ar.accountUnsavedTitle), findsOneWidget);
      await _tap(t, _text(answer));
    }

    await pick('حملة تانية', _ar.accountKeepEditing);
    expect(_id(E2eIds.quotaSave), findsOneWidget);
    // The phone's back would close the app.
    await t.binding.handlePopRoute();
    await _settle(t);
    expect(_text(_ar.accountUnsavedTitle), findsOneWidget);
    await _tap(t, _text(_ar.accountKeepEditing));
    await pick(_ar.phoneAllCampaigns, _ar.accountDiscard);
    expect(_id(E2eIds.quotaSave), findsNothing);
    expect(_text(_ar.agencyPickOne), findsOneWidget);
    expect(find.byType(PhoneBalanceCards), findsNothing, reason: 'no editing of all campaigns together');
    await _close(t);
  });

  testWidgets('stock that all branches share is changed on the web only', (t) async {
    final w = _World();
    await w.campaign(w.id, more: {
      'isAllBranches': true, 'branchIds': <String>[], 'branchNames': <String>[],
      'allocatedPrizes': [
        {'giftId': 'g1', 'name': 'كوب', 'giftType': 'product', 'unitValue': 0, 'branchId': '', 'branchName': '', 'allocatedQuantity': 40, 'remainingQuantity': 37},
      ],
    });
    await _open(t, w);
    expect(_text(_ar.agencyWebOnly), findsOneWidget);
    expect(find.byType(PhoneBalanceCards), findsNothing);
    await _close(t);
  });

  testWidgets('a person of one campaign sees and asks for that one only', (t) async {
    final w = _World(locked: 'agency${_runs + 1}');
    final other = '${w.id}b';
    await w.campaign(w.id);
    await w.campaign(other, name: 'حملة تانية', start: DateTime(2026, 12, 25));
    await _open(t, w);
    for (final tab in [_ar.phoneReceipts, _ar.phoneSales, _ar.phoneBalances]) {
      await _tab(t, tab);
    }
    expect(w.source.given.where((p) => p.contains(other)), isEmpty);
    expect(_id(E2eIds.companyCampaign), findsNothing);
    await _branch(t, _smouha);
    await _tap(t, _id(E2eIds.quotaMore(_cell(w, 'fathalla_201', 'g1'))));
    await _saveAll(t);
    expect(_note(t), _ar.agencySaved);
    await _close(t);
  });

  testWidgets('the agency\'s switch of the campaign closes the pages, the brand\'s does not', (t) async {
    final w = _World();
    await w.campaign(w.id, more: {'isManagerActive': false});
    await _open(t, w);
    expect(find.byType(PhoneBalanceCards), findsOneWidget);
    await w.db.collection('events').doc(w.id).update({'isAgencyActive': false});
    await t.pump(const Duration(seconds: 11));
    await _settle(t);
    expect(_text(_ar.phoneSuspended), findsOneWidget);
    expect(find.byType(PhoneBalanceCards), findsNothing);
    await _close(t);
  });

  testWidgets('after a company switch a save goes to the new company, through its own session', (t) async {
    final a = _World(), b = _World(slug: 'zahra');
    final rep = _Server(a.db);
    await a.campaign(a.id);
    await b.campaign(b.id);
    await _open(t, a, rep: rep);
    await _branch(t, _smouha);
    await _tap(t, _id(E2eIds.quotaMore(_cell(a, 'fathalla_201', 'g1'))));
    await _open(t, b, rep: rep);
    expect(_id(E2eIds.quotaSave), findsNothing, reason: 'nothing of the first company is left');
    await _branch(t, _smouha);
    await _tap(t, _id(E2eIds.quotaMore(_cell(b, 'fathalla_201', 'g1'))));
    await _saveAll(t);
    expect(b.server.calls.single['companySlug'], 'zahra');
    expect(((b.server.calls.single['events'] as List).single as Map)['eventId'], b.id);
    expect([...a.server.calls, ...rep.calls], isEmpty);
    await _close(t);
  });

  testWidgets('a token of another company saves nothing', (t) async {
    final w = _World()..tokenSlug = 'zahra';
    await w.campaign(w.id);
    await _open(t, w);
    await _branch(t, _smouha);
    await _tap(t, _id(E2eIds.quotaMore(_cell(w, 'fathalla_201', 'g1'))));
    await _saveAll(t);
    expect(w.server.calls, isEmpty);
    expect(_note(t), _ar.agencyNotAllowed);
    await _close(t);
  });

  test('the editor sends no name, no branch list, and never the old call', () {
    final text = File('lib/features/company_portal/domain/balance_editor.dart').readAsStringSync();
    expect(text, isNot(matches(RegExp(
      r"performedBy|'branchNames'|updateBranchPrizeAllocation|CompanyGiftsService|\.instance\b|scoped(Firestore|Functions|Auth)",
    ))));
    expect(BalanceNote.values, contains(BalanceNote.unknown));
  });

  for (final (language, dark) in [('ar', false), ('en', false), ('hi', false), ('ar', true)]) {
    final shots = Platform.environment['TAG327_SHOTS'];
    testWidgets('the agency pages fit a small phone with large text, $language${dark ? ' dark' : ''}', (t) async {
      await t.runAsync(() => _loadFonts(icons: shots != null));
      final w = _World();
      final s = AppStrings(language);
      await w.campaign(w.id);
      await w.campaign('${w.id}b', name: 'حملة تانية', start: DateTime(2026, 12));
      if (dark) {
        t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
      }
      t.platformDispatcher.textScaleFactorTestValue = shots == null || language != 'ar' ? 1.3 : 1;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      Future<void> shot(String name) async {
        expect(t.takeException(), isNull, reason: name);
        if (language != 'ar') {
          for (final x in t.widgetList<Text>(find.byType(Text))) {
            final text = x.data ?? '';
            if (RegExp('[\u0621-\u064A]').hasMatch(text)) {
              expect('${jsonEncode(_fixture)}حملة تانية شركة سارة محمود العربية', contains(text.split(' ').first), reason: text);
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

      await _open(t, w, language: language, size: Size(language == 'ar' ? 360 : 320, 780));
      await shot('2-balances');
      await _branch(t, _smouha);
      final cup = _cell(w, 'fathalla_201', 'g1');
      await t.ensureVisible(_id(E2eIds.quota(cup)));
      await _type(t, cup, '55');
      await shot('3-type-number');
      await _done(t);
      await _tap(t, _id(E2eIds.quotaMore(_cell(w, 'fathalla_201', 'v50'))));
      await shot('4-changed');
      await _tap(t, _id(E2eIds.quotaSave));
      await shot('5-confirm');
      w.source.frozen = true;
      await w.server.write(w.id, [{'giftId': 'g1', 'branchId': 'fathalla_201', 'from': 40, 'to': 60}]);
      await _tap(t, _id(E2eIds.quotaConfirm));
      expect(_note(t), s.agencyChanged);
      await t.ensureVisible(_id(E2eIds.quota(cup)));
      await _settle(t);
      await shot('6-changed-elsewhere');
      await _saveAll(t);
      expect(_note(t), s.agencySaved);
      await shot('7-saved');
      await _tab(t, s.phoneReceipts);
      await shot('1-receipts');
      await _tab(t, s.phoneSales);
      await shot('8-sales');
      await _tap(t, _id(E2eIds.repMenu));
      await shot('9-menu');
      await _close(t);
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
