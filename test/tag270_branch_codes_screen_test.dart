// TAG-270: the super admin's branch codes page.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/admin/data/branch_codes_service.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:al_mraay/features/admin/presentation/branch_codes_screen.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Server {
  final calls = <Map<String, Object?>>[];
  Object? error;
  int failedStops = 0;

  /// Codes made since TAG-379 can be shown again.
  final old = <String>{};
  String defaultChain = 'fathalla';
  final rows = <String, List<Object>>{
    'سموحة': ['active', 3, 1],
    'ستانلي': ['active', 0, 2],
    'عجمي ستار': ['none', 0, 0],
    'فلمنج': ['disabled', 0, 0],
  };

  /// Branches of the other company (TAG-317): its own codes.
  final otherRows = <String, List<Object>>{
    'سموحة': ['none', 0, 0],
    'ستانلي': ['none', 0, 0],
  };

  /// Branches where the company picked has no running campaign.
  final idle = <String>{};

  Future<Object?> call(Map<String, Object?> data) async {
    calls.add(data);
    if (error != null) throw error!;
    switch (data['action']) {
      case 'status':
        final chain = data['chainId'] ?? 'fathalla';
        final company = data['companySlug'] ?? 'acme';
        final shown = company == 'acme' ? rows : otherRows;
        return {
          'defaultChainId': defaultChain,
          'chains': [
            {'id': 'fathalla', 'name': 'أسواق فتح الله', 'nameEn': 'Fathalla Market', 'branches': 4, 'active': 2},
            {'id': 'carrefour', 'name': 'كارفور مصر', 'nameEn': '', 'branches': 0, 'active': 0},
          ],
          'chainId': chain,
          'companySlug': company,
          'campaigns': [if (company == 'acme') 'مهرجان أ'],
          'companies': [
            {'slug': 'acme', 'name': 'شركة أ', 'running': true},
            {'slug': 'beta', 'name': 'شركة ب', 'running': false},
          ],
          'rows': [
            if (chain == 'fathalla')
              for (final e in shown.entries)
                {'id': e.key, 'name': e.key, 'state': e.value[0], 'running': !idle.contains(e.key), 'phones': e.value[1], 'activeCodes': e.value[2], 'canShow': e.value[0] == 'active' && !old.contains(e.key)},
          ],
        };
      case 'create':
        final id = data['branchId']! as String;
        rows[id] = ['active', 0, 1];
        return {'branchId': id, 'name': id, 'code': '4821 7350'};
      case 'createMissing':
        return {
          'codes': [
            {'branchId': 'x', 'name': 'عجمي ستار', 'code': '1111 2222'},
          ],
          'failed': 1,
        };
      case 'disable':
        rows[data['branchId']! as String] = ['disabled', 0, 0];
        return {'ok': true};
      case 'disableAll':
        for (final e in rows.entries) {
          if (e.value[0] == 'active') rows[e.key] = ['disabled', 0, 0];
        }
        return {'stopped': 2, 'failed': failedStops};
      case 'show':
        return {'branchId': data['branchId'], 'name': data['branchId'], 'code': '4821 7350'};
      case 'setDefaultChain':
        defaultChain = data['chainId']! as String;
        return {'defaultChainId': defaultChain};
    }
    throw StateError('$data');
  }

  Map<String, Object?> last(String action) =>
      calls.lastWhere((c) => c['action'] == action);
  bool asked(String action) => calls.any((c) => c['action'] == action);
}

/// Answers like the real server for a chain and a company that are gone.
class _GoneServer extends _Server {
  _GoneServer(this.inner);
  final _Server inner;

  @override
  Future<Object?> call(Map<String, Object?> data) async {
    final answer = await inner.call({...data, 'companySlug': 'acme'}) as Map;
    return data['chainId'] == 'deleted' ? {...answer, 'chainId': 'deleted', 'rows': <Object>[]} : answer;
  }
}

Finder _in(String branch, String text) => find.descendant(
  of: find.byKey(ValueKey('codes-branch-$branch')),
  matching: find.text(text),
);

Future<void> _open(
  WidgetTester t,
  _Server server, {
  bool superAdmin = true,
  Size size = const Size(1200, 900),
  FakeFirebaseFirestore? firestore,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        isSuperAdminProvider.overrideWithValue(superAdmin),
        firestoreProvider.overrideWithValue(firestore ?? FakeFirebaseFirestore()),
        branchCodesServiceProvider.overrideWithValue(
          BranchCodesService(call: server.call),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.getLightTheme(seedColor: AppTheme.defaultSeedColor),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: BranchCodesScreen(),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  late List<String> copied;
  setUp(() {
    // The company picked last time on this device (TAG-380).
    SharedPreferences.setMockInitialValues({'branch_codes_company': 'acme'});
    copied = [];
    TestWidgetsFlutterBinding.ensureInitialized()
        .defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        });
  });

  testWidgets('chains, branches and the three states', (t) async {
    await _open(t, _Server());
    expect(find.text('Fathalla Market'), findsNWidgets(2));
    expect(find.text('أسواق فتح الله\nبتظهر الأول في الأبلكيشن'), findsOneWidget);
    // No English name yet: the Arabic one.
    expect(find.text('كارفور مصر'), findsOneWidget);
    expect(find.text('4 فروع'), findsOneWidget);
    expect(_in('سموحة', 'شغال'), findsOneWidget);
    expect(_in('سموحة', '3 موبايلات'), findsOneWidget);
    expect(_in('ستانلي', 'محدش دخل لسه'), findsOneWidget);
    expect(_in('عجمي ستار', 'من غير كود'), findsOneWidget);
    expect(_in('عجمي ستار', 'إيقاف'), findsNothing);
    expect(_in('فلمنج', 'موقوف'), findsOneWidget);
    expect(_in('فلمنج', 'اعمل كود'), findsOneWidget);
    // Two working codes on one branch.
    expect(find.textContaining('ليه كودين شغالين'), findsOneWidget);
  });

  testWidgets('a first code: asked, shown, copied, not closed by a tap outside', (t) async {
    final server = _Server();
    await _open(t, server);
    await _tap(t, _in('عجمي ستار', 'اعمل كود'));
    await _tap(t, find.text('إلغاء'));
    expect(server.asked('create'), isFalse);
    await _tap(t, _in('عجمي ستار', 'اعمل كود'));
    await _tap(t, find.text('اعمل لـ شركة أ'));
    expect(server.last('create'), {
      'action': 'create',
      'branchId': 'عجمي ستار',
      'companySlug': 'acme',
      'signOutAll': false,
    });
    expect(find.text('4821 7350'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('شركة أ')),
      findsOneWidget,
    );
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(find.text('4821 7350'), findsOneWidget);
    await _tap(t, find.text('نسخ'));
    expect(copied, ['4821 7350']);
    expect(find.text('اتنسخ'), findsOneWidget);
    await _tap(t, find.text('تمام'));
    expect(find.text('4821 7350'), findsNothing);
    expect(_in('عجمي ستار', 'شغال'), findsOneWidget);
  });

  testWidgets('a new code asks what happens to the phones', (t) async {
    final server = _Server();
    await _open(t, server);
    await _tap(t, _in('سموحة', 'كود جديد'));
    expect(
      find.text('الكود القديم هيقف. والموبايلات الـ 3 اللي داخلة دلوقتي؟'),
      findsOneWidget,
    );
    await _tap(t, find.text('إلغاء'));
    expect(server.asked('create'), isFalse);

    // By default the phones stay.
    await _tap(t, _in('سموحة', 'كود جديد'));
    await _tap(t, find.text('اعمل الكود'));
    expect(server.last('create')['signOutAll'], isFalse);
    await _tap(t, find.text('تمام'));

    await _tap(t, _in('سموحة', 'كود جديد'));
    await _tap(t, find.text('يخرجوا كلهم'));
    await _tap(t, find.text('اعمل الكود'));
    expect(server.last('create')['signOutAll'], isTrue);
  });

  testWidgets('stop asks first', (t) async {
    final server = _Server();
    await _open(t, server);
    await _tap(t, _in('سموحة', 'إيقاف'));
    await _tap(t, find.text('إلغاء'));
    expect(server.asked('disable'), isFalse);
    await _tap(t, _in('سموحة', 'إيقاف'));
    await _tap(t, find.widgetWithText(FilledButton, 'إيقاف'));
    expect(server.last('disable')['branchId'], 'سموحة');
    expect(_in('سموحة', 'موقوف'), findsOneWidget);
  });

  testWidgets('the missing codes in one list, copied together', (t) async {
    final server = _Server();
    await _open(t, server);
    await _tap(t, find.text('اعمل كود للفروع الناقصة (1)'));
    // TAG-380: the company and its campaign are read before any code is made.
    for (final text in ['شركة أ', 'الحملة: مهرجان أ']) {
      expect(find.descendant(of: find.byType(AlertDialog), matching: find.text(text)), findsOneWidget);
    }
    expect(find.textContaining('فرع واحد في Fathalla Market'), findsOneWidget);
    await _tap(t, find.text('إلغاء'));
    expect(server.asked('createMissing'), isFalse);
    await _tap(t, find.text('اعمل كود للفروع الناقصة (1)'));
    await _tap(t, find.text('اعمل لـ شركة أ'));
    expect(server.last('createMissing')['chainId'], 'fathalla');
    expect(find.text('1111 2222'), findsOneWidget);
    expect(find.textContaining('1 فرع ما اتعملهمش كود'), findsOneWidget);
    await _tap(t, find.text('نسخ'));
    expect(copied, ['شركة أ\nعجمي ستار: 1111 2222']);
  });

  testWidgets('another chain, and the one the app opens on', (t) async {
    final server = _Server();
    await _open(t, server);
    await _tap(t, find.byKey(const ValueKey('codes-chain-carrefour')));
    expect(server.calls.last, {
      'action': 'status',
      'chainId': 'carrefour',
      'companySlug': 'acme',
    });
    expect(find.text('مفيش فروع مسجلة في السلسلة دي'), findsOneWidget);
    expect(find.byKey(const ValueKey('codes-branch-سموحة')), findsNothing);
    await _tap(t, find.byTooltip('خليها تظهر الأول في الأبلكيشن'));
    expect(server.defaultChain, 'carrefour');
    expect(find.text('بتظهر الأول في الأبلكيشن'), findsOneWidget);
  });

  testWidgets('TAG-317: each company has its own codes', (t) async {
    final server = _Server()..idle.add('ستانلي');
    await _open(t, server);
    await _tap(t, find.byKey(const ValueKey('codes-company-menu')));
    await _tap(t, find.text('شركة ب (مفيش حملة شغالة)').last);
    expect(server.calls.last, {
      'action': 'status',
      'chainId': 'fathalla',
      'companySlug': 'beta',
    });
    expect(_in('سموحة', 'من غير كود'), findsOneWidget);
    // Only where its campaign runs.
    await _tap(t, find.text('اعمل كود للفروع الناقصة (1)'));
    await _tap(t, find.text('اعمل لـ شركة ب'));
    expect(server.last('createMissing')['companySlug'], 'beta');
    expect(find.textContaining('شركة ب'), findsWidgets);
    await _tap(t, find.text('تمام'));
    await _tap(t, _in('سموحة', 'اعمل كود'));
    await _tap(t, find.text('اعمل لـ شركة ب'));
    expect(server.last('create')['companySlug'], 'beta');
  });

  testWidgets('TAG-317: stop is for the company shown; a branch with no campaign says so', (t) async {
    final server = _Server()..idle.add('سموحة');
    await _open(t, server);
    expect(find.textContaining('مش هيلاقي حملة'), findsOneWidget);
    await _tap(t, _in('سموحة', 'إيقاف'));
    expect(
      find.descendant(of: find.byType(AlertDialog), matching: find.text('شركة أ')),
      findsOneWidget,
    );
    await _tap(t, find.widgetWithText(FilledButton, 'إيقاف'));
    expect(server.last('disable')['companySlug'], 'acme');
  });

  testWidgets('TAG-380: no company until one is picked, then the last one', (t) async {
    SharedPreferences.setMockInitialValues({});
    final server = _Server();
    await _open(t, server);
    // The server named its first company; the page does not take it.
    expect(server.calls.single, {'action': 'status'});
    expect(find.textContaining('اختار الشركة الأول'), findsOneWidget);
    expect(find.byKey(const ValueKey('codes-branch-سموحة')), findsNothing);
    expect(find.textContaining('اعمل كود'), findsNothing);
    expect(find.text('إيقاف الكل'), findsNothing);

    await _tap(t, find.byKey(const ValueKey('codes-company-menu')));
    await _tap(t, find.text('شركة ب (مفيش حملة شغالة)').last);
    expect(find.byKey(const ValueKey('codes-branch-سموحة')), findsOneWidget);
    expect(find.text('مفيش حملة شغالة للشركة في السلسلة دي'), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await _open(t, server);
    expect(server.calls.last['companySlug'], 'beta');
    expect(find.byKey(const ValueKey('codes-branch-سموحة')), findsOneWidget);
  });

  testWidgets('TAG-380: a saved company or chain that is gone', (t) async {
    SharedPreferences.setMockInitialValues({
      'branch_codes_company': 'deleted',
      'branch_codes_chain': 'deleted',
    });
    final server = _Server();
    await _open(t, _GoneServer(server));
    expect(find.textContaining('اختار الشركة الأول'), findsOneWidget);
    expect(find.byKey(const ValueKey('codes-chain-fathalla')), findsOneWidget);
    expect(server.calls.length, 2);
  });

  testWidgets('TAG-380: stop all asks with the company, then stops', (t) async {
    final server = _Server()..failedStops = 1;
    await _open(t, server);
    await _tap(t, find.text('إيقاف الكل'));
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('شركة أ')), findsOneWidget);
    expect(find.textContaining('فرعين في Fathalla Market'), findsOneWidget);
    expect(find.textContaining('3 موبايلات في آخر'), findsOneWidget);
    await _tap(t, find.text('إلغاء'));
    expect(server.asked('disableAll'), isFalse);
    await _tap(t, find.text('إيقاف الكل'));
    await _tap(t, find.text('وقّف أكواد شركة أ'));
    expect(server.last('disableAll'), {'action': 'disableAll', 'chainId': 'fathalla', 'companySlug': 'acme'});
    expect(_in('سموحة', 'موقوف'), findsOneWidget);
    expect(find.text('إيقاف الكل'), findsNothing);
    expect(find.textContaining('فرع واحد كودهم لسه شغال'), findsOneWidget);
  });

  testWidgets('TAG-380: the phones count follows by itself, not under a dialog', (t) async {
    final server = _Server();
    await _open(t, server);
    server.rows['سموحة'] = ['active', 5, 1];
    await t.pump(const Duration(seconds: 61));
    await t.pumpAndSettle();
    expect(_in('سموحة', '5 موبايلات'), findsOneWidget);

    // A failure keeps the last numbers.
    server.error = StateError('no');
    await t.pump(const Duration(seconds: 60));
    await t.pumpAndSettle();
    expect(_in('سموحة', '5 موبايلات'), findsOneWidget);
    server.error = null;

    await _tap(t, _in('سموحة', 'إيقاف'));
    final asked = server.calls.length;
    await t.pump(const Duration(seconds: 120));
    expect(server.calls.length, asked);
    await _tap(t, find.text('إلغاء'));

    // Hidden: nothing. Back on the page: at once.
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pump(const Duration(seconds: 120));
    expect(server.calls.length, asked);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pumpAndSettle();
    expect(server.calls.length, asked + 1);
  });

  test('TAG-380: «فرع» is not written twice', () {
    final s = AppStrings('ar');
    expect(s.branchCodesOneTitle('فرع ميامي'), 'كود فرع ميامي');
    expect(s.branchCodesOneTitle('سموحة'), 'كود فرع سموحة');
    expect(s.branchCodesOneTitle('فرعون'), 'كود فرع فرعون');
    expect(s.branchCodesNewTitle('فرع ميامي'), 'كود جديد لفرع ميامي');
    expect(s.branchCodesStopTitle('فرع ميامي'), 'توقف كود فرع ميامي؟');
  });

  testWidgets('TAG-379: a working code can be seen again', (t) async {
    final server = _Server()..old.add('ستانلي');
    await _open(t, server);
    expect(_in('عجمي ستار', 'إظهار'), findsNothing);
    expect(_in('فلمنج', 'إظهار'), findsNothing);
    expect(find.text('4821 7350'), findsNothing);
    await _tap(t, _in('سموحة', 'إظهار'));
    expect(server.last('show'), {'action': 'show', 'branchId': 'سموحة', 'companySlug': 'acme'});
    expect(find.text('4821 7350'), findsOneWidget);
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('شركة أ')), findsOneWidget);
    await _tap(t, find.text('نسخ'));
    expect(copied, ['4821 7350']);
    await _tap(t, find.text('تمام'));
    expect(find.text('4821 7350'), findsNothing);

    // Made before: says how, asks nothing.
    final asked = server.calls.length;
    await _tap(t, _in('ستانلي', 'إظهار'));
    expect(find.textContaining('بعد أول مندوب يدخل بيه'), findsOneWidget);
    expect(server.calls.length, asked);
  });

  testWidgets('the English name is saved alone', (t) async {
    final fs = FakeFirebaseFirestore();
    await fs.doc('retail_chains/fathalla').set({'name': 'أسواق فتح الله', 'slug': 'fathalla'});
    await _open(t, _Server(), firestore: fs);
    await _tap(t, find.byTooltip('اسم السلسلة بالإنجليزي'));
    await t.enterText(
      find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)),
      ' Fathalla ',
    );
    await _tap(t, find.text('حفظ'));
    expect((await fs.doc('retail_chains/fathalla').get()).data(), {
      'name': 'أسواق فتح الله',
      'slug': 'fathalla',
      'nameEn': 'Fathalla',
    });
  });

  testWidgets('a lost answer says to check first', (t) async {
    final server = _Server();
    await _open(t, server);
    server.error = FirebaseFunctionsException(message: '', code: 'deadline-exceeded');
    await _tap(t, _in('عجمي ستار', 'اعمل كود'));
    await _tap(t, find.text('اعمل لـ شركة أ'));
    expect(find.textContaining('شوف حالة الفرع قبل ما تعيد'), findsOneWidget);
    expect(find.text('حاول تاني'), findsOneWidget);
    server.error = null;
    await _tap(t, find.text('حاول تاني'));
    expect(_in('عجمي ستار', 'من غير كود'), findsOneWidget);
  });

  testWidgets('a refused request is not called a network problem', (t) async {
    final server = _Server()
      ..error = FirebaseFunctionsException(message: '', code: 'unauthenticated');
    await _open(t, server);
    expect(find.textContaining('حدّث الصفحة وجرّب تاني'), findsOneWidget);
    expect(find.textContaining('اتأكد من النت'), findsNothing);

    server.error = FirebaseFunctionsException(message: '', code: 'unavailable');
    await _tap(t, find.text('حاول تاني'));
    expect(find.textContaining('اتأكد من النت'), findsOneWidget);
  });

  testWidgets('an admin who is not super admin sees nothing', (t) async {
    await _open(t, _Server(), superAdmin: false);
    expect(find.byType(Scaffold), findsNothing);
  });

  testWidgets('on a phone', (t) async {
    await _open(t, _Server(), size: const Size(360, 780));
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('codes-chain-menu')), findsOneWidget);
    expect(_in('سموحة', '3 موبايلات'), findsOneWidget);
    await _tap(t, _in('سموحة', 'كود جديد'));
    expect(t.takeException(), isNull);
  });

  test('a chain saved without knowing its English name keeps the stored one', () {
    final old = RetailChainModel(id: 'a', name: 'أ', slug: 'a');
    expect(old.toFirestore().containsKey('nameEn'), isFalse);
    expect(old.copyWith(nameEn: '').toFirestore()['nameEn'], '');
    expect(
      RetailChainModel.fromMap({'name': 'أ', 'nameEn': 'A'}, 'a').copyWith(slug: 'b').nameEn,
      'A',
    );
  });

  final shots = Platform.environment['TAG270_SHOTS'];
  testWidgets('pictures', skip: shots == null, (t) async {
    await t.runAsync(() async {
      Future<void> load(String name, String path) => (FontLoader(name)
            ..addFont(File(path).readAsBytes().then(ByteData.sublistView)))
          .load();
      for (final f in ['Cairo', 'Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700']) {
        await load(f, 'assets/fonts/cairo/Cairo-Variable.ttf');
      }
      await load(
        'MaterialIcons',
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      );
    });
    Future<void> shot(String name, Size size) => t.runAsync(() async {
          final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
          final image = await layer.toImage(Offset.zero & size, pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
    const wide = Size(1200, 640), phone = Size(360, 780);
    await _open(t, _Server(), size: wide);
    await shot('admin-1', wide);
    await _tap(t, _in('سموحة', 'كود جديد'));
    await shot('admin-2', wide);
    await _tap(t, find.text('اعمل الكود'));
    await shot('admin-3', wide);
    await _tap(t, find.text('تمام'));
    await t.pumpWidget(const SizedBox());
    await _open(t, _Server(), size: phone);
    await shot('admin-phone', phone);
  });
}
