import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// TAG-288: the offers menu is an overlay, not a page, so Android's back used
/// to leave the app while it was open. In the app, back closes the open menu.
/// Must sit inside the menu's anchor: that is where its open state is read.
class BackClosesMenu extends StatefulWidget {
  const BackClosesMenu({super.key, required this.child});

  final Widget child;

  @override
  State<BackClosesMenu> createState() => _BackClosesMenuState();
}

class _BackClosesMenuState extends State<BackClosesMenu> {
  bool _open = false;

  /// A back swipe starts with a touch on the screen's edge. That touch alone
  /// closes the menu, and the back that follows would leave the app. So back
  /// stays ours from the touch until it lifts as a normal tap. When the system
  /// takes the touch for a swipe it cancels it, and we wait for that back.
  int? _closingTouch;

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    super.dispose();
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      if (_open || _closingTouch != null)
        setState(() => _closingTouch = _open ? event.pointer : null);
    } else if (event is PointerUpEvent && event.pointer == _closingTouch) {
      setState(() => _closingTouch = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    _open = MenuController.maybeIsOpenOf(context) ?? false;
    return PopScope(
      canPop: !_open && _closingTouch == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_open) MenuController.maybeOf(context)?.close();
        if (_closingTouch != null) setState(() => _closingTouch = null);
      },
      child: widget.child,
    );
  }
}
