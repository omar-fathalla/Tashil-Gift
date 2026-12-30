import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_fortune_wheel/flutter_fortune_wheel.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../domain/wheel_palette.dart';

/// TAG-169: the prize wheel, as large as the space it gets. The gift names are
/// sized from the wheel, so they grow with it.
class PrizeWheel extends StatelessWidget {
  const PrizeWheel({
    super.key,
    required this.items,
    required this.selected,
    required this.palette,
    required this.spinning,
    required this.onAnimationEnd,
    this.onSliceFocused,
  });

  final List<String> items;
  final Stream<int> selected;
  final WheelPalette palette;
  final bool spinning;
  final VoidCallback onAnimationEnd;

  /// The slice under the pointer. The package calls it while it builds, on
  /// almost every frame of a spin, also when the slice is still the same.
  final ValueChanged<int>? onSliceFocused;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest.shortestSide;
        final rim = (size * 0.018).clamp(5.0, 14.0);
        final diameter = size - rim * 2;
        final labels = WheelLabels.fit(items, diameter / 2);
        final colors = palette.slices(items.length);
        final hub = size * 0.15;
        final pointer = size * 0.06;
        return Center(
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.rim,
                    boxShadow: [
                      BoxShadow(
                        color: palette.rim.withValues(alpha: spinning ? 0.35 : 0.2),
                        blurRadius: spinning ? 32 : 16,
                        spreadRadius: spinning ? 4 : 0,
                      ),
                    ],
                  ),
                  child: const SizedBox.expand(),
                ),
                SizedBox.square(
                  dimension: diameter,
                  child: ClipOval(
                    child: SelectionContainer.disabled(
                      child: FortuneWheel(
                        selected: selected,
                        duration: const Duration(seconds: 14),
                        rotationCount: 16,
                        // TAG-173: the package spins once on its own when the
                        // page opens, and ignores a spin asked for meanwhile.
                        animateFirst: false,
                        curve: FortuneCurve.spin,
                        indicators: const [],
                        onAnimationEnd: onAnimationEnd,
                        onFocusItemChanged: onSliceFocused,
                        items: [
                          for (var i = 0; i < items.length; i++)
                            FortuneItem(
                              style: FortuneItemStyle(
                                color: colors[i],
                                borderColor: palette.divider,
                                borderWidth: 2,
                              ),
                              child: _label(items[i], labels),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  width: hub,
                  height: hub,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.hub,
                    border: Border.all(color: palette.onHub, width: 3),
                  ),
                  child: Icon(Icons.card_giftcard_rounded, size: hub * 0.5, color: palette.onHub),
                ),
                Positioned(
                  top: 0,
                  child: IgnorePointer(
                    child: TriangleIndicator(
                      color: palette.pointer,
                      width: pointer,
                      height: pointer,
                      elevation: 4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The package centres a label on the middle of the slice radius; the inner
  /// padding moves the text to the wide outer part of the slice.
  Widget _label(String text, WheelLabels labels) {
    return SizedBox(
      width: labels.boxWidth,
      child: Padding(
        padding: EdgeInsets.only(left: labels.innerPadding),
        child: Center(
          heightFactor: 1,
          child: Text(
            text,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            maxLines: WheelLabels.maxLines,
            overflow: TextOverflow.ellipsis,
            textScaler: TextScaler.noScaling,
            style: labels.style.copyWith(color: palette.onLight),
          ),
        ),
      ),
    );
  }
}

/// One text size for all slices: the largest one where every name fits its
/// slice in up to [maxLines] lines.
@immutable
class WheelLabels {
  const WheelLabels._({required this.style, required this.boxWidth, required this.innerPadding});

  final TextStyle style;
  final double boxWidth;
  final double innerPadding;

  double get fontSize => style.fontSize!;

  static const int maxLines = 3;
  static const double minFont = 10;
  static const double maxFont = 30;

  /// Text runs from here (past the hub) to [_outer] (below the pointer), as
  /// shares of the radius.
  static const double _inner = 0.2;
  static const double _outer = 0.9;

  static TextStyle _style(double fontSize) =>
      GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: fontSize, height: 1.25);

  static WheelLabels fit(List<String> names, double radius) {
    final angle = 2 * math.pi / math.max(names.length, 2);
    // Two slices are half circles: any text height fits.
    final slope = angle >= math.pi ? double.infinity : 2 * math.tan(angle / 2);
    var font = (radius * 0.084).clamp(minFont, maxFont).floorToDouble();
    while (true) {
      final start = _startFor(names, font, radius, slope);
      if (start != null || font <= minFont) {
        return WheelLabels._(
          style: _style(font),
          boxWidth: radius * (2 * _outer - 1),
          innerPadding: math.max(0, (start ?? _startWhenCut(font, radius, slope)) - radius * (1 - _outer)),
        );
      }
      font -= 1;
    }
  }

  /// Where [lines] lines are no taller than the slice, past the hub.
  static double _startOf(int lines, double font, double radius, double slope) =>
      math.max(radius * _inner, font * 1.25 * lines / slope);

  /// TAG-174: for names that do not fit even at the smallest size: all the
  /// width [maxLines] lines have, and with many thin slices never less than
  /// from 0.4 of the radius.
  static double _startWhenCut(double font, double radius, double slope) =>
      math.min(radius * 0.4, _startOf(maxLines, font, radius, slope));

  /// Where the text may start so that no name leaves its slice, or null when
  /// a name does not fit at this size.
  static double? _startFor(List<String> names, double font, double radius, double slope) {
    var start = radius * _inner;
    for (final name in names) {
      double? own;
      for (var lines = 1; lines <= maxLines && own == null; lines++) {
        final from = _startOf(lines, font, radius, slope);
        final width = radius * _outer - from;
        if (width > 0 && _fits(name, font, width, lines)) own = from;
      }
      if (own == null) return null;
      start = math.max(start, own);
    }
    // A longer start for one name narrows the others: check them again.
    final width = radius * _outer - start;
    final allFit = names.every((name) => _fits(name, font, width, maxLines));
    return allFit ? start : null;
  }

  static bool _fits(String name, double font, double width, int lines) {
    final painter = TextPainter(
      text: TextSpan(text: name, style: _style(font)),
      textDirection: TextDirection.rtl,
      maxLines: lines,
    )..layout(maxWidth: width);
    // A word wider than the line would be cut in the middle.
    final fits = !painter.didExceedMaxLines && painter.minIntrinsicWidth <= width;
    painter.dispose();
    return fits;
  }
}

/// Fills the height a column has left, but never asks for less than
/// [minHeight]. Lets [PrizeWheel] (a LayoutBuilder) live in an IntrinsicHeight.
class WheelSpace extends SingleChildRenderObjectWidget {
  const WheelSpace({super.key, required this.minHeight, required super.child});

  final double minHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWheelSpace(minHeight);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) {
    (renderObject as _RenderWheelSpace).minHeight = minHeight;
  }
}

class _RenderWheelSpace extends RenderProxyBox {
  _RenderWheelSpace(this._minHeight);

  double _minHeight;
  set minHeight(double value) {
    if (value == _minHeight) return;
    _minHeight = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _minHeight;
  @override
  double computeMaxIntrinsicWidth(double height) => _minHeight;
  @override
  double computeMinIntrinsicHeight(double width) => _minHeight;
  @override
  double computeMaxIntrinsicHeight(double width) => _minHeight;
}
