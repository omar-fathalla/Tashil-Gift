import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double contrast(Color a, Color b) {
  final l = [a.computeLuminance(), b.computeLuminance()];
  return (l.reduce(math.max) + 0.05) / (l.reduce(math.min) + 0.05);
}

/// The colours painted behind [e]: each box colour or gradient end over what is under it.
List<Color> _behind(Element e, Color page) {
  final layers = <List<Color>>[];
  e.visitAncestorElements((a) {
    final w = a.widget;
    if (w is DecoratedBox && w.position == DecorationPosition.background) {
      final d = w.decoration;
      if (d is BoxDecoration) {
        if (d.gradient != null) {
          layers.add(d.gradient!.colors);
        } else if (d.color != null) {
          layers.add([d.color!]);
        }
      }
    }
    if (w is Material && w.color != null && w.type != MaterialType.transparency) layers.add([w.color!]);
    return w is! Scaffold;
  });
  var under = [page];
  for (final layer in layers.reversed) {
    under = [for (final c in layer) for (final u in under) Color.alphaBlend(c, u)];
  }
  return under;
}

/// Texts under 4.5 and icons under 3 on their own background, inside [area].
List<String> contrastFaults(WidgetTester tester, Finder area) {
  final page = Theme.of(tester.element(find.byType(Scaffold).first)).scaffoldBackgroundColor;
  final faults = <String>[];
  for (final e in find.descendant(of: area, matching: find.byType(RichText)).evaluate()) {
    final span = (e.widget as RichText).text;
    final color = span.style?.color;
    final text = span.toPlainText().trim();
    if (color == null || text.isEmpty) continue;
    // An icon is a one-character text in the icon font.
    final icon = span.style?.fontFamily?.contains('MaterialIcons') ?? false;
    for (final bg in _behind(e, page)) {
      final c = contrast(Color.alphaBlend(color, bg), bg);
      if (c < (icon ? 3 : 4.5)) faults.add('${icon ? 'icon ${text.runes.first.toRadixString(16)}' : text}: ${c.toStringAsFixed(2)}');
    }
  }
  return faults;
}
