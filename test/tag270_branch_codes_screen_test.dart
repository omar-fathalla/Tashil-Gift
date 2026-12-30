// TAG-270: the super admin's branch codes page.
import 'dart:io';
import 'dart:ui' as ui;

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
  String defaultChain = 'fathalla';
  final rows = <String, List<Object>>{
    'سموحة': ['active', 3, 1],
    'ستانلي': ['active', 0, 2],
    'عجمي ستار': ['none', 0, 0],
    'فلمنج': ['disabled', 0, 0],
  };

  Future<Object?> call(Map<String, Object?> data) async {
    calls.add(data);
    if (error != null) throw error!;
    switch (data['action']) {
      case 'status':
        final chain = data['chainId'] ?? 'fathalla';
        return {
          'defaultChainId': defaultChain,
          'chains': [
            {'id': 'fathalla', 'name': 'أسواق فتح الله', 'nameEn': 'Fathalla Market', 'branches': 4, 'active': 2},
            {'id': 'carrefour', 'name': 'كارفور مصر', 'nameEn': '', 'branches': 0, 'active': 0},
          ],
          'chainId': chain,
          'rows': [
            if (chain == 'fathalla')
              for (final e in rows.entries)
                {'id': e.key, 'name': e.key, 'state': e.value[0], 'phones': e.value[1], 'activeCodes': e.value[2]},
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
    SharedPreferences.setMockInitialValues({});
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

  testWidgets('a first code: shown once, copied, not closed by a tap outside', (t) async {
    final server = _Server();
    await _open(t, server);
    await _tap(t, _in('عجمي ستار', 'اعمل كود'));
    expect(server.last('create'), {
      'action': 'create',
      'branchId': 'عجمي ستار',
      'signOutAll': false,
    });
    expect(find.text('4821 7350'), findsOneWidget);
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
    expect(server.last('createMissing')['chainId'], 'fathalla');
    expect(find.text('1111 2222'), findsOneWidget);
    expect(find.textContaining('1 فرع ما اتعملهمش كود'), findsOneWidget);
    await _tap(t, find.text('نسخ'));
    expect(copied, ['عجمي ستار: 1111 2222']);
  });

  testWidgets('another chain, and the one the app opens on', (t) async {
    final server = _Server();
    await _open(t, server);
    await _tap(t, find.byKey(const ValueKey('codes-chain-carrefour')));
    expect(server.calls.last, {'action': 'status', 'chainId': 'carrefour'});
    expect(find.text('مفيش فروع مسجلة في السلسلة دي'), findsOneWidget);
    expect(find.byKey(const ValueKey('codes-branch-سموحة')), findsNothing);
    await _tap(t, find.byTooltip('خليها تظهر الأول في الأبلكيشن'));
    expect(server.defaultChain, 'carrefour');
    expect(find.text('بتظهر الأول في الأبلكيشن'), findsOneWidget);
  });

  testWidgets('the English name is saved alone', (t) async {
    final fs = FakeFirebaseFirestore();
    await fs.doc('retail_chains/fathalla').set({'name': 'أسواق فتح الله', 'slug': 'fathalla'});
    await _open(t, _Server(), firestore: fs);
    await _tap(t, find.byTooltip('اسم السلسلة بالإنجليزي'));
    await t.enterText(find.byType(TextField), ' Fathalla ');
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
