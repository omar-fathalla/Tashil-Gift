import 'dart:js_interop';

@JS('document.head.insertAdjacentHTML')
external void _insertIntoHead(String position, String html);

/// TAG-90: in an RTL page Flutter web puts `flt-semantics-host` (width 0) at
/// the right edge, so every semantics node lands off screen and Maestro web
/// cannot tap it ("move target out of bounds"). Pin the host to the left so
/// the nodes sit over the widgets they describe. E2E builds only.
void pinE2eSemanticsHostLeft() {
  _insertIntoHead(
    'beforeend',
    '<style id="e2e-semantics-host-ltr">'
        'flt-semantics-host{left:0 !important;right:auto !important;'
        'direction:ltr !important;}'
        '</style>',
  );
}
