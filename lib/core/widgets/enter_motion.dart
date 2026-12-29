import 'package:flutter/widgets.dart';

import '../design/motion.dart';

/// Slides and fades a section in once, [order] steps after the first one
/// (TAG-278). Taps work from the start. With "remove animations" on, the
/// section is just there.
class EnterMotion extends StatelessWidget {
  const EnterMotion({super.key, this.order = 0, required this.child});

  final int order;
  final Widget child;

  static const double _rise = 24;

  @override
  Widget build(BuildContext context) {
    const easing = TashilEasing.emphasizedDecelerate;
    final delay = TashilMotion.stagger * order;
    final total = easing.duration + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: TashilMotion.scaled(context, total),
      curve: Interval(
        delay.inMilliseconds / total.inMilliseconds,
        1,
        curve: easing.curve,
      ),
      builder: (_, v, child) => Opacity(
        opacity: TashilMotion.unit(v),
        child: Transform.translate(offset: Offset(0, _rise * (1 - v)), child: child),
      ),
      child: child,
    );
  }
}
