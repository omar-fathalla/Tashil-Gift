import 'dart:js_interop';

@JS('navigator.onLine')
external JSAny? get _onLine;

@JS('window.addEventListener')
external void _addEventListener(JSString type, JSFunction listener);

bool isBrowserOnline() {
  final online = _onLine;
  return online == null || !online.isA<JSBoolean>() || (online as JSBoolean).toDart;
}

void onBrowserOnlineChanged(void Function(bool online) onChanged) {
  void follow(String event, bool online) =>
      _addEventListener(event.toJS, ((JSAny? _) => onChanged(online)).toJS);
  follow('online', true);
  follow('offline', false);
}
