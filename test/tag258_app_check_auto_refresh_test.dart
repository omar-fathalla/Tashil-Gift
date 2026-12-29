// TAG-258: the device-check (App Check) token is renewed before it expires,
// on the same Firebase app it was activated for.
import 'dart:io';

import 'package:al_mraay/core/services/app_check_bootstrap.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAppCheck extends Fake implements FirebaseAppCheck {
  final calls = <String>[];
  final bool activateFails;
  _FakeAppCheck({this.activateFails = false});

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #activate) {
      calls.add('activate');
      return activateFails
          ? Future<void>.error(StateError('activate'))
          : Future<void>.value();
    }
    if (invocation.memberName == #setTokenAutoRefreshEnabled) {
      calls.add('autoRefresh:${invocation.positionalArguments.single}');
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  test('auto refresh is turned on once, after activate, on the same instance', () async {
    final appCheck = _FakeAppCheck();
    await startAppCheck(appCheck);
    expect(appCheck.calls, ['activate', 'autoRefresh:true']);
  });

  test('a failed activate does not turn the refresh on', () async {
    final appCheck = _FakeAppCheck(activateFails: true);
    await expectLater(startAppCheck(appCheck), throwsStateError);
    expect(appCheck.calls, ['activate']);
  });

  test('a failure (here: no Firebase app) never reaches the page', () async {
    await expectLater(activateFirebaseAppCheck(), completes);
  });

  test('no site key returns first, and emulator builds never activate', () {
    final bootstrap = File(
      'lib/core/services/app_check_bootstrap.dart',
    ).readAsStringSync();
    final body = bootstrap.substring(
      bootstrap.indexOf('Future<void> activateFirebaseAppCheck'),
    );
    expect(
      body.indexOf('return;'),
      lessThan(body.indexOf('await startAppCheck(')),
    );

    final main = File('lib/main.dart').readAsStringSync();
    final calls = RegExp(
      r'activateFirebaseAppCheck\(',
    ).allMatches(main).toList();
    expect(calls, hasLength(2));
    for (final call in calls) {
      final before = main.substring(0, call.start);
      final guard = before.lastIndexOf('if (kFirebaseEmulator) {');
      expect(before.indexOf('} else {', guard), greaterThan(guard));
    }
  });
}
