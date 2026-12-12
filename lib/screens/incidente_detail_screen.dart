import 'package:flutter/material.dart';

import '../forms/form_media_answer.dart';
import '../forms/form_media_preview.dart';
import '../presence/presence_answer.dart';
import '../presence/presence_clock.dart';
import '../presence/presence_repository.dart';
import 'presence_stay_view_screen.dart';

/// Detalhe de um incidente para gestão/admin.
class IncidenteDetailScreen extends StatelessWidget {
  const IncidenteDetailScreen({
    super.key,
    required this.incident,
    required this.childName,
    this.presenceRepository,
  });

  final PresenceIncident incident;
  final String childName;

  /// Se informado, oferece ação para abrir a estadia do dia (somente leitura).
  final PresenceRepository? presenceRepository;

  @override
  Widget build(BuildContext context) {
    final answer = incident.answer;
    final scheme = Theme.of(context).colorScheme;
    final when = answer.recordedAt ?? answer.createdAt;
    final media = FormMediaAnswer.tryParse(answer.value);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhe do incidente'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_outlined, color: scheme.error),
              const SizedBox(width: 8),
              Chip(
                label: const Text('Incidente'),
                visualDensity: VisualDensity.compact,
                backgroundColor: scheme.errorContainer,
                labelStyle: TextStyle(color: scheme.onErrorContainer),
              ),
              const SizedBox(width: 8),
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
              incident.dayKey,
              if (when != null) _formatDateTime(when),
            ].join(' · '),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 24),
          Text('Pergunta', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            answer.questionSnapshot.prompt,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          Text('Resposta', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            answer.displayValue.isEmpty ? '-' : answer.displayValue,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (media != null) ...[
            const SizedBox(height: 16),
            Text('Anexo', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            if (media.mime.startsWith('image/'))
              InkWell(
                onTap: () => showFormMediaFullscreen(context, media),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FormMediaPreview(
                    media: media,
                    maxHeight: 240,
                    showLabel: true,
                  ),
                ),
              )
            else
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.attach_file),
                title: Text(media.displayLabel),
                subtitle: Text(media.mime),
              ),
          ],
          const SizedBox(height: 24),
          Text('Registro', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          _MetaRow(label: 'Dia', value: incident.dayKey),
          _MetaRow(label: 'Fase', value: answer.recordedPhase.label),
          _MetaRow(label: 'Registro de presença', value: incident.recordId),
          _MetaRow(label: 'Id da resposta', value: answer.id),
          if (answer.createdBy != null)
            _MetaRow(label: 'Registrado por', value: answer.createdBy!),
          if (answer.createdAt != null)
            _MetaRow(
              label: 'Criado em',
              value: _formatDateTime(answer.createdAt!),
            ),
          if (answer.updatedBy != null)
            _MetaRow(label: 'Última edição por', value: answer.updatedBy!),
          if (answer.updatedAt != null)
            _MetaRow(
              label: 'Editado em',
              value: _formatDateTime(answer.updatedAt!),
            ),
          if (presenceRepository case final repo?) ...[
            const SizedBox(height: 24),
            OutlinedButton.icon(
              key: const ValueKey('incidente-ver-estadia'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => PresenceStayViewScreen(
                      childId: incident.childId,
                      childName: childName,
                      dayKey: incident.dayKey,
                      presenceRepository: repo,
                      focusRecordId: incident.recordId,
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

  static String _formatDateTime(DateTime when) {
    final local = when.toLocal();
    final d = PresenceClock.dayKeyFor(local);
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$d $h:$m';
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
