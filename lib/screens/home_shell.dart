import 'package:flutter/material.dart';

import '../auth/google_auth_service.dart';
import '../classes/class_repository.dart';
import '../forms/form_media_recovery.dart';
import '../forms/form_question_repository.dart';
import '../levels/level_repository.dart';
import '../mural/mural_reads_repository.dart';
import '../mural/mural_repository.dart';
import '../mural/notification_repository.dart';
import '../presence/child_repository.dart';
import '../presence/presence_repository.dart';
import '../shell/shell_tabs.dart';
import '../theme/theme_controller.dart';
import '../users/user_profile.dart';
import '../users/user_repository.dart';
import '../users/user_role.dart';
import 'children_screen.dart';
import 'classes_screen.dart';
import 'form_questions_screen.dart';
import 'incidentes_screen.dart';
import 'levels_screen.dart';
import 'mural_screen.dart';
import 'presence_home_body.dart';
import 'relatorios_screen.dart';
import 'role_shell_view.dart';
import 'user_menu_body.dart';
import 'user_profile_screen.dart';
import 'users_screen.dart';

/// Post-login shell: bottom tabs by role (default = profile focus) and a
/// Menu tab with account + sitemap. Presença keeps [PresenceHomeBody];
/// empty modules use placeholders until their features land.
///
/// Admin pode trocar o papel efetivo em memória pelo Menu ("Ver como") sem
/// gravar no Firestore.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.profile,
    required this.authService,
    required this.userRepository,
    required this.childRepository,
    required this.presenceRepository,
    required this.formQuestionRepository,
    required this.levelRepository,
    required this.classRepository,
    required this.muralRepository,
    required this.notificationRepository,
    required this.muralReadsRepository,
    required this.themeController,
  });

  final UserProfile profile;
  final GoogleAuthService authService;
  final UserRepository userRepository;
  final ChildRepository childRepository;
  final PresenceRepository presenceRepository;
  final FormQuestionRepository formQuestionRepository;
  final LevelRepository levelRepository;
  final ClassRepository classRepository;
  final MuralPostsRepository muralRepository;
  final NotificationsRepository notificationRepository;
  final MuralReadsRepository muralReadsRepository;
  final ThemeController themeController;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Só usado quando [widget.profile.role] é admin; `null` = papel real.
  UserRole? _rolePreview;

  bool get _canPreviewRoles => widget.profile.role == UserRole.admin;

  UserProfile get _effectiveProfile {
    final preview = _rolePreview;
    if (!_canPreviewRoles || preview == null) {
      return widget.profile;
    }
    return widget.profile.copyWith(role: preview);
  }

  void _setRolePreview(UserRole role) {
    if (!_canPreviewRoles) {
      return;
    }
    setState(() {
      _rolePreview = role == widget.profile.role ? null : role;
    });
  }

  void _openProfile(BuildContext context) {
    final profile = _effectiveProfile;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => UserProfileScreen(
          profile: profile,
          authService: widget.authService,
          userRepository: widget.userRepository,
        ),
      ),
    );
  }

  void _openUsers(BuildContext context) {
    final profile = _effectiveProfile;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => UsersScreen(
          profile: profile,
          userRepository: widget.userRepository,
          childRepository: widget.childRepository,
        ),
      ),
    );
  }

  void _openChildren(BuildContext context) {
    final profile = _effectiveProfile;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ChildrenScreen(
          profile: profile,
          childRepository: widget.childRepository,
          userRepository: widget.userRepository,
          levelRepository: widget.levelRepository,
          classRepository: widget.classRepository,
        ),
      ),
    );
  }

  void _openForms(BuildContext context) {
    final profile = _effectiveProfile;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => FormQuestionsScreen(
          profile: profile,
          formQuestionRepository: widget.formQuestionRepository,
          levelRepository: widget.levelRepository,
        ),
      ),
    );
  }

  void _openLevels(BuildContext context) {
    final profile = _effectiveProfile;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => LevelsScreen(
          profile: profile,
          levelRepository: widget.levelRepository,
        ),
      ),
    );
  }

  void _openClasses(BuildContext context) {
    final profile = _effectiveProfile;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ClassesScreen(
          profile: profile,
          classRepository: widget.classRepository,
          childRepository: widget.childRepository,
          userRepository: widget.userRepository,
        ),
      ),
    );
  }

  Widget _buildModule(
    BuildContext context,
    ShellModule module,
    void Function(ShellModule) selectModule,
  ) {
    final profile = _effectiveProfile;
    switch (module) {
      case ShellModule.presenca:
        return PresenceHomeBody(
          profile: profile,
          childRepository: widget.childRepository,
          presenceRepository: widget.presenceRepository,
          formQuestionRepository: widget.formQuestionRepository,
          classRepository: widget.classRepository,
          userRepository: widget.userRepository,
        );
      case ShellModule.mural:
        final greetingName = profile.displayName?.trim();
        final greeting = profile.role == UserRole.responsavel
            ? (greetingName != null && greetingName.isNotEmpty
                ? 'Olá, $greetingName!'
                : 'Bem-vindo ao Conecta Creche')
            : null;
        return MuralScreen(
          repository: widget.muralRepository,
          authorUid: profile.uid,
          role: profile.role,
          notificationRepository: widget.notificationRepository,
          muralReadsRepository: widget.muralReadsRepository,
          userRepository: widget.userRepository,
          childRepository: widget.childRepository,
          presenceRepository: widget.presenceRepository,
          classRepository: widget.classRepository,
          mostrarAppBar: true,
          saudacao: greeting,
          podePublicar: profile.role.canPublishMural,
        );
      case ShellModule.incidentes:
        return IncidentesScreen(
          presenceRepository: widget.presenceRepository,
          childRepository: widget.childRepository,
          userRepository: widget.userRepository,
        );
      case ShellModule.relatorios:
        return RelatoriosScreen(
          responsibleUid: profile.uid,
          childRepository: widget.childRepository,
          presenceRepository: widget.presenceRepository,
        );
      case ShellModule.menu:
        final tabs = shellTabsFor(profile.role);
        return Scaffold(
          appBar: AppBar(title: const Text('Menu')),
          body: UserMenuBody(
            profile: profile,
            moduleTabs:
                tabs.where((t) => t.module != ShellModule.menu).toList(),
            onSelectModule: selectModule,
            onOpenUsers:
                profile.canManageUsers ? () => _openUsers(context) : null,
            onOpenChildren: profile.role.canOperatePresence
                ? () => _openChildren(context)
                : null,
            onOpenForms: profile.role.canConfigureForms
                ? () => _openForms(context)
                : null,
            onOpenLevels: profile.role.canManageLevelsAndClasses
                ? () => _openLevels(context)
                : null,
            onOpenClasses: profile.role.canManageLevelsAndClasses
                ? () => _openClasses(context)
                : null,
            onOpenProfile: () => _openProfile(context),
            themeController: widget.themeController,
            onSignOut: widget.authService.signOut,
            onPreviewRole: _canPreviewRoles ? _setRolePreview : null,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _effectiveProfile;
    final tabs = shellTabsFor(profile.role);
    if (tabs.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Sem acesso operacional.')),
      );
    }

    return _MediaRecoveryHint(
      child: RoleShellView(
        key: ValueKey(profile.role),
        tabs: tabs,
        initialIndex: defaultShellTabIndex(profile.role),
        buildBody: _buildModule,
      ),
    );
  }
}

/// Mostra SnackBar se o Android matou a Activity no Photo Picker e a imagem
/// foi recuperada via [FormMediaRecovery].
class _MediaRecoveryHint extends StatefulWidget {
  const _MediaRecoveryHint({required this.child});

  final Widget child;

  @override
  State<_MediaRecoveryHint> createState() => _MediaRecoveryHintState();
}

class _MediaRecoveryHintState extends State<_MediaRecoveryHint> {
  @override
  void initState() {
    super.initState();
    FormMediaRecovery.hint.addListener(_onHint);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onHint());
  }

  @override
  void dispose() {
    FormMediaRecovery.hint.removeListener(_onHint);
    super.dispose();
  }

  void _onHint() {
    final message = FormMediaRecovery.hint.value;
    if (message == null || !mounted) {
      return;
    }
    FormMediaRecovery.acknowledgeHint();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 5)),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
