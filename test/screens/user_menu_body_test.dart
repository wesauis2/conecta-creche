import 'package:conecta_creche/screens/user_menu_body.dart';
import 'package:conecta_creche/shell/shell_tabs.dart';
import 'package:conecta_creche/theme/theme_controller.dart';
import 'package:conecta_creche/users/user_profile.dart';
import 'package:conecta_creche/users/user_role.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

UserProfile _profile(UserRole role) => UserProfile(
      uid: 'uid-${role.name}',
      role: role,
      displayName: 'Maria Silva',
      email: 'maria@example.com',
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpMenu(
    WidgetTester tester, {
    required UserRole role,
    void Function(ShellModule)? onSelectModule,
    VoidCallback? onOpenUsers,
    VoidCallback? onOpenChildren,
    VoidCallback? onOpenForms,
    VoidCallback? onOpenLevels,
    VoidCallback? onOpenClasses,
    VoidCallback? onOpenProfile,
    VoidCallback? onSignOut,
    ValueChanged<UserRole>? onPreviewRole,
    ThemeController? themeController,
  }) async {
    final profile = _profile(role);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UserMenuBody(
            profile: profile,
            moduleTabs: shellTabsFor(role)
                .where((t) => t.module != ShellModule.menu)
                .toList(),
            onSelectModule: onSelectModule ?? (_) {},
            // Mirrors HomeShell: optional destinations appear only when wired.
            onOpenUsers: onOpenUsers ??
                (profile.canManageUsers ? () {} : null),
            onOpenChildren: onOpenChildren ??
                (role.canOperatePresence ? () {} : null),
            onOpenForms: onOpenForms ??
                (role.canInactivateChild ? () {} : null),
            onOpenLevels: onOpenLevels ??
                (role.canManageLevelsAndClasses ? () {} : null),
            onOpenClasses: onOpenClasses ??
                (role.canManageLevelsAndClasses ? () {} : null),
            onOpenProfile: onOpenProfile ?? () {},
            themeController: themeController ?? ThemeController(),
            onSignOut: onSignOut ?? () {},
            onPreviewRole: onPreviewRole,
          ),
        ),
      ),
    );
  }

  testWidgets('mostra identidade com nome e papel', (tester) async {
    await pumpMenu(tester, role: UserRole.cuidador);

    expect(find.text('Maria Silva'), findsOneWidget);
    expect(find.text('Cuidador'), findsOneWidget);
  });

  testWidgets('cuidador: atalhos de módulo + Crianças + Perfil + Sair',
      (tester) async {
    await pumpMenu(tester, role: UserRole.cuidador);

    expect(find.text('Presença'), findsOneWidget);
    expect(find.text('Mural'), findsOneWidget);
    expect(find.text('Crianças'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Sair'), findsOneWidget);
    expect(find.text('Usuários'), findsNothing);
    expect(find.text('Formulários'), findsNothing);
    expect(find.text('Níveis'), findsNothing);
    expect(find.text('Turmas'), findsNothing);
  });

  testWidgets('gestão: Usuários, Formulários, Níveis e Turmas',
      (tester) async {
    await pumpMenu(tester, role: UserRole.gestao);

    expect(find.text('Incidentes'), findsOneWidget);
    expect(find.text('Usuários'), findsOneWidget);
    expect(find.text('Formulários'), findsOneWidget);
    expect(find.text('Níveis'), findsOneWidget);
    expect(find.text('Turmas'), findsOneWidget);
    expect(find.text('Crianças'), findsOneWidget);
  });

  testWidgets('responsável: módulos + Perfil + Sair, sem catálogo staff',
      (tester) async {
    await pumpMenu(tester, role: UserRole.responsavel);

    expect(find.text('Relatórios'), findsOneWidget);
    expect(find.text('Mural'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Sair'), findsOneWidget);
    expect(find.text('Crianças'), findsNothing);
    expect(find.text('Usuários'), findsNothing);
    expect(find.text('Formulários'), findsNothing);
    expect(find.text('Níveis'), findsNothing);
    expect(find.text('Turmas'), findsNothing);
  });

  testWidgets('atalho de módulo chama onSelectModule', (tester) async {
    ShellModule? selected;
    await pumpMenu(
      tester,
      role: UserRole.cuidador,
      onSelectModule: (module) => selected = module,
    );

    await tester.tap(find.text('Mural'));
    expect(selected, ShellModule.mural);
  });

  testWidgets('segmento de tema seleciona claro / escuro / auto', (tester) async {
    final theme = ThemeController();
    await pumpMenu(tester, role: UserRole.cuidador, themeController: theme);

    expect(find.text('Auto'), findsOneWidget);
    expect(find.text('Claro'), findsOneWidget);
    expect(find.text('Escuro'), findsOneWidget);

    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();
    expect(theme.mode, ThemeMode.light);

    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();
    expect(theme.mode, ThemeMode.dark);

    await tester.tap(find.text('Auto'));
    await tester.pumpAndSettle();
    expect(theme.mode, ThemeMode.system);
  });

  testWidgets('admin vê chips Ver como e dispara onPreviewRole', (tester) async {
    UserRole? previewed;
    await pumpMenu(
      tester,
      role: UserRole.admin,
      onPreviewRole: (role) => previewed = role,
    );

    expect(find.text('Ver como'), findsOneWidget);
    expect(find.text('Cuidador'), findsWidgets);
    expect(find.text('Gestor'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Cuidador'));
    expect(previewed, UserRole.cuidador);
  });

  testWidgets('não-admin não vê Ver como', (tester) async {
    await pumpMenu(tester, role: UserRole.gestao);

    expect(find.text('Ver como'), findsNothing);
  });
}
