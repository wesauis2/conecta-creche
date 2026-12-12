import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Contraste WCAG 2.2 (nível AA), conforme
/// https://www.gov.uk/service-manual/helping-people-to-use-your-service/understanding-wcag
///
/// Texto normal e ícones com significado: razão ≥ 4.5:1.
/// Texto grande / componentes UI: razão ≥ 3:1.
abstract final class Contrast {
  static const double aaNormal = 4.5;
  static const double aaLargeOrUi = 3.0;

  /// Luminância relativa sRGB (WCAG 2).
  static double relativeLuminance(Color color) {
    double channel(double c) {
      final s = c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
      return s;
    }

    final r = channel(color.r);
    final g = channel(color.g);
    final b = channel(color.b);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  static double ratio(Color a, Color b) {
    final l1 = relativeLuminance(a);
    final l2 = relativeLuminance(b);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  static bool meetsAaNormal(Color foreground, Color background) =>
      ratio(foreground, background) >= aaNormal;

  /// Escolhe entre [dark] e [light] o que melhor atinge AA no [background].
  /// Preferência: o primeiro que passa 4.5:1; se nenhum, o de maior razão.
  static Color onBackground(
    Color background, {
    required Color dark,
    required Color light,
  }) {
    final darkOk = meetsAaNormal(dark, background);
    final lightOk = meetsAaNormal(light, background);
    if (darkOk && !lightOk) return dark;
    if (lightOk && !darkOk) return light;
    if (darkOk && lightOk) {
      return ratio(dark, background) >= ratio(light, background) ? dark : light;
    }
    return ratio(dark, background) >= ratio(light, background) ? dark : light;
  }
}
