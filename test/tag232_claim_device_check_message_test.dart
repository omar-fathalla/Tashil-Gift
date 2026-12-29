import 'package:al_mraay/core/services/claim_callable_fallback.dart';
import 'package:al_mraay/core/utils/error_handler.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';

const _login = 'انتهت جلسة الدخول. سجّل الدخول مرة أخرى ثم أعد المحاولة.';

FirebaseFunctionsException _error(String code, [String message = 'Unauthenticated']) =>
    FirebaseFunctionsException(code: code, message: message);

void main() {
  test('a rep is told to reload the page, not to log in', () {
    for (final e in [
      _error('unauthenticated'),
      ClaimCallableException(code: 'unauthenticated', message: 'Unauthenticated'),
    ]) {
      final text = AppErrorHandler.claimFailureMessage(e, isAnonymousRep: true);
      expect(text, contains('حدّث الصفحة'));
      expect(text, contains('نفس الفاتورة'));
      expect(text, isNot(contains('سجّل الدخول')));
    }
  });

  test('the claim-all screen never asks for a reload: its unfinished claims would be lost', () {
    final text = AppErrorHandler.claimFailureMessage(
      _error('unauthenticated'),
      isAnonymousRep: true,
      reloadHelps: false,
    );
    expect(text, contains('أعد المحاولة'));
    expect(text, isNot(contains('حدّث الصفحة')));
    expect(text, isNot(contains('سجّل الدخول')));
  });

  test('a signed-in account keeps the login message', () {
    expect(AppErrorHandler.claimFailureMessage(_error('unauthenticated'), isAnonymousRep: false), _login);
    // No Firebase session known.
    expect(AppErrorHandler.claimFailureMessage(_error('unauthenticated')), _login);
  });

  test('other refusals read the same for a rep and a signed-in account', () {
    for (final e in [
      _error('unavailable', 'x'),
      _error('deadline-exceeded', 'x'),
      _error('permission-denied', 'x'),
      _error('failed-precondition', 'This receipt was already claimed.'),
      _error('unauthenticated', 'رسالة السيرفر'),
    ]) {
      expect(
        AppErrorHandler.claimFailureMessage(e, isAnonymousRep: true),
        AppErrorHandler.claimFailureMessage(e, isAnonymousRep: false),
        reason: e.code,
      );
    }
  });
}
