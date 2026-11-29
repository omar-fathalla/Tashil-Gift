import 'dart:js_interop';

@JS('document.head.insertAdjacentHTML')
external void _insertIntoHead(JSString position, JSString html);

/// web/index.html sets `<html dir="rtl">`. Flutter positions each
/// `flt-semantics` node with a transform from its parent's top-left, but in
/// RTL an absolutely positioned node with no `left` starts at the right edge,
/// and the zero-width `flt-semantics-host` itself sits at the right edge, so
/// the accessibility tree that Maestro reads is shifted off screen (header
/// buttons at x > viewport). Pinning the host to the top-left in LTR puts every
/// box back where Flutter drew it; the visible app (drawn on the canvas) is
/// unchanged. E2E builds only.
void fixE2eSemanticsDomDirection() {
  _insertIntoHead(
    'beforeend'.toJS,
    '<style id="e2e-semantics-ltr">flt-semantics-host{direction:ltr;left:0;top:0}</style>'.toJS,
  );
}
