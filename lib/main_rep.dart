// TAG-239: the rep app. Same rep screens as the web link, without the admin
// dashboard and the portals (test/tag239_rep_app_test.dart keeps them out).
//
//   flutter build apk --debug --flavor dev -t lib/main_rep.dart \
//       --dart-define=APP_ENV=dev
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/config/app_env.dart';
import 'core/config/firebase_env_options.dart' show EnvConfigException;
import 'core/design/app_localizations.dart'
    show WesternDigitsMaterialLocalizations;
import 'core/design/color_schemes.dart' show baselineSeed;
import 'core/localization/locale_provider.dart';
import 'core/localization/rep_app_language.dart';
import 'core/services/camera_recovery.dart';
import 'core/services/e2e_semantics.dart';
import 'core/services/firebase_scope.dart';
import 'core/services/firebase_service.dart';
import 'core/services/rep_app_session.dart';
import 'core/services/rep_campaign_source.dart';
import 'core/services/rep_device_id.dart';
import 'core/services/rep_firebase_start.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/cairo_font_preload.dart';
import 'core/theme/rep_app_theme_mode.dart';
import 'core/widgets/env_badge.dart';
import 'core/widgets/env_config_error_app.dart';
import 'core/widgets/rep_app_scope.dart';
import 'core/widgets/tashil_gift_logo.dart';
import 'features/app_account/domain/account_controller.dart';
import 'features/app_account/presentation/app_root.dart';
import 'features/client_portal/domain/branch_logs.dart';
import 'features/client_portal/domain/rep_app_links.dart';
import 'features/client_portal/domain/rep_app_update.dart';
import 'features/client_portal/domain/rep_queue.dart';
import 'features/client_portal/offline/branch_log_files.dart';
import 'features/client_portal/offline/rep_queue_controller.dart';
import 'features/client_portal/offline/rep_queue_worker.dart';
import 'features/client_portal/presentation/rep_home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // TAG-269: Cairo is in the app, so the first open with no network has it.
  GoogleFonts.config.allowRuntimeFetching = false;
  // TAG-244: before anything waits, so no link is missed.
  final links = RepAppLinks()..start();
  final savedLocale = RepAppLanguage.load();
  final savedTheme = RepAppThemeMode.load();
  // TAG-324: reads the phone only. Its Firebase app starts when it is used.
  final account = repAppAccount();
  final savedAccount = account?.load().timeout(
    const Duration(seconds: 1),
    onTimeout: () {},
  );
  startCairoPreload();
  enableE2eSemanticsIfRequested();
  // TAG-242: only Android closes the app behind the camera.
  final recovery = defaultTargetPlatform == TargetPlatform.android
      ? (CameraRecovery()..start())
      : null;

  try {
    await startRepFirebase();
  } on EnvConfigException catch (e) {
    runApp(EnvConfigErrorApp(error: e));
    return;
  }
  try {
    await startRepAppSession(scopedAuth());
  } catch (e) {
    debugPrint('[RepApp] session start failed: $e');
  }
  try {
    await RepDeviceId.init().timeout(const Duration(seconds: 4));
  } catch (_) {}
  final queue = await _startQueue();
  await awaitCairoFonts();
  final locale = await savedLocale;
  final theme = await savedTheme;
  await savedAccount;
  runApp(
    ProviderScope(
      overrides: [
        localeProvider.overrideWith((ref) => locale),
        themeModeProvider.overrideWith((ref) => theme),
        cameraRecoveryProvider.overrideWithValue(recovery),
        repAppLinksProvider.overrideWithValue(links),
        repQueueProvider.overrideWithValue(queue),
        branchLogsProvider.overrideWithValue(
          BranchLogs(files: phoneBranchLogFiles()),
        ),
        accountControllerProvider.overrideWithValue(account),
        repCampaignSourceProvider.overrideWith((ref) {
          final source = RepCampaignSource(ref.watch(firestoreProvider));
          ref.onDispose(source.dispose);
          return source;
        }),
        repAppUpdateProvider.overrideWithValue(
          RepAppUpdate(
            read: () => readRepAppConfig(scopedAuth(), scopedFirestore()),
          ),
        ),
      ],
      child: AppRoot(
        rep: (_) => const RepApp(),
        account: (home) => RepApp(home: home),
      ),
    ),
  );
}

/// TAG-353: null (the rep sign-in alone, nothing read or asked for accounts)
/// where people accounts are off, which is production for now.
@visibleForTesting
AccountController? repAppAccount({
  bool enabled = kPeopleAccountsEnabled,
  bool agencyEnabled = kAgencyAccountsEnabled,
}) => enabled ? AccountController(agencyEnabled: agencyEnabled) : null;

/// TAG-271: receipts taken with no network. The app opens without it when it
/// cannot start.
Future<RepQueue?> _startQueue() async {
  try {
    final queue = RepQueueController(
      store: await openRepQueueStore(),
      server: repQueueServer(),
    );
    unawaited(queue.start());
    return queue;
  } catch (e) {
    debugPrint('[RepApp] offline queue not started: ${e.runtimeType}');
    return null;
  }
}

class RepApp extends ConsumerWidget {
  const RepApp({super.key, this.home = const RepHomePage()});

  final Widget home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    RepAppLanguage.keep(ref);
    RepAppThemeMode.keep(ref);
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
            child: RepAppScope(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
      // One page. The first route may be a link, which RepAppLinks reads.
      onGenerateInitialRoutes: (_) => [
        MaterialPageRoute<void>(builder: (_) => home),
      ],
      onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => home),
    );
  }
}
