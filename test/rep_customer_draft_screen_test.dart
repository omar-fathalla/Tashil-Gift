import 'dart:convert';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
// TAG-105: the page body is built from the M3 kit (package:material_ui).
import 'package:material_ui/material_ui.dart' as kit;
import 'package:shared_preferences/shared_preferences.dart';

/// TAG-120: customer name/phone survive a rebuild (reload) for 15 minutes,
/// are cleared by the shared reset, are never stored in the portal preview,
/// and an image-pick failure shows a translated hint without exception text.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final event = EventModel(
    id: 'evt-draft-1',
    eventName: 'حملة التجربة',
    welcomeTitle: '',
    welcomeMessage: '',
    targetCompany: 'DevCo',
    companyLogoUrl: '',
    minimumSpend: 100,
    termsAndConditions: '',
    gameType: 'spinTheWheel',
    allocatedPrizes: const [],
    createdAt: DateTime(2026, 12, 1),
  );
  const draftKey = 'rep_customer_draft_v1:event:evt-draft-1';

  Widget app({bool preview = false, Locale locale = const Locale('ar')}) {
    return ProviderScope(
      overrides: [localeProvider.overrideWith((ref) => locale)],
      child: MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('ar'), Locale('en'), Locale('hi')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: ClientReceiptUploadScreen(event: event, isPortalPreview: preview),
      ),
    );
  }

  String fieldText(WidgetTester tester, String id) {
    final f = tester.widget<kit.TextField>(find.byKey(ValueKey(id)));
    return f.controller?.text ?? '';
  }

  Future<void> setPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
  }

  testWidgets('restores a fresh draft into empty fields', (tester) async {
    await setPhone(tester);
    SharedPreferences.setMockInitialValues({
      draftKey: jsonEncode({
        'name': 'أحمد علي',
        'phone': '01012345678',
        'savedAt': DateTime.now().toUtc().toIso8601String(),
      }),
    });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(fieldText(tester, E2eIds.promoterCustomerName), 'أحمد علي');
    expect(fieldText(tester, E2eIds.promoterCustomerPhone), '01012345678');
  });

  testWidgets('an expired draft is not restored', (tester) async {
    await setPhone(tester);
    SharedPreferences.setMockInitialValues({
      draftKey: jsonEncode({
        'name': 'قديم',
        'phone': '010',
        'savedAt': DateTime.now()
            .subtract(const Duration(minutes: 20))
            .toUtc()
            .toIso8601String(),
      }),
    });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(fieldText(tester, E2eIds.promoterCustomerName), '');
  });

  testWidgets('typing is saved and comes back after a rebuild', (tester) async {
    await setPhone(tester);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey(E2eIds.promoterCustomerName)), 'منى');
    await tester.enterText(find.byKey(const ValueKey(E2eIds.promoterCustomerPhone)), '01099999999');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(draftKey), isNotNull);

    // Simulate the reload: a brand-new screen.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(fieldText(tester, E2eIds.promoterCustomerName), 'منى');
    expect(fieldText(tester, E2eIds.promoterCustomerPhone), '01099999999');
  });

  testWidgets('the shared reset clears the fields and the draft', (tester) async {
    await setPhone(tester);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey(E2eIds.promoterCustomerName)), 'منى');
    await tester.pump(const Duration(milliseconds: 500));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(draftKey), isNotNull);

    final dynamic state = tester.state(find.byType(ClientReceiptUploadScreen));
    state.debugResetFormForNextCustomer();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(fieldText(tester, E2eIds.promoterCustomerName), '');
    expect(prefs.getString(draftKey), isNull);
  });

  testWidgets('the brand portal preview never stores or restores', (tester) async {
    await setPhone(tester);
    SharedPreferences.setMockInitialValues({
      draftKey: jsonEncode({
        'name': 'أحمد',
        'phone': '010',
        'savedAt': DateTime.now().toUtc().toIso8601String(),
      }),
    });
    await tester.pumpWidget(app(preview: true));
    await tester.pumpAndSettle();
    expect(fieldText(tester, E2eIds.promoterCustomerName), '');
  });

  for (final code in ['ar', 'en', 'hi']) {
    testWidgets('image pick failure shows the translated hint ($code)', (tester) async {
      await setPhone(tester);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(app(locale: Locale(code)));
      await tester.pumpAndSettle();
      // The picker fails the way a blocked camera does on a phone.
      const channel = MethodChannel('plugins.flutter.io/image_picker');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => throw PlatformException(code: 'camera_access_denied'),
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
      final camera = find.byIcon(Icons.camera_alt_rounded);
      await tester.ensureVisible(camera);
      await tester.pumpAndSettle();
      await tester.tap(camera);
      await tester.pumpAndSettle();
      final expected = AppStrings.fromLocale(code).pickImageFailedAlert;
      expect(find.text(expected), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      expect(find.textContaining('camera_access_denied'), findsNothing);
      expect(find.textContaining('خطأ أثناء اختيار الصورة'), findsNothing);
    });
  }
}
