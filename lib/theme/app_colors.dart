import 'package:flutter/material.dart';

import 'contrast.dart';

/// Paleta Conecta Creche: cores da marca / ícone.
///
/// Texto e ícones seguem WCAG 2.2 AA (contraste ≥ 4.5:1) via [onBrand] /
/// [Contrast.onBackground]. Ver
/// https://www.gov.uk/service-manual/helping-people-to-use-your-service/understanding-wcag
abstract final class AppColors {
  static const Color primary = Color(0xFFF4A896); // Pêssego
  static const Color lightBlue = Color(0xFF8ECAE6); // Azul-claro
  static const Color softYellow = Color(0xFFFFD166); // Amarelo-suave
  static const Color mint = Color(0xFFA8D5BA); // Verde-menta
  static const Color cream = Color(0xFFFFF8E7); // Creme
  static const Color ink = Color(0xFF264653); // Azul-escuro (texto/ícones)

  /// Tons escuros das cores de marca para texto/ícones no tema claro (≥ 4.5:1 no creme).
  static const Color primaryText = Color(0xFFA85A48);
  static const Color lightBlueText = Color(0xFF2F6F8A);
  static const Color mintText = Color(0xFF3D7A5C);
  static const Color softYellowText = Color(0xFF8A6A1A);

  static const Color primaryContainer = Color(0xFFFFD9CF);
  static const Color secondaryContainer = Color(0xFFD6EEF8);
  static const Color tertiaryContainer = Color(0xFFDCEFE4);

  static const Color darkSurface = Color(0xFF121212);
  static const Color darkSurfaceContainer = Color(0xFF1E1E1E);

  /// Texto/ícone sobre um preenchimento de marca (pêssego, menta, etc.).
  static Color onBrand(Color fill) => Contrast.onBackground(
        fill,
        dark: ink,
        light: cream,
      );
}
