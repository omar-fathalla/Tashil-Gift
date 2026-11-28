import 'dart:io';

import 'package:al_mraay/core/services/firebase_scope.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('routeUsesPartnerPortalApp', () {
    test('portal / agency routes use the isolated app', () {
      for (final u in [
        'https://gift.sw-point.com/portal/577',
        'https://gift.sw-point.com/p/577?role=brand_manager',
        'https://gift.sw-point.com/company/abc',
        'https://gift.sw-point.com/ops/1434',
        'https://gift.sw-point.com/agency/x',
        'https://gift.sw-point.com/#/ops/1434?event=e',
      ]) {
        expect(routeUsesPartnerPortalApp(Uri.parse(u)), isTrue, reason: u);
      }
    });
    test('rep and admin routes keep the default app', () {
      for (final u in [
        'https://gift.sw-point.com/c/577',
        'https://gift.sw-point.com/e/abc',
        'https://gift.sw-point.com/submit/x',
        'https://gift.sw-point.com/',
        'https://gift.sw-point.com/admin',
        'https://gift.sw-point.com/login',
      ]) {
        expect(routeUsesPartnerPortalApp(Uri.parse(u)), isFalse, reason: u);
      }
    });
  });

  test('staff admin on a portal link keeps the default app', () {
    expect(shouldUsePartnerPortalApp(portalRoute: true, defaultUserIsStaff: false), isTrue);
    expect(shouldUsePartnerPortalApp(portalRoute: true, defaultUserIsStaff: true), isFalse);
    expect(shouldUsePartnerPortalApp(portalRoute: false, defaultUserIsStaff: false), isFalse);
  });

  test('app name is stable', () {
    expect(kPartnerPortalAppName, 'partner-portal');
  });

  test('no service reaches the default Firebase singletons directly', () {
    final offenders = <String>[];
    final re = RegExp(r'Firebase(Firestore|Auth|Storage|Functions|AppCheck)\.instance\b(?!For)');
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('firebase_scope.dart') ||
          f.path.endsWith('main.dart') ||
          f.path.endsWith('app_check_bootstrap.dart') ||
          // Emulator-only wiring (FIREBASE_EMULATOR builds): it must attach
          // the default app's singletons to localhost, like main.dart.
          f.path.endsWith('firebase_emulator_config.dart')) {
        continue;
      }
      for (final line in f.readAsLinesSync()) {
        if (re.hasMatch(line) && !line.trim().startsWith('//')) offenders.add('${f.path}: $line');
      }
    }
    expect(offenders, isEmpty);
  });

  test('partner portal callables use the scoped functions provider', () {
    final src = File('lib/core/services/partner_portal_auth_service.dart').readAsStringSync();
    expect(src, contains('ref.watch(firebaseFunctionsProvider)'));
    expect(src, isNot(contains("FirebaseFunctions.instanceFor(region")));
  });

  // TAG-91: an emulator build must point both apps at the emulators and never
  // run App Check; prod and dev keep App Check on both apps.
  group('emulator build wiring', () {
    final main = File('lib/main.dart').readAsStringSync();
    final config = File('lib/core/services/firebase_emulator_config.dart').readAsStringSync();

    test('attachFirebaseEmulators targets the given app for every service', () {
      expect(config, contains('attachFirebaseEmulators({FirebaseApp? app})'));
      expect(config, contains('final target = app ?? Firebase.app();'));
      for (final s in [
        'FirebaseFirestore.instanceFor(app: target)',
        'FirebaseAuth.instanceFor(app: target)',
        'FirebaseStorage.instanceFor(app: target)',
        'FirebaseFunctions.instanceFor(app: target, region: kFunctionsRegion)',
      ]) {
        expect(config, contains(s), reason: s);
      }
      expect(config, isNot(contains('FirebaseFirestore.instance.')));
      expect(config, isNot(contains('FirebaseAuth.instance.')));
    });

    test('default app: emulators in an emulator build, App Check otherwise', () {
      expect(
        main,
        matches(RegExp(
          r'if \(kFirebaseEmulator\) \{\s*await attachFirebaseEmulators\(\);\s*\} else \{\s*try \{\s*'
          r'await activateFirebaseAppCheck\(\)',
        )),
      );
    });

    test('portal app: emulators and no App Check in an emulator build, before its auth is read', () {
      final init = main.indexOf('await FirebaseScope.init(');
      final attach = main.indexOf('await attachFirebaseEmulators(app: FirebaseScope.app);');
      final portalAuth = main.indexOf('await scopedAuth()', init);
      expect(init, greaterThan(0));
      expect(attach, greaterThan(init));
      expect(portalAuth, greaterThan(attach));
      expect(
        main,
        matches(RegExp(
          r'if \(kFirebaseEmulator\) \{[^{}]*await attachFirebaseEmulators\(app: FirebaseScope\.app\);\s*\} else \{\s*try \{\s*'
          r'await activateFirebaseAppCheck\(app: FirebaseScope\.app\)',
        )),
      );
      expect('activateFirebaseAppCheck('.allMatches(main).length, 2);
    });
  });
}
