import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'marketing_join.dart';

/// A code by SMS and the sign-in it ends in, on the Firebase app of [_auth].
/// For a new account (TAG-325) and a new number of an old one (TAG-395).
class PhoneCode {
  PhoneCode(this._start, this._auth);

  /// Starts the app of [_auth].
  final Future<void> Function() _start;
  final FirebaseAuth Function() _auth;

  String? _verificationId;
  int? _resendToken;
  String? _sentTo;

  /// Counts [send] and [cancel]: a confirmation that comes after either signs
  /// nobody in.
  int _turn = 0;

  /// True: Android read the code by itself and the phone is confirmed.
  /// [onConfirmed] when that comes later.
  Future<bool> send(String phone, {required VoidCallback onConfirmed}) async {
    final turn = ++_turn;
    final sent = Completer<bool>();
    void fail(Object e) {
      if (!sent.isCompleted) sent.completeError(JoinException.from(e));
    }

    try {
      await _start();
      await _auth().verifyPhoneNumber(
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
    await _auth()
        .signInWithCredential(credential)
        .timeout(const Duration(seconds: 25));
    if (turn == _turn) return;
    await _auth().signOut();
    throw const JoinException(JoinProblem.codeOld);
  }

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

  /// What was sent signs nobody in any more. The caller signs out.
  void cancel() {
    _turn++;
    _verificationId = null;
  }
}
