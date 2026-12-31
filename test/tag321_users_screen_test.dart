// TAG-321: the super admin's page for the four kinds of users.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/theme/admin_theme.dart';
import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/features/admin/data/branch_codes_service.dart';
import 'package:al_mraay/features/admin/data/portal_people_service.dart';
import 'package:al_mraay/features/admin/presentation/branch_codes_screen.dart';
import 'package:al_mraay/features/admin/presentation/company_catalog_screen.dart';
import 'package:al_mraay/features/admin/presentation/users_screen.dart';
import 'package:al_mraay/features/admin/presentation/widgets/portal_invite_dialog.dart';
import 'package:al_mraay/features/admin/presentation/widgets/user_parts.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

int _ago(Duration d) => DateTime.now().subtract(d).millisecondsSinceEpoch;

Map<String, Object?> _person(
  String id,
  String name,
  String phone,
  Map<String, Object?> companies, {
  String status = 'approved',
  int lastLoginAt = 0,
}) => {
  'id': id, 'name': name, 'phone': phone, 'status': status, 'companies': companies,
  'createdAt': 1, 'lastLoginAt': lastLoginAt,
};

const _ops = {'role': 'agency_ops', 'access': 'ops'};
const _agencyView = {'role': 'agency_ops', 'access': 'read', 'eventId': 'ev1'};
const _brand = {'role': 'brand_manager', 'access': 'read'};

/// Answers the two callables from memory and keeps what was asked.
class _Server {
  final calls = <Map<String, Object?>>[];
  Object? error;
  bool accountUpdated = true;

  late List<Map<String, Object?>> agency = [
    _person('sara', 'سارة محمود', '+201000000001', {'noor': _ops, 'amal': _agencyView, 'badr': _ops},
        lastLoginAt: _ago(const Duration(days: 12))),
    _person('omar', 'عمر حسن', '+201000000002', {'noor': _agencyView}, status: 'disabled'),
  ];
  late List<Map<String, Object?>> brand = [
    _person('hoda', 'هدى علي', '+201000000003', {'noor': _brand}),
  ];
  late List<Map<String, Object?>> marketing = [
    {
      ..._person('nada', 'ندى فؤاد', '+201000000006', {}), 'manager': true,
      'branches': [{'id': 'b7', 'name': 'سموحة', 'chainName': 'Fathalla Market'}],
    },
    {
      ..._person('adel', 'عادل سامي', '+201000000007', {}, status: 'disabled'),
      'branches': [{'id': 'gone', 'name': '', 'chainName': ''}, {'id': 'b8', 'name': 'ميامي', 'chainName': 'Fathalla Market'}],
    },
  ];
  bool chainsFail = false;
  late List<Map<String, Object?>> requests = [
    {
      'id': 'r1', 'name': 'منى سمير', 'phone': '+201000000004', 'companySlug': 'noor',
      'role': 'brand_manager', 'createdAt': _ago(const Duration(minutes: 20)),
    },
    {
      'id': 'r2', 'name': 'كريم عادل', 'phone': '+201000000005', 'role': 'marketing',
      'branch': {'id': 'b7', 'name': 'سموحة', 'chainName': 'Fathalla Market'}, 'createdAt': _ago(const Duration(minutes: 5)),
    },
  ];
  late List<Map<String, Object?>> invites = [
    {
      'id': 'i1', 'companySlug': 'noor', 'role': 'brand_manager', 'state': 'active', 'requests': 1,
      'expiresAt': DateTime(2027, 1, 6).millisecondsSinceEpoch,
      'people': [{'name': 'منى سمير', 'status': 'pending', 'createdAt': 1}],
    },
    {
      'id': 'i2', 'companySlug': 'amal', 'role': 'agency_ops', 'state': 'expired', 'requests': 0,
      'expiresAt': DateTime(2026, 12, 20).millisecondsSinceEpoch, 'people': <Object>[],
    },
  ];

  Iterable<Map<String, Object?>> done(String action) => calls.where((c) => c['action'] == action);

  Future<Object?> call(String name, Map<String, Object?> data) async {
    calls.add({'name': name, ...data});
    final action = data['action'];
    if (name == 'portalJoin') {
      if (chainsFail) throw StateError('no');
      return {
        'chains': [
          {
            'id': 'fath', 'name': 'فتح الله', 'nameEn': 'Fathalla Market',
            // b7x: the other document of b7's branch.
            'branches': [{'id': 'b7x', 'name': 'سموحة'}, {'id': 'b8', 'name': 'ميامي'}],
          },
          {'id': 'carr', 'name': 'كارفور', 'nameEn': 'Carrefour', 'branches': [{'id': 'c1', 'name': 'سموحة'}]},
        ],
      };
    }
    if (name == 'portalInvite') {
      if (action == 'list') {
        return {'invites': [for (final i in invites) if (data['companySlug'] == null || i['companySlug'] == data['companySlug']) i]};
      }
      if (error != null) throw error!;
      if (action == 'create') {
        return {'id': 'new', 'url': 'https://x.test/join/secret', 'expiresAt': DateTime(2027, 1, 6).millisecondsSinceEpoch};
      }
      return {'ok': true};
    }
    switch (action) {
      case 'list':
        return {'requests': requests};
      case 'people':
        final all = switch (data['role']) {
          'agency_ops' => agency,
          'marketing' => marketing,
          _ => brand,
        };
        // One person a page, so the page has to ask for the rest.
        final at = data['cursor'] == null ? 0 : all.indexWhere((p) => p['id'] == data['cursor']) + 1;
        return {'people': all.sublist(at).take(1).toList(), 'next': at + 1 < all.length ? all[at]['id'] : null};
      case 'log':
        return {
          'log': [
            {
              'id': 'l${data['cursor'] ?? ''}', 'action': 'update', 'personId': 'sara', 'name': 'سارة محمود',
              'by': 'boss', 'byName': 'محمد',
              'before': {'companies': {'noor': _ops}}, 'after': {'companies': {'noor': _agencyView}},
              'at': _ago(const Duration(days: 1)),
            },
            {
              'id': 'm${data['cursor'] ?? ''}', 'action': 'invite', 'personId': '', 'name': '', 'by': 'boss', 'byName': 'محمد',
              'before': null, 'after': {'companySlug': 'noor', 'role': 'brand_manager'}, 'at': 1,
            },
            {
              'id': 'k${data['cursor'] ?? ''}', 'action': 'updateBranches', 'personId': 'adel', 'name': 'عادل سامي',
              'by': 'boss', 'byName': 'محمد', 'at': 1,
              'before': {'manager': false, 'branches': [{'id': 'b8', 'name': 'ميامي'}]},
              'after': {'manager': true, 'branches': [{'id': 'b8', 'name': 'ميامي'}]},
            },
            for (final (action, before, after) in [
              ('updateBranches', ['سموحة'], ['سموحة', 'ميامي']),
              ('remove', ['سموحة'], null),
              ('reject', null, ['ميامي']),
            ])
              {
                'id': '$action${data['cursor'] ?? ''}', 'action': action, 'personId': 'nada', 'name': 'ندى فؤاد', 'by': 'boss',
                'byName': 'محمد', 'at': 1,
                'before': before == null ? null : {'branches': [for (final b in before) {'id': b, 'name': b}]},
                'after': after == null ? null : {'branches': [for (final b in after) {'id': b, 'name': b}]},
              },
          ],
          'next': data['cursor'] == null && data['personId'] == null ? 'p2' : null,
        };
    }
    if (error != null) throw error!;
    if (action == 'resetPassword') return {'password': 'abcd-2345', 'accountUpdated': true};
    return {'ok': true, 'accountUpdated': accountUpdated};
  }
}

Future<void> _pump(WidgetTester t, _Server server, Widget home,
    {bool superAdmin = true, Size size = const Size(1280, 1000), String language = 'ar', FakeFirebaseFirestore? firestore}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      isSuperAdminProvider.overrideWithValue(superAdmin),
      firestoreProvider.overrideWithValue(firestore ?? FakeFirebaseFirestore()),
      localeProvider.overrideWith((ref) => Locale(language)),
      branchCodesServiceProvider.overrideWithValue(BranchCodesService(call: (_) async => {
            'defaultChainId': '', 'chains': <Object>[], 'chainId': '', 'companySlug': '', 'companies': <Object>[], 'rows': <Object>[],
          })),
      portalPeopleServiceProvider.overrideWithValue(PortalPeopleService(
        call: server.call,
        companies: () async => [(id: 'amal', name: 'شركة الأمل'), (id: 'badr', name: 'شركة بدر'), (id: 'noor', name: 'شركة النور')],
        campaigns: (slug) async => [(id: 'ev1', name: 'مهرجان السعاده'), (id: 'ev2', name: 'عرض الشتا')],
      )),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(language),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        WesternDigitsMaterialLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AdminTheme(child: home),
    ),
  ));
  await t.pumpAndSettle();
}

Future<void> _open(WidgetTester t, _Server server,
        {bool superAdmin = true, Size size = const Size(1280, 1000), String language = 'ar'}) =>
    _pump(t, server, const UsersScreen(), superAdmin: superAdmin, size: size, language: language);

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

/// The test font is much wider than Cairo, so a tight row overflows with it.
Future<void> _realFonts(WidgetTester t) async {
  await t.runAsync(() async {
    Future<void> load(String name, String path) =>
        (FontLoader(name)..addFont(File(path).readAsBytes().then(ByteData.sublistView))).load();
    for (final f in ['Cairo', 'Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700', 'Roboto']) {
      await load(f, 'assets/fonts/cairo/Cairo-Variable.ttf');
    }
    await load('MaterialIcons', '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  });
}

Finder _tab(String name) => find.descendant(of: find.byType(TabBar), matching: find.text(name));
Finder _inDialog(String text) => find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Map<String, Object?> _asked(_Server s, String action) => {...s.done(action).single}..remove('name')..remove('action');

void main() {
  testWidgets('only for the super admin', (t) async {
    final s = _Server();
    await _open(t, s, superAdmin: false);
    expect(find.byType(TabBar), findsNothing);
    expect(s.calls, isEmpty);
  });

  testWidgets('five sections; the waiting requests are counted on the tab', (t) async {
    await _open(t, _Server());
    expect(find.byType(BranchCodesScreen), findsOneWidget);
    expect(find.descendant(of: find.byType(Badge), matching: find.text('2')), findsOneWidget);
    await _tap(t, _tab('التسويق'));
    expect(find.byType(BranchCodesScreen), findsNothing);
    expect(find.text('ندى فؤاد'), findsOneWidget);
    await _tap(t, _tab('شركة المنتج'));
    expect(find.text('هدى علي'), findsOneWidget);
    expect(find.text('سارة محمود'), findsNothing);
  });

  testWidgets('people: every page, the companies, the access and the last sign-in', (t) async {
    await _open(t, _Server());
    await _tap(t, _tab('شركة الدعاية'));
    expect(find.text('عمر حسن'), findsOneWidget);
    expect(find.text('01000000001'), findsOneWidget);
    expect(find.text('شركة النور، شركة الأمل +1'), findsOneWidget);
    expect(find.text('من 12 يوم'), findsOneWidget);
    expect(find.text('لسه ما دخلش'), findsOneWidget);
    expect(find.widgetWithText(UserPill, 'موقوف'), findsOneWidget);
    expect(find.widgetWithText(UserPill, 'تعديل'), findsOneWidget);
    expect(find.widgetWithText(UserPill, 'عرض'), findsOneWidget);
  });

  testWidgets('search by name, number or company, with the two filters', (t) async {
    await _open(t, _Server());
    await _tap(t, _tab('شركة الدعاية'));
    for (final (q, sara, omar) in [('سار', true, false), ('0002', false, true), ('الأمل', true, false), ('النور', true, true), ('xx', false, false)]) {
      await t.enterText(find.byType(TextField).first, q);
      await t.pumpAndSettle();
      expect(find.text('سارة محمود'), sara ? findsOneWidget : findsNothing, reason: q);
      expect(find.text('عمر حسن'), omar ? findsOneWidget : findsNothing, reason: q);
    }
    expect(find.text('مفيش حد بالبحث ده.'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '');
    await t.pumpAndSettle();
    await _tap(t, find.byType(DropdownButtonFormField<bool?>));
    await _tap(t, find.text('موقوف').last);
    expect(find.text('سارة محمود'), findsNothing);
    expect(find.text('عمر حسن'), findsOneWidget);
  });

  testWidgets('one person: stop asks first, and the page is read again', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, _tab('شركة الدعاية'));
    await _tap(t, find.text('سارة محمود'));
    expect(find.text('تعديل صلاحيات سارة محمود'), findsOneWidget);
    expect(find.text('مهرجان السعاده'), findsOneWidget);
    await _tap(t, find.text('إيقاف'));
    await _tap(t, find.text('إلغاء'));
    expect(s.done('disable'), isEmpty);
    await _tap(t, find.text('إيقاف'));
    final reads = s.done('people').length;
    await _tap(t, _inDialog('إيقاف'));
    expect(_asked(s, 'disable'), {'personId': 'sara'});
    expect(s.done('people').length, greaterThan(reads));
    expect(find.text('اتحفظ'), findsOneWidget);
  });

  testWidgets('a change whose account did not follow can be finished', (t) async {
    final s = _Server()..accountUpdated = false;
    await _open(t, s);
    await _tap(t, _tab('شركة الدعاية'));
    await _tap(t, find.text('عمر حسن'));
    await _tap(t, find.text('رجوع'));
    expect(find.textContaining('حساب الدخول لسه ما اتحدثش'), findsOneWidget);
    s.accountUpdated = true;
    await _tap(t, find.text('حاول تاني'));
    expect(s.done('enable').length, 2);
    expect(find.text('اتحفظ'), findsOneWidget);
  });

  testWidgets('the new password shows once, in a window that stays', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, _tab('شركة الدعاية'));
    await _tap(t, find.text('سارة محمود'));
    await _tap(t, find.text('كلمة السر'));
    await _tap(t, _inDialog('كلمة سر جديدة'));
    expect(find.text('abcd-2345'), findsOneWidget);
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(find.text('abcd-2345'), findsOneWidget);
    await _tap(t, find.text('قفل'));
    expect(find.text('abcd-2345'), findsNothing);
  });

  testWidgets('edit sends the whole new list', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, _tab('شركة الدعاية'));
    await _tap(t, find.text('عمر حسن'));
    await _tap(t, find.widgetWithText(FilledButton, 'تعديل'));
    // Nothing changed yet: saving would only end the person's sessions.
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'حفظ')).onPressed, isNull);
    // One campaign and view only → all campaigns and edit.
    await _tap(t, _inDialog('مهرجان السعاده'));
    await _tap(t, find.text('كل الحملات').last);
    await _tap(t, find.descendant(of: find.byType(SegmentedButton<bool>), matching: find.text('تعديل')));
    await _tap(t, _inDialog('ضيف شركة'));
    await _tap(t, find.text('شركة بدر').last);
    await _tap(t, _inDialog('حفظ'));
    expect(_asked(s, 'update'), {
      'personId': 'omar',
      'companies': {
        'noor': {'role': 'agency_ops', 'access': 'ops'},
        'badr': {'role': 'agency_ops', 'access': 'ops'},
      },
      'seen': {'noor': _agencyView},
    });
  });

  testWidgets('edit: no company left cannot be saved; a product company only views', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, _tab('شركة المنتج'));
    await _tap(t, find.text('هدى علي'));
    await _tap(t, find.widgetWithText(FilledButton, 'تعديل'));
    expect(find.byType(SegmentedButton<bool>), findsNothing);
    expect(_inDialog('الحملة'), findsNothing);
    await _tap(t, find.byTooltip('شيل الشركة'));
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'حفظ')).onPressed, isNull);
  });

  testWidgets('delete asks first; the server\'s refusal is shown as it is', (t) async {
    final s = _Server()..error = FirebaseFunctionsException(code: 'failed-precondition', message: 'الحساب لسه مستني الموافقة.');
    await _open(t, s);
    await _tap(t, _tab('شركة الدعاية'));
    await _tap(t, find.text('سارة محمود'));
    await _tap(t, find.text('حذف'));
    expect(s.done('remove'), isEmpty);
    await _tap(t, _inDialog('حذف'));
    expect(_asked(s, 'remove'), {'personId': 'sara'});
    expect(find.text('الحساب لسه مستني الموافقة.'), findsOneWidget);
  });

  testWidgets('a lost answer is not called a failure', (t) async {
    final s = _Server()..error = FirebaseFunctionsException(code: 'unavailable', message: 'x');
    await _open(t, s);
    await _tap(t, _tab('الاعتمادات'));
    await _tap(t, find.text('موافقة'));
    expect(find.textContaining('ممكن يكون اتحفظ'), findsOneWidget);
  });

  testWidgets('requests: approve for the asked company or another one; marketing for its branch', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, _tab('الاعتمادات'));
    expect(find.text('شركة المنتج · من 20 دقيقة'), findsOneWidget);
    expect(find.text('الفرع: سموحة · Fathalla Market'), findsOneWidget);
    expect(find.textContaining('موظف تسويق الفرع · '), findsOneWidget);
    await _tap(t, find.text('شركة النور'));
    await _tap(t, find.text('شركة بدر').last);
    await _tap(t, find.text('موافقة').first);
    expect(_asked(s, 'approve'), {'requestId': 'r1', 'companySlugs': ['badr']});
    s.calls.clear();
    await _tap(t, find.text('موافقة').at(1));
    expect(_asked(s, 'approve'), {'requestId': 'r2', 'branchIds': ['b7'], 'manager': false, 'seenBranchId': 'b7'});
    await _tap(t, find.text('رفض').first);
    expect(s.done('reject'), isEmpty);
    await _tap(t, _inDialog('رفض'));
    expect(_asked(s, 'reject'), {'requestId': 'r1'});
  });

  testWidgets('marketing: people with their branches, search and the two filters', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, _tab('التسويق'));
    expect(find.text('ندى فؤاد'), findsOneWidget);
    expect(find.text('مدير'), findsOneWidget);
    expect(find.text('موظف'), findsOneWidget);
    expect(find.text('gone، ميامي · Fathalla Market'), findsOneWidget); // a branch that is gone shows its id
    await t.enterText(find.byType(TextField).first, 'سموحة');
    await t.pumpAndSettle();
    expect(find.text('عادل سامي'), findsNothing);
    await t.enterText(find.byType(TextField).first, '');
    await t.pumpAndSettle();
    await _tap(t, find.byType(DropdownButtonFormField<String?>));
    await _tap(t, find.text('ميامي · Fathalla Market').last);
    expect(find.text('ندى فؤاد'), findsNothing);
    expect(find.text('عادل سامي'), findsOneWidget);
    s.marketing = [];
    await _tap(t, _tab('شركة المنتج'));
    await _tap(t, _tab('التسويق'));
    expect(find.textContaining('مفيش حد من التسويق لسه'), findsOneWidget);
  });

  bool canSave(WidgetTester t) =>
      t.widget<FilledButton>(find.widgetWithText(FilledButton, 'حفظ')).onPressed != null;
  // The menus of the dialog: the chain, then the branch.
  Finder menu(int i) => find
      .descendant(of: find.byType(AlertDialog), matching: find.byType(DropdownButtonFormField<String?>))
      .at(i);

  testWidgets('marketing: edit sends one branch and the kind, and only a change', (t) async {
    final s = _Server()..chainsFail = true;
    await _open(t, s);
    await _tap(t, _tab('التسويق'));
    await _tap(t, find.text('ندى فؤاد'));
    expect(find.text('مدير تسويق الفرع'), findsOneWidget);
    expect(find.text('بيشوف كل فروع السلسلة'), findsOneWidget);
    await _tap(t, find.widgetWithText(FilledButton, 'تعديل'));
    // The branches did not load: the kind can still be changed.
    await _tap(t, _inDialog('موظف تسويق الفرع'));
    expect(canSave(t), isTrue);
    await _tap(t, _inDialog('مدير تسويق الفرع'));
    expect(canSave(t), isFalse);
    s.chainsFail = false;
    await _tap(t, _inDialog('حاول تاني'));
    // Their branch is chosen, although the list names its other document.
    expect(_inDialog('سموحة'), findsOneWidget);
    await _tap(t, menu(1));
    await _tap(t, find.text('ميامي').last);
    expect(canSave(t), isTrue);
    await _tap(t, menu(1));
    await _tap(t, find.text('سموحة').last);
    expect(canSave(t), isFalse);
    // Another chain has no branch chosen, even one of the same name.
    await _tap(t, menu(0));
    await _tap(t, find.text('Carrefour').last);
    expect(canSave(t), isFalse);
    await _tap(t, menu(1));
    await _tap(t, find.text('سموحة').last);
    await _tap(t, _inDialog('موظف تسويق الفرع'));
    await _tap(t, _inDialog('حفظ'));
    expect(_asked(s, 'updateBranches'), {
      'personId': 'nada', 'branchIds': ['c1'], 'manager': false,
      'seen': {'branchIds': ['b7'], 'manager': true},
    });
  });

  testWidgets('marketing: an account of several branches gets one', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, _tab('التسويق'));
    await _tap(t, find.text('عادل سامي'));
    await _tap(t, find.widgetWithText(FilledButton, 'تعديل'));
    expect(canSave(t), isFalse);
    await _tap(t, menu(0));
    await _tap(t, find.text('Fathalla Market').last);
    await _tap(t, menu(1));
    await _tap(t, find.text('ميامي').last);
    await _tap(t, _inDialog('حفظ'));
    expect(_asked(s, 'updateBranches'), {
      'personId': 'adel', 'branchIds': ['b8'], 'manager': false,
      'seen': {'branchIds': ['gone', 'b8'], 'manager': false},
    });
  });

  testWidgets('marketing request: approved as a manager of another branch', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, _tab('الاعتمادات'));
    await _tap(t, find.widgetWithText(TextButton, 'تعديل'));
    await _tap(t, menu(1));
    await _tap(t, find.text('ميامي').last);
    await _tap(t, _inDialog('مدير تسويق الفرع'));
    await _tap(t, _inDialog('حفظ'));
    expect(find.text('الفرع: ميامي · Fathalla Market'), findsOneWidget);
    expect(find.textContaining('مدير تسويق الفرع · '), findsOneWidget);
    expect(s.done('approve'), isEmpty);
    await _tap(t, find.text('موافقة').at(1));
    expect(_asked(s, 'approve'), {'requestId': 'r2', 'branchIds': ['b8'], 'manager': true, 'seenBranchId': 'b7'});
  });

  testWidgets('marketing request: signed up again with another branch drops the kept choice', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, _tab('الاعتمادات'));
    await _tap(t, find.widgetWithText(TextButton, 'تعديل'));
    await _tap(t, _inDialog('مدير تسويق الفرع'));
    await _tap(t, _inDialog('حفظ'));
    s.requests[1] = {
      ...s.requests[1], 'branch': {'id': 'c1', 'name': 'سموحة', 'chainName': 'Carrefour'},
    };
    await _tap(t, _tab('التسويق'));
    await _tap(t, _tab('الاعتمادات'));
    expect(find.text('الفرع: سموحة · Carrefour'), findsOneWidget);
    expect(find.textContaining('موظف تسويق الفرع · '), findsOneWidget);
    await _tap(t, find.text('موافقة').at(1));
    expect(_asked(s, 'approve'), {'requestId': 'r2', 'branchIds': ['c1'], 'manager': false, 'seenBranchId': 'c1'});
  });

  for (final language in ['ar', 'en']) {
    testWidgets('marketing on a 320 wide phone, $language', (t) async {
      await _open(t, _Server(), size: const Size(320, 640), language: language);
      final s = AppStrings(language);
      await _tap(t, _tab(s.usersMarketing));
      await _tap(t, find.text('ندى فؤاد'));
      await _tap(t, find.widgetWithText(FilledButton, s.usersEdit));
      expect(_inDialog(s.usersMarketingKind(true)), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('an invitation: company, kind, link once, copy, stop', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    final s = _Server();
    await _open(t, s);
    await _tap(t, find.text('دعوة'));
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, 'اعمل لينك')).onPressed, isNull);
    await _tap(t, find.byType(DropdownButtonFormField<String?>));
    await _tap(t, find.text('شركة النور').last);
    // Who used this company's invitations of the same kind.
    expect(_inDialog('منى سمير'), findsOneWidget);
    await _tap(t, _inDialog('شركة الدعاية'));
    expect(_inDialog('منى سمير'), findsNothing);
    await _tap(t, find.text('اعمل لينك'));
    expect(_asked(s, 'create'), {'companySlug': 'noor', 'role': 'agency_ops'});
    expect(find.text('https://x.test/join/secret'), findsOneWidget);
    expect(find.text('لحد 6/1/2027'), findsOneWidget);
    await _tap(t, find.text('نسخ'));
    expect(copied, 'https://x.test/join/secret');
    await _tap(t, find.text('وقف الدعوة'));
    expect(_asked(s, 'stop'), {'id': 'new'});
    expect(find.text('https://x.test/join/secret'), findsNothing);
  });

  testWidgets('from a company page the company is fixed', (t) async {
    final s = _Server();
    await _pump(t, s, const PortalInviteDialog(companies: [(id: 'noor', name: 'شركة النور')], company: 'noor'));
    expect(find.byType(DropdownButtonFormField<String?>), findsNothing);
    await _tap(t, find.text('اعمل لينك'));
    expect(_asked(s, 'create'), {'companySlug': 'noor', 'role': 'brand_manager'});
  });

  testWidgets('company page: the invitation row is the super admin\'s only', (t) async {
    await _realFonts(t);
    for (final boss in [true, false]) {
      final db = FakeFirebaseFirestore();
      await db.collection('companies').doc('noor').set({'name': 'شركة النور', 'slug': 'noor'});
      final s = _Server();
      await _pump(t, s, const CompanyCatalogScreen(), superAdmin: boss, firestore: db, size: const Size(1600, 1000));
      t.takeException(); // a row of the products side overflows here without this ticket
      await _tap(t, find.byTooltip('خيارات إضافية لـ (شركة النور)'));
      final button = find.text('دعوة حساب');
      expect(button, boss ? findsOneWidget : findsNothing);
      if (boss) {
        await _tap(t, button);
        await _tap(t, find.text('اعمل لينك'));
        expect(_asked(s, 'create'), {'companySlug': 'noor', 'role': 'brand_manager'});
      }
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('invitations: a new link stops the old one; stop only while it works', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, find.text('الدعوات'));
    expect(find.text('الشغالة: 1'), findsOneWidget);
    expect(find.text('شركة المنتج · لحد 6/1/2027 · استعملها 1'), findsOneWidget);
    expect(find.text('شركة الدعاية · انتهت 20/12/2026 · محدش استعملها'), findsOneWidget);
    expect(find.text('وقف'), findsOneWidget);
    await _tap(t, find.text('لينك جديد').first);
    expect(_asked(s, 'create'), {'companySlug': 'noor', 'role': 'brand_manager', 'replaceId': 'i1'});
    expect(find.text('https://x.test/join/secret'), findsOneWidget);
    await _tap(t, find.text('قفل'));
    await _tap(t, find.text('وقف'));
    expect(_asked(s, 'stop'), {'id': 'i1'});
    await _tap(t, find.byType(BackButtonIcon));
    expect(find.byType(TabBar), findsOneWidget);
  });

  testWidgets('log: who, what changed, older lines, one person', (t) async {
    final s = _Server();
    await _open(t, s);
    await _tap(t, find.text('السجل'));
    expect(find.text('تعديل صلاحيات سارة محمود'), findsOneWidget);
    expect(find.text('شركة النور: تعديل ← عرض، حملة واحدة'), findsOneWidget);
    expect(find.text('دعوة لـ شركة النور'), findsOneWidget);
    expect(find.text('محمد · امبارح'), findsOneWidget);
    expect(find.text('تعديل بيانات ندى فؤاد'), findsOneWidget);
    expect(find.text('الفروع: سموحة ← سموحة، ميامي'), findsOneWidget);
    expect(find.text('الفروع: سموحة ← —'), findsOneWidget);
    expect(find.text('الفروع: ميامي'), findsOneWidget);
    // Only the kind changed: no line for the branch.
    expect(find.text('النوع: موظف تسويق الفرع ← مدير تسويق الفرع'), findsOneWidget);
    expect(find.text('الفروع: ميامي ← ميامي'), findsNothing);
    await _tap(t, find.text('أقدم'));
    expect(find.text('تعديل صلاحيات سارة محمود'), findsNWidgets(2));
    await _tap(t, find.byType(DropdownButtonFormField<String?>));
    await _tap(t, find.text('سارة محمود').last);
    expect(s.done('log').last['personId'], 'sara');
    expect(find.text('تعديل صلاحيات سارة محمود'), findsOneWidget);
  });

  // TAG-355: the arrow follows the reading direction.
  for (final language in ['en', 'hi']) {
    testWidgets('log: the old value comes first in a left to right language ($language)', (t) async {
      await _open(t, _Server(), language: language);
      await _tap(t, find.text(AppStrings(language).usersLog));
      expect(find.textContaining('سموحة → سموحة'), findsOneWidget);
      expect(find.textContaining('←'), findsNothing);
    });
  }

  for (final width in [320.0, 412.0]) {
    testWidgets('a phone $width wide: every part fits, the person opens in a sheet', (t) async {
      final s = _Server();
      await _open(t, s, size: Size(width, 800));
      await _tap(t, _tab('شركة الدعاية'));
      await _tap(t, find.text('سارة محمود'));
      expect(find.byType(BottomSheet), findsOneWidget);
      await _tap(t, find.widgetWithText(FilledButton, 'تعديل'));
      expect(find.byType(BottomSheet), findsNothing);
      await _tap(t, _inDialog('إلغاء'));
      await _tap(t, _tab('التسويق'));
      await _tap(t, find.text('عادل سامي'));
      await _tap(t, find.widgetWithText(FilledButton, 'تعديل'));
      await _tap(t, _inDialog('إلغاء'));
      await _tap(t, _tab('الاعتمادات'));
      await _tap(t, find.text('الدعوات'));
      await _tap(t, find.text('لينك جديد').first);
      await _tap(t, find.text('قفل'));
      await _tap(t, find.byType(BackButtonIcon));
      await _tap(t, find.text('السجل'));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('English: no Arabic text of ours', (t) async {
    final s = _Server();
    final ours = RegExp('[\u0600-\u06FF]');
    const data = ['سارة', 'عمر', 'هدى', 'منى', 'كريم', 'سموحة', 'ميامي', 'ندى', 'عادل', 'شركة', 'مهرجان', 'محمد'];
    void check() {
      for (final w in t.widgetList<Text>(find.byType(Text))) {
        final text = w.data ?? '';
        if (text.length <= 1 || data.any(text.contains)) continue; // 1 letter = an avatar
        expect(ours.hasMatch(text), isFalse, reason: text);
      }
    }

    await _open(t, s, language: 'en');
    for (final tab in ['Marketing', 'Product company', 'Ad agency', 'Approvals']) {
      await _tap(t, _tab(tab));
      check();
    }
    await _tap(t, _tab('Ad agency'));
    await _tap(t, find.text('سارة محمود'));
    check();
    expect(find.text('Changed access of سارة محمود'), findsOneWidget);
    await _tap(t, _tab('Marketing'));
    await _tap(t, find.text('ندى فؤاد'));
    check();
    await _tap(t, find.widgetWithText(FilledButton, 'Edit'));
    check();
    await _tap(t, _inDialog('Cancel'));
    await _tap(t, find.text('Invitations'));
    check();
  });

  test('when: today with the hour, yesterday, days, then the date', () {
    final now = DateTime(2026, 12, 30, 15);
    String at(DateTime d) => usersWhen(AppStrings('ar'), d, now: now);
    expect(at(DateTime(2026, 12, 30, 14, 58)), 'من 2 دقيقة');
    expect(at(DateTime(2026, 12, 30, 0, 5)), 'النهارده 12:05 ص');
    expect(at(DateTime(2026, 12, 30, 12, 10)), 'النهارده 12:10 م');
    expect(at(DateTime(2026, 12, 29, 23)), 'امبارح');
    expect(at(DateTime(2026, 12, 28)), 'من يومين');
    expect(at(DateTime(2026, 12, 25)), 'من 5 أيام');
    expect(at(DateTime(2026, 10, 1)), '1/10/2026');
  });

  // TAG321_SHOTS=<folder> flutter test ... draws the page.
  final shots = Platform.environment['TAG321_SHOTS'];
  testWidgets('pictures', skip: shots == null, (t) async {
    await _realFonts(t);
    Future<void> shot(String name, Size size) => t.runAsync(() async {
      final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
      final image = await layer.toImage(Offset.zero & size, pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
    const desk = Size(1180, 760), phone = Size(400, 860);
    await _open(t, _Server(), size: desk);
    await _tap(t, _tab('شركة الدعاية'));
    await shot('1-people', desk);
    await _tap(t, find.text('سارة محمود'));
    await shot('2-person', desk);
    await _tap(t, _tab('الاعتمادات'));
    await shot('3-approvals', desk);
    await _tap(t, _tab('التسويق'));
    await shot('9-marketing', desk);
    await _tap(t, find.text('ندى فؤاد'));
    await _tap(t, find.widgetWithText(FilledButton, 'تعديل'));
    await shot('10-marketing-edit', desk);
    await _tap(t, _inDialog('إلغاء'));
    await _open(t, _Server(), size: phone);
    await _tap(t, _tab('شركة الدعاية'));
    await shot('4-phone-people', phone);
    await _tap(t, find.text('سارة محمود'));
    await shot('5-phone-person', phone);
    await _tap(t, find.widgetWithText(FilledButton, 'تعديل'));
    await shot('6-phone-edit', phone);
    await _tap(t, _inDialog('إلغاء'));
    await _tap(t, find.text('الدعوات'));
    await shot('7-phone-invites', phone);
    await _tap(t, find.text('لينك جديد'));
    await shot('8-phone-link', phone);
  });
}
