import 'dart:js_interop';

import 'scan_core.dart';

@JS('globalThis.tashilScan')
external set _tashilScan(JSObject value);

extension type _Scan._(JSObject _) implements JSObject {
  external factory _Scan({JSFunction judgeReceipt});
}

void main() {
  _tashilScan = _Scan(
    judgeReceipt: ((JSString input) => judgeReceipt(input.toDart).then((r) => r.toJS).toJS).toJS,
  );
}
