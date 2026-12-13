import 'package:conecta_creche/theme/app_colors.dart';
import 'package:conecta_creche/theme/app_theme.dart';
import 'package:conecta_creche/theme/contrast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ColorScheme.fromSeed pairs', () {
    test('pares on* do scheme atingem AA no claro e no escuro', () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final s = theme.colorScheme;
        final pairs = <(String, Color, Color)>[
          ('primary', s.onPrimary, s.primary),
          ('secondary', s.onSecondary, s.secondary),
          ('tertiary', s.onTertiary, s.tertiary),
          ('error', s.onError, s.error),
          ('primaryContainer', s.onPrimaryContainer, s.primaryContainer),
          ('secondaryContainer', s.onSecondaryContainer, s.secondaryContainer),
          ('errorContainer', s.onErrorContainer, s.errorContainer),
          ('surface', s.onSurface, s.surface),
        ];
        for (final (name, fg, bg) in pairs) {
          expect(
            Contrast.meetsAaNormal(fg, bg),
            isTrue,
            reason: '${theme.brightness} $name '
                'fg=${fg.toARGB32().toRadixString(16)} '
                'bg=${bg.toARGB32().toRadixString(16)} '
                'ratio=${Contrast.ratio(fg, bg).toStringAsFixed(2)}',
          );
        }
      }
    });

    test('error no surface atinge AA (contagem de incidente no calendário)',
        () {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final s = theme.colorScheme;
        expect(
          Contrast.meetsAaNormal(s.error, s.surface),
          isTrue,
          reason: '${theme.brightness} error on surface '
              'ratio=${Contrast.ratio(s.error, s.surface).toStringAsFixed(2)}',
        );
        expect(
          Contrast.meetsAaNormal(s.tertiary, s.surface),
          isTrue,
          reason: '${theme.brightness} tertiary on surface '
              'ratio=${Contrast.ratio(s.tertiary, s.surface).toStringAsFixed(2)}',
        );
      }
    });

    testWidgets('FilterChip selecionado contraste no secondaryContainer',
        (tester) async {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final scheme = theme.colorScheme;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: FilterChip(
                label: const Text('Presentes'),
                selected: true,
                onSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final color = DefaultTextStyle.of(
          tester.element(find.text('Presentes')),
        ).style.color;
        expect(color, isNotNull);
        expect(
          color,
          scheme.onSecondaryContainer,
          reason: '${theme.brightness} FilterChip label',
        );
        expect(
          Contrast.meetsAaNormal(color!, scheme.secondaryContainer),
          isTrue,
          reason: '${theme.brightness} FilterChip',
        );
      }
    });

    test('dark secondaryContainer espelha primaryContainer claro', () {
      final s = AppTheme.dark.colorScheme;
      expect(s.secondaryContainer, s.primaryContainer);
      expect(s.onSecondaryContainer, s.onPrimaryContainer);
      expect(
        Contrast.meetsAaNormal(s.onSecondaryContainer, s.secondaryContainer),
        isTrue,
      );
    });

    testWidgets('NavigationBar selecionado usa onPrimaryContainer no indicador',
        (tester) async {
      for (final theme in [AppTheme.light, AppTheme.dark]) {
        final scheme = theme.colorScheme;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              bottomNavigationBar: NavigationBar(
                selectedIndex: 0,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Perfil',
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final iconColor = IconTheme.of(
          tester.element(find.byIcon(Icons.home)),
        ).color;
        expect(
          iconColor,
          scheme.onPrimaryContainer,
          reason: '${theme.brightness} selected nav icon',
        );
        expect(
          Contrast.meetsAaNormal(
            scheme.onPrimaryContainer,
            scheme.primaryContainer,
          ),
          isTrue,
        );
      }
    });
  });

  group('Contrast helpers (AppColors)', () {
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
  });
}
