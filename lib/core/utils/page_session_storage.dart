import 'page_session_storage_stub.dart'
    if (dart.library.js_interop) 'page_session_storage_web.dart' as platform;

/// The tab's `sessionStorage`: survives a reload, gone when the tab closes.
/// Reads give null and writes do nothing where the browser refuses it.
abstract class PageSessionStorage {
  const PageSessionStorage();
  static const PageSessionStorage browser = _BrowserSessionStorage();

  String? read(String key);
  void write(String key, String value);
}

class _BrowserSessionStorage extends PageSessionStorage {
  const _BrowserSessionStorage();
  @override
  String? read(String key) => platform.readSession(key);
  @override
  void write(String key, String value) => platform.writeSession(key, value);
}
