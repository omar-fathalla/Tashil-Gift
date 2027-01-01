import 'dart:io';

import 'package:al_mraay/core/design/color_schemes.dart' show baselineSeed;
import 'package:al_mraay/core/theme/admin_theme.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/core/widgets/admin_scope.dart';
import 'package:al_mraay/core/widgets/m3_button_groups.dart';
import 'package:al_mraay/core/widgets/switch_point_branding.dart';
import 'package:al_mraay/core/widgets/tashil_gift_logo.dart';
import 'package:al_mraay/features/admin/presentation/admin_dashboard_page.dart';
import 'package:al_mraay/features/admin/presentation/widgets/admin_page_header.dart';
import 'package:al_mraay/features/auth/presentation/auth_screen.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart' as kit;
import 'package:shared_preferences/shared_preferences.dart';

const _probe = ValueKey('probe');

/// What a page, dialog, sheet or menu opened from the admin side looks like.
class _Probe extends StatelessWidget {
  const _Probe() : super(key: _probe);

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 300,
        child: M3ConnectedButtonGroup<int>(
          segments: const [
            M3ButtonSegment(value: 0, label: 'one'),
            M3ButtonSegment(value: 1, label: 'two'),
          ],
          selectedValue: 0,
          onSelected: (_) {},
        ),
      );
}

Color? _segmentColor(WidgetTester tester, String label) {
  final box = tester.widget<AnimatedContainer>(find
      .ancestor(of: find.text(label), matching: find.byType(AnimatedContainer))
      .first);
  return (box.decoration! as BoxDecoration).color;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final purple = ColorScheme.fromSeed(seedColor: baselineSeed);
  final olive = AppTheme.lightTheme.colorScheme;

  void expectAdmin(WidgetTester tester) {
    final context = tester.element(find.byKey(_probe));
    expect(AdminScope.of(context), isTrue);
    expect(Theme.of(context).colorScheme.primary, purple.primary);
    expect(kit.Theme.of(context).colorScheme.primary, purple.primary);
    expect(AppLogoScope.maybeOf(context), 'assets/branding/rep_app_logo.png');
    expect(_segmentColor(tester, 'one'), purple.secondaryContainer);
  }

  void expectOldLook(WidgetTester tester) {
    final context = tester.element(find.byKey(_probe));
    expect(AdminScope.of(context), isFalse);
    expect(Theme.of(context).colorScheme.primary, olive.primary);
    expect(AppLogoScope.maybeOf(context), isNull);
    expect(_segmentColor(tester, 'one'), olive.primary);
  }

  Future<void> open(
    WidgetTester tester,
    void Function(BuildContext context) action,
  ) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: AdminTheme(
        child: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => action(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  test('the app theme stays olive, the admin one follows the rep app', () {
    expect(AppTheme.defaultSeedColor, const Color(0xFF5C631D));
    expect(AdminTheme.light.colorScheme.primary, purple.primary);
    expect(
      AdminTheme.dark.colorScheme.primary,
      ColorScheme.fromSeed(
              seedColor: baselineSeed, brightness: Brightness.dark)
          .primary,
    );
  });

  test('component text styles have a size and the Cairo font', () {
    for (final theme in [AdminTheme.light, AdminTheme.dark]) {
      for (final style in [
        theme.appBarTheme.titleTextStyle,
        theme.dialogTheme.titleTextStyle,
        theme.navigationRailTheme.selectedLabelTextStyle,
        theme.inputDecorationTheme.labelStyle,
        theme.filledButtonTheme.style!.textStyle!.resolve({}),
      ]) {
        expect(style!.fontSize, isNotNull);
        expect(style.fontFamily, startsWith('Cairo'));
      }
    }
  });

  group('opened from an admin page', () {
    testWidgets('a dialog keeps the look', (tester) async {
      await open(
        tester,
        (c) => showDialog<void>(
            context: c, builder: (_) => const Dialog(child: _Probe())),
      );
      expectAdmin(tester);
    });

    testWidgets('a bottom sheet keeps the look', (tester) async {
      await open(
        tester,
        (c) => showModalBottomSheet<void>(
            context: c, builder: (_) => const Center(child: _Probe())),
      );
      expectAdmin(tester);
    });

    testWidgets('a menu keeps the look', (tester) async {
      await open(
        tester,
        (c) => showMenu<int>(
          context: c,
          position: RelativeRect.fill,
          items: const [PopupMenuItem(value: 1, height: 60, child: _Probe())],
        ),
      );
      expectAdmin(tester);
    });

    testWidgets('adminRoute keeps the look', (tester) async {
      await open(
        tester,
        (c) => Navigator.of(c)
            .push(adminRoute<void>((_) => const Scaffold(body: _Probe()))),
      );
      expectAdmin(tester);
    });

    testWidgets('a plain route (portal and rep previews) keeps the old look',
        (tester) async {
      await open(
        tester,
        (c) => Navigator.of(c).push(MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: _Probe()))),
      );
      expectOldLook(tester);
    });
  });

  testWidgets('dark mode of the app gives the dark admin theme',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      home: const AdminTheme(child: Scaffold(body: _Probe())),
    ));
    final scheme = Theme.of(tester.element(find.byKey(_probe))).colorScheme;
    expect(scheme.brightness, Brightness.dark);
    expect(scheme.primary, AdminTheme.dark.colorScheme.primary);
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('only the admin header loses its line at $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});

      Future<int> lines(Widget Function(Widget) wrap) async {
        await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: wrap(const Scaffold(
              body: Align(
                alignment: Alignment.topCenter,
                child: SwitchPointHeader(subtitle: 'sub'),
              ),
            )),
          ),
        ));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        return tester
            .widgetList<Container>(find.descendant(
                of: find.byType(SwitchPointHeader),
                matching: find.byType(Container)))
            .where((c) => switch (c.decoration) {
                  BoxDecoration(border: Border(:final bottom, :final top)) =>
                    bottom.width == 1 && top == BorderSide.none,
                  _ => false,
                })
            .length;
      }

      expect(await lines((child) => child), 1);
      expect(await lines((child) => AdminTheme(child: child)), 0);
    });
  }

  group('admin sign-in', () {
    testWidgets('/, /login and /auth are purple', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const ProviderScope(child: MyApp()));
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      for (final path in ['/', '/login', '/auth']) {
        final route = app.onGenerateInitialRoutes!(path).single;
        await tester.pumpWidget(ProviderScope(
          key: ValueKey(path),
          overrides: [
            authStateStreamProvider.overrideWith((ref) => Stream.value(null)),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            onGenerateInitialRoutes: (_) => [route],
            onGenerateRoute: (_) => null,
          ),
        ));
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(AuthScreen));
        expect(AdminScope.of(context), isTrue, reason: path);
        expect(Theme.of(context).colorScheme.primary, purple.primary);
      }
    });

    testWidgets('the dashboard page brings the look itself, while it downloads '
        'too', (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminDashboardPage(),
        ),
      ));
      final context = tester.element(find.byType(Scaffold).first);
      expect(AdminScope.of(context), isTrue);
      expect(Theme.of(context).colorScheme.primary, purple.primary);
    });
  });

  test('admin pages open with adminRoute; only the three previews are plain',
      () {
    final plain = <String>[];
    for (final file in Directory('lib/features/admin')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final text = file.readAsStringSync();
      for (final m in RegExp(
              r'(?:Material|Cupertino|M3)PageRoute(?:<\w+>)?\(\s*builder:\s*\(\w+\)\s*=>\s*(?:const )?(\w+)')
          .allMatches(text)) {
        plain.add(m[1]!);
      }
      expect(
        RegExp(r'PageRoute(?:Builder)?(?:<\w+>)?\(').allMatches(text).length,
        file.path.endsWith('admin_dashboard_screen.dart') ? 3 : 0,
        reason: file.path,
      );
    }
    expect(plain..sort(), [
      'ClientReceiptUploadScreen',
      'CompanyManagerPortalScreen',
      'CompanyManagerPortalScreen',
    ]);
  });

  test('the rules page opened from the shared invoices log keeps the look in '
      'the admin only; the prize pages there stay plain', () {
    final text = File(
            'lib/features/validation/presentation/invoices_log_screen.dart')
        .readAsStringSync();
    expect('AiBrainRulesScreen('.allMatches(text).length, 1);
    expect(
      text,
      matches(RegExp(r'Widget studio\(BuildContext _\) => AiBrainRulesScreen\('
          r'[\s\S]*?AdminScope\.of\(context\)\s*'
          r'\? adminRoute\(studio\)\s*'
          r': MaterialPageRoute\(builder: studio\)')),
    );
    expect('adminRoute('.allMatches(text).length, 1);
  });

  testWidgets('AdminPageHeader fits a phone with its actions', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: AdminTheme(
        child: Scaffold(
          body: AdminPageHeader(
            title: 'تكويد الشركات والمنتجات بالباركود',
            subtitle: 'إدارة كتالوج الشركات والمنتجات السحابية الموحدة',
            actions: [
              FilledButton(onPressed: () {}, child: const Text('شركة جديدة')),
              FilledButton.tonal(onPressed: () {}, child: const Text('استيراد')),
            ],
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(tester.getTopLeft(find.text('استيراد')).dy,
        greaterThan(tester.getBottomLeft(find.textContaining('إدارة')).dy));
  });
}
