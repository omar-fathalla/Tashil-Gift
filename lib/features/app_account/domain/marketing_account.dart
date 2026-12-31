import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'account_backend.dart' show startNamedApp;
import 'account_controller.dart';
import 'marketing_join.dart';
import 'marketing_phone_code.dart';

/// TAG-395: what «حسابي» shows. The server (functions/portal_self.js) decides
/// every change. The number, the email and the passwords never go in a log.
@immutable
class MarketingAccount {
  const MarketingAccount({
    required this.name,
    required this.phone,
    required this.email,
    required this.manager,
  });

  factory MarketingAccount.fromJson(Map<dynamic, dynamic> json) =>
      MarketingAccount(
        name: '${json['name'] ?? ''}',
        phone: '${json['phone'] ?? ''}',
        email: '${json['email'] ?? ''}',
        manager: json['manager'] == true,
      );

  final String name;

  /// `+201xxxxxxxxx`.
  final String phone;

  /// Empty when there is none.
  final String email;
  final bool manager;

  MarketingAccount copyWith({String? phone, String? email}) => MarketingAccount(
    name: name,
    phone: phone ?? this.phone,
    email: email ?? this.email,
    manager: manager,
  );
}

extension MarketingAccountActions on AccountController {
  Future<MarketingAccount> readMine() async =>
      MarketingAccount.fromJson(await askOwn({'action': 'me'}));

  Future<void> changePassword(String now, String next) => askOwn({
    'action': 'changePassword',
    'password': now,
    'newPassword': next,
  });

  /// The email as it was kept.
  Future<String> changeEmail(String email) async =>
      '${(await askOwn({'action': 'changeEmail', 'email': email}))['email']}';

  /// Before a code is sent, so nobody waits for one that cannot help.
  Future<void> checkNewPhone(String password, String phone) => askOwn({
    'action': 'changePhoneCheck',
    'password': password,
    'phone': phone,
  });

  /// [phoneToken] proves the new number. The number as it was kept.
  Future<String> changePhone(String password, String phoneToken) async {
    final answer = await askOwn({
      'action': 'changePhone',
      'password': password,
      'phoneToken': phoneToken,
    });
    return '${answer['phone']}';
  }
}

/// Confirms a new number on a Firebase app of its own: on `partner-portal` it
/// would sign the person out, and the default app belongs to the rep.
abstract class NewPhoneBackend {
  /// True: Android read the code by itself and the number is confirmed.
  /// [onConfirmed] when that comes later.
  Future<bool> sendCode(String phone, {required VoidCallback onConfirmed});
  Future<void> confirm(String code);

  /// Of the confirmed number.
  Future<String> idToken();
  Future<void> signOut();
}

const kNewPhoneAppName = 'new-phone';

class FirebaseNewPhoneBackend implements NewPhoneBackend {
  FirebaseApp get _app => Firebase.app(kNewPhoneAppName);
  FirebaseAuth get _auth => FirebaseAuth.instanceFor(app: _app);

  Future<FirebaseApp>? _starting;
  late final _code = PhoneCode(_start, () => _auth);

  Future<void> _start() async {
    try {
      await (_starting ??= startNamedApp(kNewPhoneAppName));
    } catch (_) {
      _starting = null;
      rethrow;
    }
  }

  @override
  Future<bool> sendCode(String phone, {required VoidCallback onConfirmed}) =>
      _code.send(phone, onConfirmed: onConfirmed);

  @override
  Future<void> confirm(String code) => _code.confirm(code);

  @override
  Future<String> idToken() async {
    try {
      final token = await _auth.currentUser?.getIdToken().timeout(
        const Duration(seconds: 20),
      );
      if (token != null) return token;
    } catch (e) {
      throw JoinException.from(e);
    }
    throw const JoinException(JoinProblem.codeOld);
  }

  @override
  Future<void> signOut() async {
    _code.cancel();
    if (!Firebase.apps.any((a) => a.name == kNewPhoneAppName)) return;
    await _auth.signOut();
  }
}

final newPhoneBackendProvider = Provider<NewPhoneBackend>(
  (_) => FirebaseNewPhoneBackend(),
);
