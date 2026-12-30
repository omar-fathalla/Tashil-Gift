import 'dart:js_interop';

import 'scan_core.dart';

@JS('globalThis.tashilScan')
external set _tashilScan(JSObject value);

extension type _Scan._(JSObject _) implements JSObject {
  external factory _Scan({JSFunction judgeReceipt, JSFunction buildInstructions, JSFunction judgeReading});
}

void main() {
  _tashilScan = _Scan(
    judgeReceipt: ((JSString input) => judgeReceipt(input.toDart).then((r) => r.toJS).toJS).toJS,
    buildInstructions: ((JSString input) => buildInstructions(input.toDart).toJS).toJS,
    judgeReading: ((JSString input) => judgeReading(input.toDart).then((r) => r.toJS).toJS).toJS,
  );
}
