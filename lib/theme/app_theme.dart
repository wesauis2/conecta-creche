import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Temas claro/escuro via [ColorScheme.fromSeed] (Material 3).
///
/// O algoritmo nativo gera os pares `on*` com contraste adequado (WCAG).
/// Evitamos montar [ColorScheme.light]/[ColorScheme.dark] campo a campo -
/// isso era a origem de pills/erro com foreground errado.
///
/// Seed: pêssego da marca. Superfície clara sobrescrita para o creme.
/// No escuro, `secondaryContainer` espelha o container claro da marca para
/// chips/pills selecionadas (FilterChip M3 usa secondaryContainer).
/// https://api.flutter.dev/flutter/material/ColorScheme/ColorScheme.fromSeed.html
abstract final class AppTheme {
  static ColorScheme _scheme(Brightness brightness) {
    var scheme = ColorScheme.fromSeed(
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

    if (brightness == Brightness.dark) {
      // FilterChip / SegmentedButton M3 usam secondaryContainer. No dark o
      // tom gerado fica escuro; alinhamos ao primaryContainer claro da marca
      // para pills selecionadas legíveis (texto escuro no pêssego).
      scheme = scheme.copyWith(
        secondaryContainer: scheme.primaryContainer,
        onSecondaryContainer: scheme.onPrimaryContainer,
      );
    }

    return scheme;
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
      // Indicator claro (`primaryContainer`) -> ícone/label escuros.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            // Label fica no fundo da barra (surface), não no indicador.
            color: scheme.onSurface,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? scheme.onPrimaryContainer
                : scheme.onSurface.withValues(alpha: 0.65),
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.onPrimaryContainer),
        unselectedIconTheme: IconThemeData(
          color: scheme.onSurface.withValues(alpha: 0.65),
        ),
        selectedLabelTextStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: scheme.onSurface.withValues(alpha: 0.75),
        ),
      ),
      chipTheme: ChipThemeData(
        // Não fixar labelStyle.color: o M3 resolve onSecondaryContainer no
        // selecionado; cor estática (ex. onSurface claro) quebra no fill claro.
        selectedColor: scheme.primaryContainer,
        secondarySelectedColor: scheme.primaryContainer,
        checkmarkColor: scheme.onPrimaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.primaryContainer;
            }
            return null;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.onPrimaryContainer;
            }
            return scheme.onSurface;
          }),
        ),
      ),
    );
  }
}
