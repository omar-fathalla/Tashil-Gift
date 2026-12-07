/// Non-web: no browser wake lock and the page is always "visible".
bool isPageVisible() => true;

Stream<bool> pageVisibilityChanges() => const Stream<bool>.empty();

bool screenWakeLockSupported() => false;

Future<Object?> requestScreenWakeLock() async => null;

Future<void> releaseScreenWakeLock(Object handle) async {}
