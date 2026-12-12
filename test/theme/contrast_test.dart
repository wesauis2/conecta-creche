import 'package:conecta_creche/theme/app_colors.dart';
import 'package:conecta_creche/theme/contrast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Contrast WCAG AA', () {
    test('texto de marca no creme atinge 4.5:1', () {
      expect(
        Contrast.meetsAaNormal(AppColors.primaryText, AppColors.cream),
        isTrue,
      );
      expect(
        Contrast.meetsAaNormal(AppColors.lightBlueText, AppColors.cream),
        isTrue,
      );
      expect(
        Contrast.meetsAaNormal(AppColors.mintText, AppColors.cream),
        isTrue,
      );
      expect(Contrast.meetsAaNormal(AppColors.ink, AppColors.cream), isTrue);
    });

    test('preenchimentos claros usam texto escuro', () {
      for (final fill in [
        AppColors.primary,
        AppColors.lightBlue,
        AppColors.mint,
        AppColors.softYellow,
        AppColors.primaryContainer,
        AppColors.secondaryContainer,
        AppColors.tertiaryContainer,
      ]) {
        final on = AppColors.onBrand(fill);
        expect(on, AppColors.ink, reason: 'fill $fill');
        expect(Contrast.meetsAaNormal(on, fill), isTrue);
      }
    });

    test('fundos escuros usam texto claro', () {
      for (final fill in [
        AppColors.darkSurface,
        AppColors.darkSurfaceContainer,
        const Color(0xFF6B3F36),
        const Color(0xFF3A3A3A),
      ]) {
        final on = AppColors.onBrand(fill);
        expect(on, AppColors.cream, reason: 'fill $fill');
        expect(Contrast.meetsAaNormal(on, fill), isTrue);
      }
    });

    test('pastel da marca no fundo escuro atinge 4.5:1', () {
      expect(
        Contrast.meetsAaNormal(AppColors.primary, AppColors.darkSurface),
        isTrue,
      );
      expect(
        Contrast.meetsAaNormal(AppColors.lightBlue, AppColors.darkSurface),
        isTrue,
      );
      expect(
        Contrast.meetsAaNormal(AppColors.cream, AppColors.darkSurface),
        isTrue,
      );
    });
  });
}
