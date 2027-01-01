import 'dart:async';

import 'package:al_mraay/core/services/rep_device_id.dart';
import 'package:al_mraay/core/services/rep_session_guard.dart'
    show signInAnonymouslyOnce;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'core/services/anonymous_session_policy.dart';
import 'core/deferred/entry_preload.dart';
import 'core/design/app_localizations.dart'
    show WesternDigitsMaterialLocalizations;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/config/firebase_env_options.dart';
import 'core/services/app_check_bootstrap.dart';
import 'core/services/e2e_semantics.dart';
import 'core/services/emulator_auth_persistence.dart'
    if (dart.library.html) 'core/services/emulator_auth_persistence_web.dart';
import 'core/services/firebase_emulator_config.dart';
import 'core/services/firebase_scope.dart';
import 'core/theme/admin_theme.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/cairo_font_preload.dart';
import 'core/update/app_update_checker.dart';
import 'core/localization/locale_provider.dart';
import 'core/services/firebase_service.dart';
import 'core/utils/app_url_paths.dart';
import 'core/utils/app_url_strategy.dart';
import 'core/widgets/env_badge.dart';
import 'core/widgets/campaign_suspended_screen.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/games/presentation/emulator_fixture_gift_claim_screen.dart';
import 'features/games/presentation/emulator_missing_ledger_probe_screen.dart';
import 'features/admin/presentation/admin_dashboard_page.dart';
import 'features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'features/company_portal/presentation/company_portal_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // TAG-133: fetch Cairo while Firebase starts; awaited before runApp.
  startCairoPreload();
  // TAG-250: admin and portal code is not in main.dart.js. Fetch it while
  // Firebase starts, never on a rep link.
  preloadEntryPart(Uri.base);
  // Only with --dart-define=E2E_SEMANTICS=true (Maestro web, TAG-82 PR 3).
  enableE2eSemanticsIfRequested();
  configureAppPathUrlStrategy();
  
  // Filter out harmless Flutter Web engine Hot-Restart / disposed view assertions
  final originalOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    final msg = details.exceptionAsString();
    if (msg.contains('disposed EngineFlutterView') ||
        msg.contains('Trying to render a disposed EngineFlutterView')) {
      // Harmless web engine teardown noise during hot-restart or browser tab refresh
      return;
    }
    if (originalOnError != null) {
      originalOnError(details);
    } else {
      FlutterError.presentError(details);
    }
  };

  // 2.0.172: never hang the splash. Firebase init gets a timeout + one retry,
  // App Check activation and the device id are bounded (they are optional).
  // FIREBASE_EMULATOR uses a demo- project and localhost ports only.
  // APP_ENV picks the project: prod (default, tashil-gift) or dev
  // (tashil-gift-dev). A dev build without its config stops here instead of
  // falling back to production.
  final FirebaseOptions firebaseOptions;
  try {
    firebaseOptions = kFirebaseEmulator
        ? kFirebaseEmulatorOptions
        : currentEnvFirebaseOptions;
  } on DevFirebaseConfigMissing catch (e) {
    runApp(_EnvConfigErrorApp(message: e.toString()));
    return;
  }
  if (kFirebaseEmulator) {
    await clearEmulatorAuthPersistence();
  }
  for (var attempt = 0; attempt < 2; attempt++) {
    try {
      await Firebase.initializeApp(
        options: firebaseOptions,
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

  // Field reps never see a login form. Anonymous Auth is their only session,
  // so it is created only on public link routes, not on admin visits (M4).
  try {
    if (routeNeedsAnonymousSession(Uri.base)) {
      // On web the persisted session is restored asynchronously; wait for it so
      // a returning rep keeps the same anonymous uid (and their receipts).
      await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 5));
    }
  } catch (_) {}
  // 2.0.148+204: portal routes run on an isolated named Firebase app so
  // partner sign-in/out never touches the rep's anonymous session.
  try {
    await FirebaseScope.init(
      entryUri: Uri.base,
      options: firebaseOptions,
    );
    if (FirebaseScope.isPartnerPortal) {
      if (kFirebaseEmulator) {
        // TAG-91: the portal app needs the emulators too, and no App Check.
        await attachFirebaseEmulators(app: FirebaseScope.app);
      } else {
        try {
          await activateFirebaseAppCheck(app: FirebaseScope.app)
              .timeout(const Duration(seconds: 8));
        } catch (_) {}
      }
      await scopedAuth()
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 5));
    }
  } catch (_) {}
  try {
    if (scopedAuth().currentUser == null &&
        routeNeedsAnonymousSession(Uri.base)) {
      final signIn = signInAnonymouslyOnce(scopedAuth());
      if (routeOpensBeforeAnonymousSession(Uri.base)) {
        // TAG-252: the device check behind this can take 8 s on a phone. Open
        // the page now; the rep screen joins this sign-in before it reads.
        unawaited(signIn.catchError((Object e) {
          debugPrint('[Main] anonymous sign-in failed: $e');
        }));
      } else {
        await signIn.timeout(const Duration(seconds: 8));
      }
    }
  } catch (e) {
    // TAG-81: was swallowed silently (e.g. anonymous auth disabled), which
    // later surfaced only as a generic permission-denied on the rep link.
    debugPrint('[Main] anonymous sign-in failed: $e');
  }

  try {
    await RepDeviceId.init().timeout(const Duration(seconds: 4));
  } catch (_) {}
  // TAG-133: no tofu on the first frame; at most 3s, then start anyway.
  await awaitCairoFonts();
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

final GlobalKey<ScaffoldMessengerState> _updateMessengerKey =
    GlobalKey<ScaffoldMessengerState>();
final AppUpdateChecker _updateChecker =
    AppUpdateChecker(messengerKey: _updateMessengerKey);

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  /// Resolves the actual route URI whether loaded via clean path, legacy hash (#),
  /// or directly in the browser address bar on Flutter Web.
  Uri _resolveRouteUri(RouteSettings settings) {
    var raw = settings.name ?? '/';

    // 1. If raw contains a hash fragment prefix (e.g. /#/ops/1434?event=... or #/c/1434)
    if (raw.startsWith('/#') || raw.startsWith('#')) {
      final stripped = raw.replaceFirst(RegExp(r'^/?#?!?/?'), '/');
      var parsed = Uri.parse(stripped);
      if (kIsWeb) {
        final base = Uri.base;
        if (parsed.queryParameters.isEmpty && base.queryParameters.isNotEmpty) {
          parsed = parsed.replace(queryParameters: base.queryParameters);
        }
      }
      return parsed;
    }

    if (kIsWeb) {
      final base = Uri.base;

      // 2. If base has a hash fragment (e.g. browser URL is http://localhost/#/ops/1434)
      if (base.fragment.isNotEmpty) {
        final frag = base.fragment.replaceFirst(RegExp(r'^!?/?'), '/');
        final parsed = Uri.parse(frag);
        if (parsed.queryParameters.isEmpty && base.queryParameters.isNotEmpty) {
          return parsed.replace(queryParameters: base.queryParameters);
        }
        return parsed;
      }

      // 3. If raw is empty or root '/', but base has a deep path
      if (raw == '/' || raw.isEmpty) {
        if (base.path.isNotEmpty && base.path != '/') {
          final full = base.query.isNotEmpty ? '${base.path}?${base.query}' : base.path;
          return Uri.parse(full);
        }
      }

      // 4. Ensure query parameters from base are preserved if raw omitted them
      final parsedRaw = Uri.parse(raw);
      if (parsedRaw.queryParameters.isEmpty && base.queryParameters.isNotEmpty) {
        return parsedRaw.replace(queryParameters: base.queryParameters);
      }
      return parsedRaw;
    }

    return Uri.parse(raw);
  }

  /// Single-resolution route builder for any given URI.
  /// Prevents Flutter Navigator from decomposing deep links into multiple intermediate routes.
  Route<dynamic> _buildRouteForUri(Uri rawUri, {RouteSettings? originalSettings}) {
    // TAG-178: /C/2027 is the rep link too, not an unknown route.
    final uri = withLowercaseRouteRoot(rawUri);
    final effectiveSettings = RouteSettings(
      name: uri.toString(),
      arguments: originalSettings?.arguments,
    );

    // 1. Direct Event Link (/event/xyz or /e/xyz)
    if (uri.pathSegments.length >= 2 && (uri.pathSegments[0] == 'event' || uri.pathSegments[0] == 'e')) {
      final eventId = uri.pathSegments[1].trim();
      if (eventId.isEmpty) {
        return MaterialPageRoute(
          builder: (context) => const CampaignSuspendedScreen(
            portalType: SuspendedPortalType.promoter,
            event: null,
            companySlug: '',
            companyName: 'الرابط غير صالح',
          ),
          settings: effectiveSettings,
        );
      }
      return MaterialPageRoute(
        builder: (context) => ClientReceiptUploadScreen(
          companySlug: '',
          initialEventId: eventId,
        ),
        settings: effectiveSettings,
      );
    }

    // 2. Direct Event Operations Portal Link (/event-portal/xyz or /ep/xyz)
    if (uri.pathSegments.length >= 2 && (uri.pathSegments[0] == 'event-portal' || uri.pathSegments[0] == 'ep')) {
      final eventId = uri.pathSegments[1].trim();
      if (eventId.isEmpty) {
        return MaterialPageRoute(
          builder: (context) => const CampaignSuspendedScreen(
            portalType: SuspendedPortalType.agency,
            event: null,
            companySlug: '',
            companyName: 'الرابط غير صالح',
          ),
          settings: effectiveSettings,
        );
      }
      return MaterialPageRoute(
        builder: (context) => CompanyPortalPage(
          companySlug: '',
          initialEventId: eventId,
          isAgencyOpsMode: true,
          requirePortalAuth: true,
        ),
        settings: effectiveSettings,
      );
    }

    // 3. Promoter & In-Store submission link (/c/unilever or /client/adco or /promoter/512)
    if (uri.pathSegments.length >= 2 && (uri.pathSegments[0] == 'c' || uri.pathSegments[0] == 'client' || uri.pathSegments[0] == 'promoter')) {
      final slug = uri.pathSegments[1].trim();
      final eventId = uri.queryParameters['event'] ?? uri.queryParameters['id'];
      if (slug.isEmpty && (eventId == null || eventId.trim().isEmpty)) {
        return MaterialPageRoute(
          builder: (context) => const CampaignSuspendedScreen(
            portalType: SuspendedPortalType.promoter,
            event: null,
            companySlug: '',
            companyName: 'الرابط غير صالح',
          ),
          settings: effectiveSettings,
        );
      }
      return MaterialPageRoute(
        builder: (context) => ClientReceiptUploadScreen(
          companySlug: slug,
          initialEventId: eventId,
        ),
        settings: effectiveSettings,
      );
    }

    // 4. Agency Operations & Field Management Portal link (/ops/unilever or /agency/adco or /operations/512)
    if (uri.pathSegments.length >= 2 &&
        (uri.pathSegments[0] == 'ops' || uri.pathSegments[0] == 'agency' || uri.pathSegments[0] == 'operations')) {
      final slug = uri.pathSegments[1].trim();
      final eventId = uri.queryParameters['event'] ?? uri.queryParameters['id'];
      if (slug.isEmpty && (eventId == null || eventId.trim().isEmpty)) {
        return MaterialPageRoute(
          builder: (context) => const CampaignSuspendedScreen(
            portalType: SuspendedPortalType.agency,
            event: null,
            companySlug: '',
            companyName: 'الرابط غير صالح',
          ),
          settings: effectiveSettings,
        );
      }
      return MaterialPageRoute(
        builder: (context) => CompanyPortalPage(
          companySlug: slug,
          initialEventId: eventId,
          isAgencyOpsMode: true,
          requirePortalAuth: true,
        ),
        settings: effectiveSettings,
      );
    }

    // 5. Brand Executive Master Portal link (/portal/unilever or /p/juhayna or /brand/512 or /company/adco)
    if (uri.pathSegments.length >= 2 &&
        (uri.pathSegments[0] == 'portal' || uri.pathSegments[0] == 'p' || uri.pathSegments[0] == 'brand' || uri.pathSegments[0] == 'company')) {
      final slug = uri.pathSegments[1].trim();
      final eventId = uri.queryParameters['event'] ?? uri.queryParameters['id'];
      if (slug.isEmpty && (eventId == null || eventId.trim().isEmpty)) {
        return MaterialPageRoute(
          builder: (context) => const CampaignSuspendedScreen(
            portalType: SuspendedPortalType.manager,
            event: null,
            companySlug: '',
            companyName: 'الرابط غير صالح',
          ),
          settings: effectiveSettings,
        );
      }
      return MaterialPageRoute(
        builder: (context) => CompanyPortalPage(
          companySlug: slug,
          initialEventId: eventId,
          isAgencyOpsMode: false,
          requirePortalAuth: true,
        ),
        settings: effectiveSettings,
      );
    }

    final normalizedPath = uri.path.replaceAll(RegExp(r'/+$'), '');

    switch (normalizedPath) {
      case '/admin':
        return MaterialPageRoute(
          builder: (context) => const AdminAuthGuard(),
          settings: effectiveSettings,
        );
      case '/portal':
      case '/p':
      case '/company':
        final slug = (uri.queryParameters['company'] ?? uri.queryParameters['slug'] ?? '').trim();
        final eventId = uri.queryParameters['event'] ?? uri.queryParameters['id'];
        if (slug.isEmpty && (eventId == null || eventId.trim().isEmpty)) {
          return MaterialPageRoute(
            builder: (context) => const CampaignSuspendedScreen(
              portalType: SuspendedPortalType.manager,
              event: null,
              companySlug: '',
              companyName: 'الرابط غير صالح',
            ),
            settings: effectiveSettings,
          );
        }
        return MaterialPageRoute(
          builder: (context) => CompanyPortalPage(
            companySlug: slug,
            initialEventId: eventId,
            requirePortalAuth: true,
          ),
          settings: effectiveSettings,
        );
      case '/ops':
      case '/agency':
      case '/operations':
        final slug = (uri.queryParameters['company'] ?? uri.queryParameters['slug'] ?? '').trim();
        final eventId = uri.queryParameters['event'] ?? uri.queryParameters['id'];
        if (slug.isEmpty && (eventId == null || eventId.trim().isEmpty)) {
          return MaterialPageRoute(
            builder: (context) => const CampaignSuspendedScreen(
              portalType: SuspendedPortalType.agency,
              event: null,
              companySlug: '',
              companyName: 'الرابط غير صالح',
            ),
            settings: effectiveSettings,
          );
        }
        return MaterialPageRoute(
          builder: (context) => CompanyPortalPage(
            companySlug: slug,
            initialEventId: eventId,
            isAgencyOpsMode: true,
            requirePortalAuth: true,
          ),
          settings: effectiveSettings,
        );
      case '/submit':
      case '/c':
      case '/client':
      case '/promoter':
        final slug = (uri.queryParameters['company'] ?? uri.queryParameters['slug'] ?? '').trim();
        final eventId = uri.queryParameters['event'] ?? uri.queryParameters['id'];
        if (slug.isEmpty && (eventId == null || eventId.trim().isEmpty)) {
          return MaterialPageRoute(
            builder: (context) => const CampaignSuspendedScreen(
              portalType: SuspendedPortalType.promoter,
              event: null,
              companySlug: '',
              companyName: 'الرابط غير صالح',
            ),
            settings: effectiveSettings,
          );
        }
        return MaterialPageRoute(
          builder: (context) => ClientReceiptUploadScreen(
            companySlug: slug,
            initialEventId: eventId,
          ),
          settings: effectiveSettings,
        );
      case EmulatorFixtureGiftClaimScreen.route:
        return MaterialPageRoute(
          builder: (context) => const EmulatorFixtureGiftClaimScreen(),
          settings: effectiveSettings,
        );
      case EmulatorMissingLedgerProbeScreen.route:
        return MaterialPageRoute(
          builder: (context) => const EmulatorMissingLedgerProbeScreen(),
          settings: effectiveSettings,
        );
      case '/login':
      case '/auth':
        return adminRoute(
          (context) => const AuthScreen(),
          settings: effectiveSettings,
        );
      case '':
      case '/':
      default:
        return MaterialPageRoute(
          builder: (context) => const AdminAuthGuard(),
          settings: effectiveSettings,
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final currentLocale = ref.watch(localeProvider);
    final isAr = currentLocale.languageCode == 'ar';

    _updateChecker.start();
    return MaterialApp(
      title: 'Tashil Gift',
      scaffoldMessengerKey: _updateMessengerKey,
      theme: AppTheme.getLightTheme(),
      darkTheme: AppTheme.getDarkTheme(),
      themeMode: themeMode,
      localizationsDelegates: const [
        // TAG-105: Material strings for pages built with the M3 kit
        // (package:material_ui has its own MaterialLocalizations type).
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
      locale: currentLocale,
      builder: (context, child) {
        return EnvBadge(
          child: Directionality(
            textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      onGenerateInitialRoutes: (initialRouteName) {
        final uri = _resolveRouteUri(RouteSettings(name: initialRouteName));
        return [
          _buildRouteForUri(uri),
        ];
      },
      onGenerateRoute: (settings) {
        final uri = _resolveRouteUri(settings);
        return _buildRouteForUri(uri, originalSettings: settings);
      },
    );
  }
}

class AdminAuthGuard extends StatelessWidget {
  const AdminAuthGuard({super.key});

  @override
  Widget build(BuildContext context) => const AdminTheme(child: _AdminAuthGate());
}

class _AdminAuthGate extends ConsumerWidget {
  const _AdminAuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    try {
      final isAdmin = ref.watch(isAdminProvider);
      if (isAdmin) {
        return const AdminDashboardPage();
      }

      final authState = ref.watch(authStateStreamProvider);
      return authState.when(
        data: (user) {
          if (user != null && !user.isAnonymous) {
            final claims = ref.watch(authClaimsProvider);
            if (claims.isLoading) {
              final colorScheme = Theme.of(context).colorScheme;
              return Scaffold(
                backgroundColor: colorScheme.surface,
                body: Center(
                  child: CircularProgressIndicator(color: colorScheme.primary),
                ),
              );
            }
          }
          return const AuthScreen();
        },
        loading: () {
          final colorScheme = Theme.of(context).colorScheme;
          return Scaffold(
            backgroundColor: colorScheme.surface,
            body: Center(
              child: CircularProgressIndicator(
                color: colorScheme.primary,
              ),
            ),
          );
        },
        error: (error, stack) => const AuthScreen(),
      );
    } catch (_) {
      return const AuthScreen();
    }
  }
}




/// Shown only by an APP_ENV=dev build whose dev Firebase config is missing.
class _EnvConfigErrorApp extends StatelessWidget {
  const _EnvConfigErrorApp({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              'بيئة التطوير (dev) لسه ما اتظبطتش.\n\n$message',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
