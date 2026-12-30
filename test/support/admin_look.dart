import 'dart:io';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/theme/admin_theme.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// What the layout tests of the admin pages share (TAG-333 and after).

/// The widths and themes every admin page is checked at.
const adminLooks = [
  (width: 360.0, dark: false),
  (width: 360.0, dark: true),
  (width: 720.0, dark: false),
  (width: 1440.0, dark: false),
  (width: 1440.0, dark: true),
];

/// The real Cairo, so an overflow in a test is one a person would see.
Future<void> loadCairo() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  const weights = {'Regular': 'regular', 'Medium': '500', 'SemiBold': '600', 'Bold': '700', 'ExtraBold': '800'};
  for (final MapEntry(key: file, value: name) in weights.entries) {
    final bytes = File('assets/fonts/cairo_static/Cairo-$file.ttf').readAsBytesSync();
    for (final family in ['Cairo_$name', if (file == 'Regular') 'Cairo']) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  }
}

Future<void> settleAdmin(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Opens [page] as the admin opens it, signed in as a super admin.
Future<void> pumpAdminPage(
  WidgetTester tester,
  Widget page, {
  required double width,
  required bool dark,
  required FakeFirebaseFirestore db,
  List<Override> overrides = const [],
  double height = 3200,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    key: UniqueKey(),
    overrides: [
      firestoreProvider.overrideWithValue(db),
      firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'admin1'))),
      isAdminProvider.overrideWithValue(true),
      isSuperAdminProvider.overrideWithValue(true),
      ...overrides,
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: AdminTheme(child: Scaffold(body: page)),
      ),
    ),
  ));
  await settleAdmin(tester);
}

/// Runs [body] and returns the layout errors, each under the part it was seen
/// in. [body] calls `part` after each thing it opens.
Future<List<String>> layoutProblems(Future<void> Function(void Function(String name) part) body) async {
  final seen = <FlutterErrorDetails>[];
  final problems = <String>[];
  final before = FlutterError.onError;
  FlutterError.onError = seen.add;
  void part(String name) {
    for (final d in seen) {
      // A debug-only hint about ink under a coloured box, not a layout error.
      if (d.exceptionAsString().contains('ListTile background color or ink splashes')) continue;
      // A test has no plugins (the voice notes player asks for one).
      if (d.exceptionAsString().contains('MissingPluginException')) continue;
      final lines = d.toString().split('\n');
      final short = lines.where((l) => l.contains('overflowed') || l.contains('.dart:')).take(3).join(' ');
      problems.add('$name: ${short.isEmpty ? d.exceptionAsString().split('\n').first : short}');
    }
    seen.clear();
  }

  try {
    await body(part);
    part('end');
  } finally {
    FlutterError.onError = before;
  }
  return problems;
}

/// Closes every window over the page.
Future<void> closeAdminWindows(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
  await settleAdmin(tester);
}
