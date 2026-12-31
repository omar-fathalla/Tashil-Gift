import 'dart:convert';
import 'dart:js_interop';

import 'package:al_mraay/core/scan/product_set_membership.dart';

import 'scan_core.dart';

@JS('globalThis.tashilScan')
external set _tashilScan(JSObject value);

extension type _Scan._(JSObject _) implements JSObject {
  external factory _Scan({
    JSFunction judgeReceipt,
    JSFunction buildInstructions,
    JSFunction judgeReading,
    JSFunction ruleCatalog,
    JSFunction linesForCatalog,
    JSFunction originalLines,
    JSFunction setMemberLoader,
    JSFunction scanReceipt,
  });
}

JSFunction _sync(String Function(String) f) => ((JSString input) => f(input.toDart).toJS).toJS;
JSFunction _async(Future<String> Function(String) f) =>
    ((JSString input) => f(input.toDart).then((r) => r.toJS).toJS).toJS;

/// The function that reads `events/{id}/products` on the server: event id and
/// lines (JSON) to a promise of the callable's `rules` (JSON).
void _setMemberLoader(JSFunction load) {
  ProductSetRules.loader = (eventId, lines) async {
    final answer = load.callAsFunction(null, eventId.toJS, jsonEncode(lines).toJS) as JSPromise<JSString>;
    return ProductSetRules.parse(jsonDecode((await answer.toDart).toDart));
  };
}

/// `(input, host)`: host is (name, JSON) to a promise of JSON.
JSPromise<JSString> _scanReceipt(JSString input, JSFunction host) => scanReceipt(
      input.toDart,
      (what, data) async =>
          (await (host.callAsFunction(null, what.toJS, data.toJS) as JSPromise<JSString>).toDart).toDart,
    ).then((r) => r.toJS).toJS;

void main() {
  _tashilScan = _Scan(
    judgeReceipt: _async(judgeReceipt),
    buildInstructions: _sync(buildInstructions),
    judgeReading: _async(judgeReading),
    ruleCatalog: _sync(ruleCatalog),
    linesForCatalog: _sync(linesForCatalog),
    originalLines: _sync(originalLines),
    setMemberLoader: _setMemberLoader.toJS,
    scanReceipt: _scanReceipt.toJS,
  );
}
