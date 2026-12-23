import 'package:flutter/material.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

/// TAG-169: colours of the prize wheel, all tones of one brand colour. The
/// slices are light tones with a near-black text of the same hue, so the gift
/// names stay readable whatever colour the campaign picks.
@immutable
class WheelPalette {
  const WheelPalette._(this._palette);

  final TonalPalette _palette;

  static const double _lightest = 90;
  static const double _darkest = 62;

  /// Below this chroma a colour is a grey and must stay one.
  static const double _greyChroma = 8;
  static const double _minChroma = 48;

  factory WheelPalette.of(Color seed) {
    final hct = Hct.fromInt(seed.toARGB32());
    final chroma = hct.chroma >= _greyChroma && hct.chroma < _minChroma ? _minChroma : hct.chroma;
    return WheelPalette._(TonalPalette.of(hct.hue, chroma));
  }

  Color _tone(double tone) => Color(_palette.getHct(tone).toInt());

  /// One tone per slice, light to dark and back, so neighbours differ
  /// (the last and the first slice too).
  List<Color> slices(int count) => [
        for (var i = 0; i < count; i++)
          _tone(count == 1 ? _lightest : _lightest - (_lightest - _darkest) * _rank(i, count) / (count - 1)),
      ];

  static int _rank(int i, int count) => i * 2 < count ? 2 * i : 2 * (count - i) - 1;

  /// Text and icons on every light tone here.
  Color get onLight => _tone(10);
  Color get rim => _tone(50);
  Color get hub => _tone(50);
  Color get onHub => _tone(100);
  Color get pointer => _tone(30);
  Color get divider => _tone(98);
  Color get container => _tone(_lightest);
  Color get action => _tone(66);

  /// [theme] in the brand colour [seed], for the wheel page body only.
  ThemeData applyTo(ThemeData theme, Color seed) {
    return theme.copyWith(
      colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: theme.brightness).copyWith(
        primary: action,
        onPrimary: onLight,
        primaryContainer: container,
        onPrimaryContainer: onLight,
      ),
    );
  }
}
