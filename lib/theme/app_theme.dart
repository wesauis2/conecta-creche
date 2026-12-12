import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Temas claro/escuro via [ColorScheme.fromSeed] (Material 3).
///
/// O algoritmo nativo gera os pares `on*` com contraste adequado (WCAG).
/// Evitamos montar [ColorScheme.light]/[ColorScheme.dark] campo a campo -
/// isso era a origem de pills/erro com foreground errado.
///
/// Seed: pêssego da marca. Superfície clara sobrescrita para o creme.
/// https://api.flutter.dev/flutter/material/ColorScheme/ColorScheme.fromSeed.html
abstract final class AppTheme {
  static ColorScheme _scheme(Brightness brightness) {
    return ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      // Fidelidade mantém o seed mais próximo da marca; os tons ainda
      // respeitam contraste entre fill e on*.
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      // AA “médio” Material (0.5); 0.0 = padrão, 1.0 = alto.
      contrastLevel: 0.5,
      surface: brightness == Brightness.light
          ? AppColors.cream
          : AppColors.darkSurface,
    );
  }

  static ThemeData get light => _theme(_scheme(Brightness.light));

  static ThemeData get dark => _theme(_scheme(Brightness.dark));

  static ThemeData _theme(ColorScheme scheme) {
    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      visualDensity: VisualDensity.standard,
      scaffoldBackgroundColor: scheme.surface,
      // AppBar / cards / chips / FAB / botões herdam do ColorScheme M3
      // (secondaryContainer/onSecondaryContainer nas pills, error/onError, etc.).
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: scheme.onSurface,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? scheme.onSurface
                : scheme.onSurface.withValues(alpha: 0.65),
          );
        }),
      ),
    );
  }
}
