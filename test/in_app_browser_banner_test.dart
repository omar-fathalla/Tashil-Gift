import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// TAG-119: the "open in your browser" hint on the rep page.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const fbAndroid =
      'Mozilla/5.0 (Linux; Android 12; SM-M315F Build/SP1A.210812.016; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/131.0.6778.135 Mobile Safari/537.36 [FB_IAB/FB4A;FBAV/494.0.0.48.71;]';
  const igIos =
      'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 Instagram 345.0.0.24.95 (iPhone14,5; iOS 17_5; ar_EG; ar; scale=3.00; 1170x2532; 634163555)';
  const chromeAndroid =
      'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/138.0.0.0 Mobile Safari/537.36';

  final event = EventModel(
    id: 'evt-iab-1',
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

  Future<void> pumpWithUa(WidgetTester tester, String ua,
      {bool preview = false, Locale locale = const Locale('ar')}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    SharedPreferences.setMockInitialValues({});
    ClientReceiptUploadScreen.debugUserAgent = () => ua;
    addTearDown(() => ClientReceiptUploadScreen.debugUserAgent = null);
    await tester.pumpWidget(app(preview: preview, locale: locale));
    await tester.pumpAndSettle();
  }

  final notice = find.byKey(const ValueKey('in-app-browser-notice'));
  final openBtn = find.byKey(const ValueKey('in-app-browser-open'));
  final copyBtn = find.byKey(const ValueKey('in-app-browser-copy'));

  testWidgets('Facebook on Android: hint with Open in Chrome and Copy link; camera still works',
      (tester) async {
    await pumpWithUa(tester, fbAndroid);
    final s = AppStrings.fromLocale('ar');
    expect(notice, findsOneWidget);
    expect(find.text(s.inAppBrowserBodyAndroid), findsOneWidget);
    expect(openBtn, findsOneWidget);
    expect(copyBtn, findsOneWidget);
    expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
    expect(find.byIcon(Icons.photo_library_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Instagram on iPhone: Safari hint, no Chrome button (en)', (tester) async {
    await pumpWithUa(tester, igIos, locale: const Locale('en'));
    final s = AppStrings.fromLocale('en');
    expect(notice, findsOneWidget);
    expect(find.text(s.inAppBrowserBodyIos), findsOneWidget);
    expect(openBtn, findsNothing);
    expect(copyBtn, findsOneWidget);
  });

  testWidgets('Chrome on Android: no hint', (tester) async {
    await pumpWithUa(tester, chromeAndroid);
    expect(notice, findsNothing);
    expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);
  });

  testWidgets('brand portal preview never shows the hint', (tester) async {
    await pumpWithUa(tester, fbAndroid, preview: true);
    expect(notice, findsNothing);
  });

  testWidgets('Copy link: copied hint; blocked clipboard shows the link to copy by hand',
      (tester) async {
    await pumpWithUa(tester, fbAndroid);
    final s = AppStrings.fromLocale('ar');

    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    await tester.ensureVisible(copyBtn);
    await tester.tap(copyBtn);
    await tester.pumpAndSettle();
    expect(copied, isNotNull);
    expect(find.text(s.linkCopiedAlert), findsOneWidget);

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'Clipboard.setData') {
        throw PlatformException(code: 'clipboard_blocked');
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.tap(copyBtn);
    await tester.pumpAndSettle();
    expect(find.text(s.copyLinkManuallyTitle), findsOneWidget);
    expect(find.byKey(const ValueKey('in-app-browser-link-text')), findsOneWidget);
  });
}
