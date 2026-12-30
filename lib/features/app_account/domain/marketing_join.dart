import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_scope.dart'
    show kFunctionsRegion, kPartnerPortalAppName;
import '../../../core/utils/arabic_numbers_utils.dart';
import 'account_controller.dart';
import 'account_models.dart';
import 'marketing_join_store.dart';

/// TAG-325: branch marketing signs up from the app. The server is `portalJoin`
/// (functions/portal_join.js) and decides everything; the checks here only
/// give a quick message.
///
/// The phone number, the password and the follow-up code never go in a log or
/// in the text of an exception.
enum JoinProblem {
  badName,
  badPhone,
  passShort,
  passDigits,
  passPhone,
  passSpace,
  passWeak,
  badBranch,
  codeWrong,
  codeOld,
  tooMany,
  noSms,

  /// The number's sign-in is off: a request waits, or the account is stopped.
  locked,
  inUse,
  member,
  otherKind,

  /// The code was confirmed too long ago.
  stale,
  device,
  offline,
  again;

  /// Shown under a field, not under the form.
  bool get isPassword => switch (this) {
    passShort || passDigits || passPhone || passSpace || passWeak => true,
    _ => false,
  };
}

class JoinException implements Exception {
  const JoinException(this.problem);

  factory JoinException.reason(Object? reason) =>
      JoinException(switch (reason) {
        'bad_name' => JoinProblem.badName,
        'weak_password' => JoinProblem.passWeak,
        'bad_branch' => JoinProblem.badBranch,
        'phone_in_use' => JoinProblem.inUse,
        'account_stopped' => JoinProblem.locked,
        'already_member' => JoinProblem.member,
        _ => JoinProblem.again,
      });

  factory JoinException.from(Object error) {
    if (error is JoinException) return error;
    if (error is FirebaseFunctionsException) {
      final details = error.details;
      switch (details is Map ? details['reason'] : null) {
        case 'phone_required':
          return const JoinException(JoinProblem.stale);
        case 'account_not_allowed':
          return const JoinException(JoinProblem.otherKind);
      }
    } else if (error is FirebaseAuthException) {
      final problem = switch (error.code) {
        'invalid-verification-code' ||
        'missing-verification-code' => JoinProblem.codeWrong,
        'code-expired' ||
        'session-expired' ||
        'invalid-verification-id' => JoinProblem.codeOld,
        'too-many-requests' || 'quota-exceeded' => JoinProblem.tooMany,
        'invalid-phone-number' => JoinProblem.badPhone,
        'operation-not-allowed' || 'billing-not-enabled' => JoinProblem.noSms,
        'user-disabled' => JoinProblem.locked,
        'network-request-failed' => JoinProblem.offline,
        'app-not-authorized' ||
        'missing-client-identifier' ||
        'invalid-app-credential' ||
        'missing-app-credential' ||
        'captcha-check-failed' => JoinProblem.device,
        _ => null,
      };
      if (problem != null) return JoinException(problem);
    }
    return JoinException(switch (AccountException.from(error).problem) {
      AccountProblem.offline => JoinProblem.offline,
      AccountProblem.device => JoinProblem.device,
      AccountProblem.tooManyTries => JoinProblem.tooMany,
      _ => JoinProblem.again,
    });
  }

  final JoinProblem problem;

  @override
  String toString() => 'JoinException(${problem.name})';
}

// The next three follow functions/portal_people.js.

final _notDigits = RegExp('[\\s\\-().\u200e\u200f\u202a-\u202e\u2066-\u2069]');

/// `+201xxxxxxxxx`, or null.
String? egyptMobile(String raw) {
  final v = raw
      .toEnglishDigits(convertDecimal: false)
      .trim()
      .replaceAll(_notDigits, '');
  final m = RegExp(r'^(?:\+20|0020|20|0)(1[0125]\d{8})$').firstMatch(v);
  return m == null ? null : '+20${m[1]}';
}

/// Two words or more, letters only; null when it is not.
String? personName(String raw) {
  final v = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (v.length > 80 || v.split(' ').length < 2) return null;
  return RegExp(r"^[\p{L}\p{M}'’.\- ]+$", unicode: true).hasMatch(v) ? v : null;
}

/// What is wrong with a password; null when it is good.
JoinProblem? passwordProblem(String v, String? phone) {
  if (v.trim() != v) return JoinProblem.passSpace;
  if (v.length < 8) return JoinProblem.passShort;
  if (v.length > 128) return JoinProblem.passWeak;
  final digits = v.toEnglishDigits(convertDecimal: false);
  if (RegExp(r'^\d+$').hasMatch(digits)) return JoinProblem.passDigits;
  return phone != null && digits.contains(phone.substring(3))
      ? JoinProblem.passPhone
      : null;
}

typedef JoinBranch = ({String id, String name});

@immutable
class JoinChain {
  const JoinChain({
    required this.id,
    required this.name,
    required this.nameEn,
    required this.branches,
  });

  factory JoinChain.fromJson(Map<dynamic, dynamic> json) => JoinChain(
    id: '${json['id']}',
    name: '${json['name'] ?? ''}',
    nameEn: '${json['nameEn'] ?? ''}',
    branches: [
      for (final b in json['branches'] as List)
        (id: '${(b as Map)['id']}', name: '${b['name']}'),
    ],
  );

  final String id;
  final String name;
  final String nameEn;
  final List<JoinBranch> branches;

  String get label => nameEn.isEmpty ? name : nameEn;
}

/// Fathalla Market is the app's own chain; the sign-in list opens on it too.
JoinChain? defaultJoinChain(List<JoinChain> chains) =>
    chains
        .where(
          (c) =>
              c.nameEn.toLowerCase().contains('fathalla') ||
              c.name.contains('فتح الله'),
        )
        .firstOrNull ??
    (chains.length == 1 ? chains.single : null);

enum JoinStatus {
  pending,
  approved,
  rejected,

  /// The server has no such request.
  unknown,
}

/// The Firebase side of the sign-up, all of it on the `partner-portal` app.
/// The default app belongs to the rep: its anonymous user owns the receipts.
abstract class JoinBackend {
  /// Every branch, with a code for reps or not.
  Future<List<JoinChain>> branches();

  /// Sends the code. True: Android read it by itself and the phone is
  /// confirmed. [onConfirmed] when that comes later.
  Future<bool> sendCode(String phone, {required VoidCallback onConfirmed});
  Future<void> confirm(String code);

  /// Needs a confirmed phone.
  Future<JoinTicket> submit({
    required String name,
    required String password,
    required String branchId,
  });
  Future<JoinStatus> status(JoinTicket ticket);
  Future<void> signOut();
}

class FirebaseJoinBackend implements JoinBackend {
  FirebaseJoinBackend(this._start);

  /// Starts the `partner-portal` app.
  final Future<void> Function() _start;

  String? _verificationId;
  int? _resendToken;
  String? _sentTo;

  /// Counts [sendCode] and [signOut]: a confirmation that comes after either
  /// signs nobody in.
  int _turn = 0;

  FirebaseApp get _app => Firebase.app(kPartnerPortalAppName);
  FirebaseAuth get _auth => FirebaseAuth.instanceFor(app: _app);

  Future<Map<dynamic, dynamic>> _call(Map<String, Object?> data) async {
    try {
      await _start();
      final result =
          await FirebaseFunctions.instanceFor(
                app: _app,
                region: kFunctionsRegion,
              )
              .httpsCallable(
                'portalJoin',
                options: HttpsCallableOptions(
                  timeout: const Duration(seconds: 25),
                ),
              )
              .call<dynamic>(data);
      return result.data as Map;
    } catch (e) {
      throw JoinException.from(e);
    }
  }

  @override
  Future<List<JoinChain>> branches() async {
    final answer = await _call({'action': 'branches'});
    try {
      return [
        for (final c in answer['chains'] as List) JoinChain.fromJson(c as Map),
      ];
    } catch (_) {
      throw const JoinException(JoinProblem.again);
    }
  }

  @override
  Future<bool> sendCode(
    String phone, {
    required VoidCallback onConfirmed,
  }) async {
    final turn = ++_turn;
    final sent = Completer<bool>();
    void fail(Object e) {
      if (!sent.isCompleted) sent.completeError(JoinException.from(e));
    }

    try {
      await _start();
      await _auth.verifyPhoneNumber(
        phoneNumber: phone,
        forceResendingToken: _sentTo == phone ? _resendToken : null,
        verificationCompleted: (credential) async {
          try {
            await _signIn(credential, turn);
          } catch (e) {
            return fail(e);
          }
          if (!sent.isCompleted) {
            sent.complete(true);
          } else {
            onConfirmed();
          }
        },
        verificationFailed: fail,
        codeSent: (id, resendToken) {
          _verificationId = id;
          _resendToken = resendToken;
          _sentTo = phone;
          if (!sent.isCompleted) sent.complete(false);
        },
        codeAutoRetrievalTimeout: (id) => _verificationId = id,
      );
    } catch (e) {
      fail(e);
    }
    // Long: the phone may show a check in the browser first.
    return sent.future.timeout(
      const Duration(seconds: 90),
      onTimeout: () => throw const JoinException(JoinProblem.offline),
    );
  }

  Future<void> _signIn(AuthCredential credential, int turn) async {
    if (turn != _turn) throw const JoinException(JoinProblem.codeOld);
    await _auth
        .signInWithCredential(credential)
        .timeout(const Duration(seconds: 25));
    if (turn == _turn) return;
    await _auth.signOut();
    throw const JoinException(JoinProblem.codeOld);
  }

  @override
  Future<void> confirm(String code) async {
    final id = _verificationId;
    if (id == null) throw const JoinException(JoinProblem.codeOld);
    try {
      await _signIn(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code),
        _turn,
      );
    } catch (e) {
      throw JoinException.from(e);
    }
  }

  @override
  Future<JoinTicket> submit({
    required String name,
    required String password,
    required String branchId,
  }) async {
    final answer = await _call({
      'action': 'submitMarketing',
      'name': name,
      'password': password,
      'branchId': branchId,
    });
    if (answer['ok'] != true) throw JoinException.reason(answer['reason']);
    return JoinTicket.fromJson(answer);
  }

  @override
  Future<JoinStatus> status(JoinTicket ticket) async {
    final answer = await _call({'action': 'status', ...ticket.toJson()});
    if (answer['reason'] == 'not_found') return JoinStatus.unknown;
    return switch (answer['status']) {
      'pending' => JoinStatus.pending,
      'approved' => JoinStatus.approved,
      'rejected' => JoinStatus.rejected,
      _ => throw const JoinException(JoinProblem.again),
    };
  }

  @override
  Future<void> signOut() async {
    _turn++;
    _verificationId = null;
    if (!Firebase.apps.any((a) => a.name == kPartnerPortalAppName)) return;
    await _auth.signOut();
  }
}

enum JoinStep { form, code }

/// The sign-up as it goes: details, code, request. Whatever ends it (sent,
/// failed or left half way), the phone session is signed out.
class JoinFlow extends ChangeNotifier {
  JoinFlow(this._backend, this._store);

  final JoinBackend _backend;
  final JoinStore _store;

  JoinStep _step = JoinStep.form;
  JoinProblem? _problem;
  bool _busy = false;
  bool _closed = false;
  bool _submitting = false;
  DateTime? _sentAt;
  String _name = '', _phone = '', _password = '', _branchId = '';

  JoinStep get step => _step;
  JoinProblem? get problem => _problem;
  bool get busy => _busy;

  /// As it is typed at home: `01xxxxxxxxx`.
  String get localPhone => _phone.isEmpty ? '' : '0${_phone.substring(3)}';
  DateTime? get sentAt => _sentAt;

  /// The request is in and kept on the phone.
  VoidCallback? onSent;

  @override
  void dispose() {
    _closed = true;
    _password = '';
    if (!_submitting) unawaited(_signOut());
    super.dispose();
  }

  void _tell() {
    if (!_closed) notifyListeners();
  }

  void clearProblem() {
    if (_problem == null) return;
    _problem = null;
    _tell();
  }

  Future<void> _signOut() async {
    try {
      await _backend.signOut();
    } catch (e) {
      debugPrint('[Join] sign-out failed: ${e.runtimeType}');
    }
  }

  Future<void> _run(Future<void> Function() work) async {
    if (_busy || _closed) return;
    _busy = true;
    _problem = null;
    _tell();
    try {
      await work();
    } catch (e) {
      if (!_closed) _problem = JoinException.from(e).problem;
    }
    _busy = false;
    _tell();
  }

  /// [phone] as [egyptMobile] gives it.
  Future<void> start({
    required String name,
    required String phone,
    required String password,
    required String branchId,
  }) {
    _name = name;
    _phone = phone;
    _password = password;
    _branchId = branchId;
    return _send();
  }

  Future<void> resend() => _send();

  Future<void> _send() => _run(() async {
    // Nothing left of a sign-up that the phone closed half way.
    await _signOut();
    final confirmed = await _backend.sendCode(
      _phone,
      onConfirmed: () => unawaited(_run(_submit)),
    );
    if (_closed) return;
    _sentAt = DateTime.now();
    _step = JoinStep.code;
    if (confirmed) await _submit();
  });

  Future<void> confirm(String code) => _run(() async {
    await _backend.confirm(code);
    await _submit();
  });

  /// The code was right. From here every end signs the phone session out.
  Future<void> _submit() async {
    if (_closed) return _signOut();
    _submitting = true;
    try {
      final ticket = await _backend.submit(
        name: _name,
        password: _password,
        branchId: _branchId,
      );
      await _store.save(ticket);
      _password = '';
      if (!_closed) onSent?.call();
    } catch (_) {
      _step = JoinStep.form;
      rethrow;
    } finally {
      _submitting = false;
      await _signOut();
    }
  }

  /// Back to the details, to change the number.
  void editDetails() {
    if (_busy) return;
    _step = JoinStep.form;
    _problem = null;
    unawaited(_signOut());
    _tell();
  }
}

final joinBackendProvider = Provider<JoinBackend>(
  (ref) =>
      FirebaseJoinBackend(ref.watch(accountControllerProvider)!.backend.start),
);
