// TAG-239: the rep app. Same rep screens as the web link, without the admin
// dashboard and the portals (test/tag239_rep_app_test.dart keeps them out).
//
//   flutter build apk --debug --flavor dev -t lib/main_rep.dart \
//       --dart-define=APP_ENV=dev
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_env.dart';
import 'core/config/firebase_env_options.dart';
import 'core/design/app_localizations.dart'
    show WesternDigitsMaterialLocalizations;
import 'core/design/color_schemes.dart' show baselineSeed;
import 'core/localization/locale_provider.dart';
import 'core/services/app_check_bootstrap.dart';
import 'core/services/e2e_semantics.dart';
import 'core/services/firebase_emulator_config.dart';
import 'core/services/firebase_scope.dart';
import 'core/services/rep_app_session.dart';
import 'core/services/rep_device_id.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/cairo_font_preload.dart';
import 'core/widgets/env_badge.dart';
import 'core/widgets/env_config_error_app.dart';
import 'core/widgets/tashil_gift_logo.dart';
import 'features/client_portal/presentation/rep_home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  startCairoPreload();
  enableE2eSemanticsIfRequested();

  final FirebaseOptions options;
  try {
    options = kFirebaseEmulator
        ? kFirebaseEmulatorOptions
        : currentEnvFirebaseOptions;
  } on EnvConfigException catch (e) {
    runApp(EnvConfigErrorApp(error: e));
    return;
  }
  // Same limits as main.dart: nothing optional may hang the start.
  for (var attempt = 0; attempt < 2; attempt++) {
    try {
      await Firebase.initializeApp(
        options: options,
      ).timeout(const Duration(seconds: 12));
      break;
    } catch (e) {
      debugPrint('Firebase init attempt ${attempt + 1} failed: $e');
      if (Firebase.apps.isNotEmpty) break;
    }
  }
  if (kFirebaseEmulator) {
    await attachFirebaseEmulators();
  } else {
    try {
      await activateFirebaseAppCheck().timeout(const Duration(seconds: 8));
    } catch (_) {}
  }
  try {
    await startRepAppSession(scopedAuth());
  } catch (e) {
    debugPrint('[RepApp] session start failed: $e');
  }
  try {
    await RepDeviceId.init().timeout(const Duration(seconds: 4));
  } catch (_) {}
  await awaitCairoFonts();
  runApp(const ProviderScope(child: RepApp()));
}

class RepApp extends ConsumerWidget {
  const RepApp({super.key, this.home = const RepHomePage()});

  final Widget home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    return MaterialApp(
      title: 'Tashil Gift',
      debugShowCheckedModeBanner: !kIsDevEnv,
      // The default Material 3 purple (Mohamed, 2026-12-29). The web link keeps
      // AppTheme.defaultSeedColor.
      theme: AppTheme.getLightTheme(seedColor: baselineSeed),
      darkTheme: AppTheme.getDarkTheme(seedColor: baselineSeed),
      themeMode: ref.watch(themeModeProvider),
      localizationsDelegates: const [
        WesternDigitsMaterialLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ar', ''),
        Locale('en', ''),
        Locale('hi', ''),
      ],
      locale: locale,
      builder: (context, child) => EnvBadge(
        child: Directionality(
          textDirection: locale.languageCode == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: AppLogoScope(
            asset: 'assets/branding/rep_app_logo.png',
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
      home: home,
    );
  }
}
