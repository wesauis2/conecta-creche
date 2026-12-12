import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.ink,
      primaryContainer: AppColors.primaryContainer,
      onPrimaryContainer: AppColors.ink,
      secondary: AppColors.lightBlue,
      onSecondary: AppColors.ink,
      secondaryContainer: const Color(0xFFD6EEF8),
      onSecondaryContainer: AppColors.ink,
      tertiary: AppColors.mint,
      onTertiary: AppColors.ink,
      tertiaryContainer: const Color(0xFFDCEFE4),
      onTertiaryContainer: AppColors.ink,
      surface: AppColors.cream,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.ink.withValues(alpha: 0.72),
      outline: AppColors.ink.withValues(alpha: 0.28),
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
        checkmarkColor: AppColors.ink,
        labelStyle: const TextStyle(color: AppColors.ink),
        secondaryLabelStyle: const TextStyle(color: AppColors.ink),
        side: BorderSide(color: AppColors.ink.withValues(alpha: 0.2)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.ink,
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
          foregroundColor: AppColors.ink,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.ink,
        ),
      ),
    );
  }

  static ThemeData get dark {
    final scheme = ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.ink,
      primaryContainer: const Color(0xFF6B3F36),
      onPrimaryContainer: AppColors.cream,
      secondary: AppColors.lightBlue,
      onSecondary: AppColors.ink,
      secondaryContainer: const Color(0xFF2F5566),
      onSecondaryContainer: AppColors.cream,
      tertiary: AppColors.mint,
      onTertiary: AppColors.ink,
      tertiaryContainer: const Color(0xFF2F4F3E),
      onTertiaryContainer: AppColors.cream,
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
        selectedColor: AppColors.primary.withValues(alpha: 0.85),
        checkmarkColor: AppColors.ink,
        labelStyle: const TextStyle(color: AppColors.cream),
        secondaryLabelStyle: const TextStyle(color: AppColors.cream),
        side: BorderSide(color: AppColors.cream.withValues(alpha: 0.2)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.ink,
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
          foregroundColor: AppColors.ink,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.ink,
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
