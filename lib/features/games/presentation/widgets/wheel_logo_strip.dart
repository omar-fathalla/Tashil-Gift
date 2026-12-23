import 'dart:math' as math;

import 'package:flutter/material.dart';

/// TAG-169: the campaign's logos in equal squares. Nothing here moves or
/// changes size while the wheel spins. A logo that fails to load is left out.
class WheelLogoStrip extends StatefulWidget {
  const WheelLogoStrip({super.key, required this.urls, required this.tileSize, this.gap = defaultGap});

  final List<String> urls;
  final double tileSize;
  final double gap;

  static const int perRow = 4;
  static const double defaultGap = 12;

  /// The square size that puts [perRow] logos in [width], within the limits.
  static double tileFor({required double width, required double height, double gap = defaultGap}) =>
      math.min((width - gap * (perRow - 1)) / perRow, height).clamp(44.0, 104.0);

  @override
  State<WheelLogoStrip> createState() => _WheelLogoStripState();
}

class _WheelLogoStripState extends State<WheelLogoStrip> {
  final Set<String> _failed = {};

  void _drop(String url) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_failed.contains(url)) setState(() => _failed.add(url));
    });
  }

  @override
  Widget build(BuildContext context) {
    final urls = [for (final url in widget.urls) if (!_failed.contains(url)) url];
    if (urls.isEmpty) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: widget.gap,
      children: [
        for (var start = 0; start < urls.length; start += WheelLogoStrip.perRow)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: widget.gap,
            children: [
              for (final url in urls.skip(start).take(WheelLogoStrip.perRow)) _tile(context, url),
            ],
          ),
      ],
    );
  }

  Widget _tile(BuildContext context, String url) {
    return Container(
      key: ValueKey('wheel_logo_$url'),
      width: widget.tileSize,
      height: widget.tileSize,
      padding: EdgeInsets.all(widget.tileSize * 0.08),
      decoration: BoxDecoration(
        // Logos are drawn for white paper, in the dark theme too.
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Image.network(
        url,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        // Without bucket CORS the browser can still show it as an <img>.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (context, error, stack) {
          _drop(url);
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
