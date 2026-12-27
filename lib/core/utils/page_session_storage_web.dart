import 'dart:js_interop';

@JS('window.sessionStorage.getItem')
external JSString? _getItem(JSString key);

@JS('window.sessionStorage.setItem')
external void _setItem(JSString key, JSString value);

String? readSession(String key) {
  try {
    return _getItem(key.toJS)?.toDart;
  } catch (_) {
    return null;
  }
}

void writeSession(String key, String value) {
  try {
    _setItem(key.toJS, value.toJS);
  } catch (_) {}
}
