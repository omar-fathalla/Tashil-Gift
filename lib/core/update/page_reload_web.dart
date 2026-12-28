import 'dart:js_interop';

@JS('tashilHardReload')
external JSPromise<JSAny?>? _hardReload();

@JS('window.location.reload')
external void _reload();

/// Unregisters the service worker, clears Cache Storage and reloads so the
/// browser really fetches the newest build (see web/index.html).
void reloadPage() {
  try {
    _hardReload();
  } catch (_) {
    _reload();
  }
}

@JS('tashilSkipFileCopy')
external JSFunction? get _skipFileCopy;

/// Reload after a missing part of the app. The next open takes the big files
/// from Firebase, not from the Cloudflare copy that may be the one failing
/// (web/flutter_bootstrap.js, TAG-249).
void reloadForMissingPart() {
  try {
    _skipFileCopy?.callAsFunction();
  } catch (_) {}
  reloadPage();
}

/// TAG-231: a plain reload. Keeps the browser cache, so a slow branch
/// connection does not download the whole app again.
void softReloadPage() => _reload();
