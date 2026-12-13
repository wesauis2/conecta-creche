import 'package:flutter/material.dart';

import '../shell/shell_tabs.dart';
import '../theme/theme_controller.dart';
import '../users/user_profile.dart';
import '../users/user_role.dart';

/// Menu do usuário: identidade + sitemap (tabs + telas auxiliares + sair).
class UserMenuBody extends StatelessWidget {
  const UserMenuBody({
    super.key,
    required this.profile,
    required this.moduleTabs,
    required this.onSelectModule,
    required this.onOpenProfile,
    required this.onSignOut,
    required this.themeController,
    this.onOpenUsers,
    this.onOpenChildren,
    this.onOpenForms,
    this.onOpenLevels,
    this.onOpenClasses,
    this.onPreviewRole,
  });

  final UserProfile profile;

  /// Tabs de módulo exceto [ShellModule.menu]: atalhos que selecionam a tab inferior.
  final List<ShellTabSpec> moduleTabs;

  final void Function(ShellModule module) onSelectModule;
  final VoidCallback onOpenProfile;
  final VoidCallback onSignOut;
  final ThemeController themeController;
  final VoidCallback? onOpenUsers;
  final VoidCallback? onOpenChildren;
  final VoidCallback? onOpenForms;
  final VoidCallback? onOpenLevels;
  final VoidCallback? onOpenClasses;

  /// Admin real: troca o papel efetivo em memória (não grava no Firestore).
  final ValueChanged<UserRole>? onPreviewRole;

  @override
  Widget build(BuildContext context) {
    final name = profile.displayName?.trim();
    final title = name != null && name.isNotEmpty ? name : 'Conta';
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          profile.role.label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
        ),
        if (profile.email != null && profile.email!.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            profile.email!.trim(),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
        if (onPreviewRole != null) ...[
          const SizedBox(height: 20),
          Text(
            'Ver como',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Só em memória · não altera o papel no Firestore',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final role in UserRole.previewRoles)
                ChoiceChip(
                  label: Text(role.filterLabel),
                  selected: profile.role == role,
                  onSelected: (_) => onPreviewRole!(role),
                ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        Text(
          'Módulos',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 4),
        for (final tab in moduleTabs)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(tab.icon),
            title: Text(tab.label),
            onTap: () => onSelectModule(tab.module),
          ),
        const SizedBox(height: 12),
        Text(
          'Conta e administração',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 4),
        if (onOpenUsers != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.group_outlined),
            title: const Text('Usuários'),
            onTap: onOpenUsers,
          ),
        if (onOpenChildren != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.child_care_outlined),
            title: const Text('Crianças'),
            onTap: onOpenChildren,
          ),
        if (onOpenForms != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.dynamic_form_outlined),
            title: const Text('Formulários'),
            onTap: onOpenForms,
          ),
        if (onOpenLevels != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.layers_outlined),
            title: const Text('Níveis'),
            onTap: onOpenLevels,
          ),
        if (onOpenClasses != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.groups_outlined),
            title: const Text('Turmas'),
            onTap: onOpenClasses,
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.person_outline),
          title: const Text('Perfil'),
          onTap: onOpenProfile,
        ),
        const SizedBox(height: 8),
        Text(
          'Tema',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 8),
        ListenableBuilder(
          listenable: themeController,
          builder: (context, _) {
            return SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined),
                  label: Text('Auto'),
                  tooltip: 'Tema do sistema',
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Claro'),
                  tooltip: 'Tema claro',
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Escuro'),
                  tooltip: 'Tema escuro',
                ),
              ],
              selected: {themeController.mode},
              onSelectionChanged: (selected) {
                if (selected.isEmpty) return;
                themeController.setMode(selected.first);
              },
              showSelectedIcon: false,
            );
          },
        ),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.logout),
          title: const Text('Sair'),
          onTap: onSignOut,
        ),
      ],
    );
  }
}
