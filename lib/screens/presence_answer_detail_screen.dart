import 'package:flutter/material.dart';

import '../forms/form_answer_view.dart';
import '../presence/presence_answer.dart';
import '../presence/presence_clock.dart';
import '../presence/presence_repository.dart';
import '../users/user_repository.dart';
import '../util/pt_br_datetime.dart';
import 'presence_stay_view_screen.dart';

/// Detalhe de uma resposta (ocorrência ou incidente).
///
/// [showRegisteredBy] só para quem opera presença (gestor/cuidador/admin).
class PresenceAnswerDetailScreen extends StatelessWidget {
  const PresenceAnswerDetailScreen({
    super.key,
    required this.answer,
    required this.childName,
    required this.dayKey,
    required this.recordId,
    required this.childId,
    this.presenceRepository,
    this.userRepository,
    this.showRegisteredBy = false,
  });

  final PresenceAnswer answer;
  final String childName;
  final String dayKey;
  final String recordId;
  final String childId;
  final PresenceRepository? presenceRepository;
  final UserRepository? userRepository;
  final bool showRegisteredBy;

  factory PresenceAnswerDetailScreen.fromIncident({
    Key? key,
    required PresenceIncident incident,
    required String childName,
    PresenceRepository? presenceRepository,
    UserRepository? userRepository,
    bool showRegisteredBy = false,
  }) {
    return PresenceAnswerDetailScreen(
      key: key,
      answer: incident.answer,
      childName: childName,
      dayKey: incident.dayKey,
      recordId: incident.recordId,
      childId: incident.childId,
      presenceRepository: presenceRepository,
      userRepository: userRepository,
      showRegisteredBy: showRegisteredBy,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final when = answer.recordedAt ?? answer.createdAt;
    final isIncident = answer.isIncident;

    return Scaffold(
      appBar: AppBar(
        title: Text(isIncident ? 'Detalhe do incidente' : 'Detalhe'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Row(
            children: [
              if (isIncident) ...[
                Icon(Icons.warning_amber_outlined, color: scheme.error),
                const SizedBox(width: 8),
                Chip(
                  label: const Text('Incidente'),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: scheme.errorContainer,
                  labelStyle: TextStyle(color: scheme.onErrorContainer),
                ),
                const SizedBox(width: 8),
              ],
              Chip(
                label: Text(answer.recordedPhase.label),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(childName, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            [
              PtBrDateTime.dayKey(dayKey),
              if (when != null)
                PtBrDateTime.dateTime(PresenceClock.asSaoPaulo(when)),
            ].join(' · '),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 24),
          FormAnswerViewResolved(
            answer: answer,
            userRepository: showRegisteredBy ? userRepository : null,
            emphasizeIncident: isIncident,
            showRegisteredBy: showRegisteredBy,
          ),
          if (answer.updatedAt != null) ...[
            const SizedBox(height: 16),
            Text('Editado em', style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 2),
            Text(
              PtBrDateTime.dateTime(
                PresenceClock.asSaoPaulo(answer.updatedAt!),
              ),
              style: FormAnswerView.answerStyle(Theme.of(context)),
            ),
          ],
          if (presenceRepository case final repo?) ...[
            const SizedBox(height: 24),
            OutlinedButton.icon(
              key: const ValueKey('incidente-ver-estadia'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => PresenceStayViewScreen(
                      childId: childId,
                      childName: childName,
                      dayKey: dayKey,
                      presenceRepository: repo,
                      focusRecordId: recordId,
                      userRepository: userRepository,
                      showRegisteredBy: showRegisteredBy,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Ver estadia do dia'),
            ),
          ],
        ],
      ),
    );
  }
}
