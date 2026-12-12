import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Temas claro/escuro com contraste WCAG 2.2 AA (texto ≥ 4.5:1 no fundo).
/// Fundo claro -> texto escuro; fundo escuro -> texto claro.
/// https://www.gov.uk/service-manual/helping-people-to-use-your-service/understanding-wcag
abstract final class AppTheme {
  static ThemeData get light {
    final onPrimaryFill = AppColors.onBrand(AppColors.primary);
    final scheme = ColorScheme.light(
      // primary/secondary/tertiary: tons escuros para texto/ícones no creme.
      primary: AppColors.primaryText,
      onPrimary: Colors.white,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.onBrand(AppColors.primaryContainer),
      secondary: AppColors.lightBlueText,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.secondaryContainer,
      onSecondaryContainer: AppColors.onBrand(AppColors.secondaryContainer),
      tertiary: AppColors.mintText,
      onTertiary: Colors.white,
      tertiaryContainer: AppColors.tertiaryContainer,
      onTertiaryContainer: AppColors.onBrand(AppColors.tertiaryContainer),
      surface: AppColors.cream,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.ink.withValues(alpha: 0.78),
      outline: AppColors.ink.withValues(alpha: 0.35),
      error: const Color(0xFFB3261E),
      onError: Colors.white,
    );

    return _base(scheme, Brightness.light).copyWith(
      scaffoldBackgroundColor: AppColors.cream,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: 0.92),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.ink.withValues(alpha: 0.08)),
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: AppColors.primary,
        secondarySelectedColor: AppColors.primary,
        checkmarkColor: onPrimaryFill,
        labelStyle: const TextStyle(color: AppColors.ink),
        secondaryLabelStyle: TextStyle(color: onPrimaryFill),
        side: BorderSide(color: AppColors.ink.withValues(alpha: 0.2)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: onPrimaryFill,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.cream,
        indicatorColor: AppColors.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: AppColors.ink,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? AppColors.ink : AppColors.ink.withValues(alpha: 0.65),
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: onPrimaryFill,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: onPrimaryFill,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primaryText),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          side: BorderSide(color: AppColors.primaryText.withValues(alpha: 0.45)),
        ),
      ),
    );
  }

  static ThemeData get dark {
    final onPrimaryFill = AppColors.onBrand(AppColors.primary);
    final onSecondaryFill = AppColors.onBrand(AppColors.lightBlue);
    final onTertiaryFill = AppColors.onBrand(AppColors.mint);
    final primaryContainer = const Color(0xFF6B3F36);
    final mutedContainer = const Color(0xFF3A3A3A);

    final scheme = ColorScheme.dark(
      // Pastéis claros como primary: on* sempre escuro (WCAG AA no preenchimento).
      primary: AppColors.primary,
      onPrimary: onPrimaryFill,
      primaryContainer: primaryContainer,
      onPrimaryContainer: AppColors.onBrand(primaryContainer),
      secondary: AppColors.lightBlue,
      onSecondary: onSecondaryFill,
      secondaryContainer: mutedContainer,
      onSecondaryContainer: AppColors.onBrand(mutedContainer),
      tertiary: AppColors.mint,
      onTertiary: onTertiaryFill,
      tertiaryContainer: mutedContainer,
      onTertiaryContainer: AppColors.onBrand(mutedContainer),
      surface: AppColors.darkSurface,
      onSurface: AppColors.cream,
      onSurfaceVariant: AppColors.cream.withValues(alpha: 0.75),
      outline: AppColors.cream.withValues(alpha: 0.28),
      surfaceContainerHighest: AppColors.darkSurfaceContainer,
      error: const Color(0xFFF2B8B5),
      onError: const Color(0xFF601410),
    );

    return _base(scheme, Brightness.dark).copyWith(
      scaffoldBackgroundColor: AppColors.darkSurface,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.cream,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurfaceContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.cream.withValues(alpha: 0.08)),
        ),
      ),
      chipTheme: ChipThemeData(
        selectedColor: AppColors.primary,
        secondarySelectedColor: AppColors.primary,
        checkmarkColor: onPrimaryFill,
        // Não selecionado: texto claro no fundo escuro.
        labelStyle: const TextStyle(color: AppColors.cream),
        // Selecionado (ChoiceChip): texto escuro no pêssego claro.
        secondaryLabelStyle: TextStyle(color: onPrimaryFill),
        side: BorderSide(color: AppColors.cream.withValues(alpha: 0.2)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: onPrimaryFill,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        indicatorColor: AppColors.primary.withValues(alpha: 0.35),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: AppColors.cream,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? AppColors.cream
                : AppColors.cream.withValues(alpha: 0.65),
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: onPrimaryFill,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: onPrimaryFill,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.55)),
        ),
      ),
    );
  }

  static ThemeData _base(ColorScheme scheme, Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      visualDensity: VisualDensity.standard,
    );
  }
}
