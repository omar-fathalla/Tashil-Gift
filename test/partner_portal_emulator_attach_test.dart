// TAG-89 review note 1: on an emulator build the partner-portal Firebase app
// (FirebaseScope) must be attached to the local emulators and must not start
// App Check, or portal routes would reach the real endpoints with the demo
// project. Source guard, like firebase_scope_test.dart: Firebase plugins can't
// run in a plain unit test.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final main = File('lib/main.dart').readAsStringSync();
  final config = File('lib/core/services/firebase_emulator_config.dart').readAsStringSync();

  test('attachFirebaseEmulators targets the app it is given', () {
    expect(config, contains('Future<void> attachFirebaseEmulators({FirebaseApp? app})'));
    for (final service in [
      'FirebaseFirestore.instanceFor(app: target)',
      'FirebaseAuth.instanceFor(app: target)',
      'FirebaseStorage.instanceFor(app: target)',
      'FirebaseFunctions.instanceFor(app: target',
    ]) {
      expect(config, contains(service), reason: '$service must use the given app');
    }
    expect(config, contains("defaultValue: '127.0.0.1'"));
  });

  test('main attaches the partner-portal app on emulator builds, without App Check', () {
    final start = main.indexOf('if (FirebaseScope.isPartnerPortal) {');
    expect(start, isNonNegative, reason: 'portal app block not found in main.dart');
    final block = main.substring(start, main.indexOf('authStateChanges()', start));
    final emulatorAt = block.indexOf('if (kFirebaseEmulator) {');
    final attachAt = block.indexOf('attachFirebaseEmulators(app: FirebaseScope.app)');
    final elseAt = block.indexOf('} else {');
    final appCheckAt = block.indexOf('activateFirebaseAppCheck(app: FirebaseScope.app)');
    expect(emulatorAt, isNonNegative);
    expect(attachAt, greaterThan(emulatorAt));
    expect(elseAt, greaterThan(attachAt));
    expect(appCheckAt, greaterThan(elseAt), reason: 'App Check must only run outside emulator builds');
  });
}
