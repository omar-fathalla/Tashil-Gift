import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('document')
external JSObject? get _document;

@JS('navigator')
external JSObject? get _navigator;

bool isPageVisible() {
  try {
    final state = _document?['visibilityState'];
    if (state == null || !state.isA<JSString>()) return true;
    return (state as JSString).toDart != 'hidden';
  } catch (_) {
    return true;
  }
}

StreamController<bool>? _visibility;
JSFunction? _visibilityListener;

/// Broadcast stream of `document.visibilitychange` (true = visible again).
Stream<bool> pageVisibilityChanges() {
  final existing = _visibility;
  if (existing != null) return existing.stream;
  late final StreamController<bool> controller;
  controller = StreamController<bool>.broadcast(
    onListen: () {
      try {
        final f = ((JSAny? _) => controller.add(isPageVisible())).toJS;
        _visibilityListener = f;
        _document?.callMethod<JSAny?>('addEventListener'.toJS, 'visibilitychange'.toJS, f);
      } catch (_) {}
    },
    onCancel: () {
      try {
        final f = _visibilityListener;
        if (f != null) {
          _document?.callMethod<JSAny?>('removeEventListener'.toJS, 'visibilitychange'.toJS, f);
        }
      } catch (_) {}
      _visibilityListener = null;
    },
  );
  _visibility = controller;
  return controller.stream;
}

JSObject? _wakeLockApi() {
  try {
    final nav = _navigator;
    if (nav == null || !nav.has('wakeLock')) return null;
    final api = nav['wakeLock'];
    if (api == null || !api.isA<JSObject>()) return null;
    return api as JSObject;
  } catch (_) {
    return null;
  }
}

/// TAG-118: `navigator.wakeLock` exists (Chrome Android, Safari iOS 16.4+, on HTTPS).
bool screenWakeLockSupported() => _wakeLockApi() != null;

/// Asks the browser to keep the screen on. Returns the sentinel, or null when
/// unsupported or refused. Never throws: the promise is awaited inside the try.
Future<Object?> requestScreenWakeLock() async {
  final api = _wakeLockApi();
  if (api == null) return null;
  try {
    final promise = api.callMethod<JSPromise<JSObject?>>('request'.toJS, 'screen'.toJS);
    return await promise.toDart;
  } catch (_) {
    return null;
  }
}

Future<void> releaseScreenWakeLock(Object handle) async {
  try {
    final sentinel = (handle as JSAny?)?.isA<JSObject>() == true ? handle as JSObject : null;
    if (sentinel == null) return;
    final released = sentinel['released'];
    if (released != null && released.isA<JSBoolean>() && (released as JSBoolean).toDart) return;
    await sentinel.callMethod<JSPromise<JSAny?>>('release'.toJS).toDart;
  } catch (_) {}
}
