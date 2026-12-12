import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth/google_auth_service.dart';
import 'auth/user_sync_gate.dart';
import 'classes/class_repository.dart';
import 'forms/form_question_repository.dart';
import 'levels/level_repository.dart';
import 'mural/mural_reads_repository.dart';
import 'mural/mural_repository.dart';
import 'mural/notification_repository.dart';
import 'presence/child_repository.dart';
import 'presence/presence_repository.dart';
import 'screens/bootstrap_error_screen.dart';
import 'screens/config_missing_screen.dart';
import 'screens/signed_in_screen.dart';
import 'screens/sign_in_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'users/user_repository.dart';

class ConectaCrecheApp extends StatefulWidget {
  ConectaCrecheApp({
    super.key,
    required this.authService,
    required this.userRepository,
    required this.themeController,
    ChildRepository? childRepository,
    PresenceRepository? presenceRepository,
    FormQuestionRepository? formQuestionRepository,
    LevelRepository? levelRepository,
    ClassRepository? classRepository,
    MuralRepository? muralRepository,
    NotificationRepository? notificationRepository,
    MuralReadsRepository? muralReadsRepository,
    this.bootstrapError,
  })  : childRepository = childRepository ?? ChildRepository(),
        presenceRepository = presenceRepository ?? PresenceRepository(),
        formQuestionRepository =
            formQuestionRepository ?? FormQuestionRepository(),
        levelRepository = levelRepository ?? LevelRepository(),
        classRepository = classRepository ?? ClassRepository(),
        muralRepository = muralRepository ?? MuralRepository(),
        notificationRepository =
            notificationRepository ?? NotificationRepository(),
        muralReadsRepository =
            muralReadsRepository ?? MuralReadsRepositoryImpl();

  final GoogleAuthService authService;
  final UserRepository userRepository;
  final ThemeController themeController;
  final ChildRepository childRepository;
  final PresenceRepository presenceRepository;
  final FormQuestionRepository formQuestionRepository;
  final LevelRepository levelRepository;
  final ClassRepository classRepository;
  final MuralPostsRepository muralRepository;
  final NotificationsRepository notificationRepository;
  final MuralReadsRepository muralReadsRepository;
  final Object? bootstrapError;

  @override
  State<ConectaCrecheApp> createState() => _ConectaCrecheAppState();
}

class _ConectaCrecheAppState extends State<ConectaCrecheApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    // `child` estável + navigatorKey: troca de tema só reaplica Theme,
    // sem remontar rotas / auth / tabs.
    if (widget.bootstrapError != null) {
      return ListenableBuilder(
        listenable: widget.themeController,
        builder: (context, child) {
          return MaterialApp(
            navigatorKey: _navigatorKey,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: widget.themeController.mode,
            home: child,
          );
        },
        child: BootstrapErrorScreen(error: widget.bootstrapError!),
      );
    }

    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Conecta Creche',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: widget.themeController.mode,
          home: child,
        );
      },
      child: StreamBuilder<User?>(
        stream: widget.authService.authStateChanges,
        builder: (context, snapshot) {
          final user = snapshot.data;
          if (user == null) {
            return SignInScreen(authService: widget.authService);
          }
          return UserSyncGate(
            user: user,
            userRepository: widget.userRepository,
            child: SignedInScreen(
              user: user,
              authService: widget.authService,
              userRepository: widget.userRepository,
              childRepository: widget.childRepository,
              presenceRepository: widget.presenceRepository,
              formQuestionRepository: widget.formQuestionRepository,
              levelRepository: widget.levelRepository,
              classRepository: widget.classRepository,
              muralRepository: widget.muralRepository,
              notificationRepository: widget.notificationRepository,
              muralReadsRepository: widget.muralReadsRepository,
              themeController: widget.themeController,
            ),
          );
        },
      ),
    );
  }
}

class ConfigMissingApp extends StatefulWidget {
  const ConfigMissingApp({
    super.key,
    required this.themeController,
  });

  final ThemeController themeController;

  @override
  State<ConfigMissingApp> createState() => _ConfigMissingAppState();
}

class _ConfigMissingAppState extends State<ConfigMissingApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Conecta Creche',
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: widget.themeController.mode,
          home: child,
        );
      },
      child: const ConfigMissingScreen(),
    );
  }
}
