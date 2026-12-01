import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/presentation/create_event_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

// TAG-36: the real campaign page, step by step, on a fake Firestore.

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  // Debug-only layout hints that the page already raised before TAG-36 (a
  // ListTile inside a coloured box; rows in the rules studio that overflow
  // with the wide test font). Unrelated to the steps.
  void ignoreListTileInkHint() {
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

  Future<void> tapKey(WidgetTester tester, String key) async {
    final f = find.byKey(ValueKey(key));
    await tester.ensureVisible(f);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(f);
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<FakeFirebaseFirestore> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ignoreListTileInkHint();
    final db = FakeFirebaseFirestore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          firebaseAuthProvider.overrideWithValue(MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: 'admin1'))),
        ],
        child: const MaterialApp(home: CreateEventScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    return db;
  }

  bool onStage(String text) => find.text(text).hitTestable().evaluate().isNotEmpty;

  testWidgets('next / back keep the typed name; only the current step is shown', (tester) async {
    final db = await pumpPage(tester);
    expect(onStage('البيانات الأساسية للحملة'), isTrue);
    expect(onStage('مراجعة وتفعيل الحملة'), isFalse);

    final name = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText?.startsWith('اسم الحملة') == true,
    );
    await tester.enterText(name, 'حملة خطوات');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    for (var i = 0; i < 4; i++) {
      await tapKey(tester, 'campaign-step-next');
    }
    expect(onStage('مراجعة وتفعيل الحملة'), isTrue);
    expect(onStage('البيانات الأساسية للحملة'), isFalse);
    expect(find.byKey(const ValueKey('campaign-step-next')), findsNothing);

    await tapKey(tester, 'campaign-step-0');
    expect(onStage('البيانات الأساسية للحملة'), isTrue);
    expect(find.text('حملة خطوات'), findsOneWidget, reason: 'going back keeps what was typed');

    // Moving forward saved a draft quietly.
    final drafts = await db.collection('event_drafts').get();
    expect(drafts.docs, hasLength(1));
    expect((drafts.docs.single.data()['event'] as Map)['eventName'], 'حملة خطوات');
  });

  testWidgets('save with an empty name opens the first step with the error', (tester) async {
    await pumpPage(tester);
    await tapKey(tester, 'campaign-step-4');
    final save = find.text('مراجعة وتفعيل الحملة');
    await tester.ensureVisible(save);
    await tester.pump();
    await tester.tap(save);
    await tester.pump(const Duration(milliseconds: 300));
    expect(onStage('البيانات الأساسية للحملة'), isTrue);
    expect(find.text('اسم الحملة مطلوب'), findsOneWidget);
  });
}
