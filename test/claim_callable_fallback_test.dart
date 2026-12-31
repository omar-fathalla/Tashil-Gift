import 'package:al_mraay/core/services/claim_callable_fallback.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a refusal of the function is not «unreachable»', () {
    const blocked = [
      'failed-precondition',
      'permission-denied',
      'unauthenticated',
      'invalid-argument',
      'deadline-exceeded',
    ];
    for (final code in blocked) {
      expect(
        claimServerUnreachable(
          code: code,
          message: 'rejected',
          emulator: true,
        ),
        isFalse,
        reason: code,
      );
    }
    expect(
      claimServerUnreachable(
        code: 'not-found',
        message: 'Campaign not found.',
        emulator: true,
      ),
      isFalse,
    );
    expect(
      claimServerUnreachable(
        code: 'internal',
        message: 'internal',
        emulator: true,
      ),
      isFalse,
    );
  });

  test('an unreachable function, including the emulator', () {
    expect(
      claimServerUnreachable(
        code: 'unavailable',
        message: 'Connection refused',
        emulator: true,
      ),
      isTrue,
    );
    expect(
      claimServerUnreachable(
        code: 'not-found',
        message: 'Function not found',
        emulator: false,
      ),
      isTrue,
    );
    expect(
      claimServerUnreachable(
        code: 'unknown',
        message: 'ClientException: Connection refused',
        emulator: true,
      ),
      isTrue,
    );
    expect(
      claimServerUnreachable(
        code: 'unknown',
        message: 'ClientException: Connection refused',
        emulator: false,
      ),
      isFalse,
    );
  });
}
