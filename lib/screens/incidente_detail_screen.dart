import 'package:flutter/material.dart';

import '../presence/presence_answer.dart';
import '../presence/presence_repository.dart';
import '../users/user_repository.dart';
import 'presence_answer_detail_screen.dart';

/// Detalhe de um incidente para gestão/admin.
///
/// Delega para [PresenceAnswerDetailScreen]. [showRegisteredBy] default true
/// porque esta tela é da operação (gestor/cuidador).
class IncidenteDetailScreen extends StatelessWidget {
  const IncidenteDetailScreen({
    super.key,
    required this.incident,
    required this.childName,
    this.presenceRepository,
    this.userRepository,
    this.showRegisteredBy = true,
  });

  final PresenceIncident incident;
  final String childName;
  final PresenceRepository? presenceRepository;
  final UserRepository? userRepository;
  final bool showRegisteredBy;

  @override
  Widget build(BuildContext context) {
    return PresenceAnswerDetailScreen.fromIncident(
      incident: incident,
      childName: childName,
      presenceRepository: presenceRepository,
      userRepository: userRepository,
      showRegisteredBy: showRegisteredBy,
    );
  }
}
