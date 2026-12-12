import 'package:flutter/material.dart';

import '../forms/form_media_answer.dart';
import '../forms/form_media_preview.dart';
import '../presence/presence_answer.dart';
import '../presence/presence_record.dart';
import '../presence/presence_repository.dart';
import '../reports/report_aggregation.dart';
import 'incidente_detail_screen.dart';

/// Visão somente leitura da estadia de uma criança em um dia.
///
/// Mostra chegada/saída e **todas** as respostas (ocorrências e incidentes),
/// sem ações de edição. Para gestão/responsável acompanharem o dia sem
/// misturar com o fluxo operacional de registrar.
class PresenceStayViewScreen extends StatefulWidget {
  const PresenceStayViewScreen({
    super.key,
    required this.childId,
    required this.childName,
    required this.dayKey,
    required this.presenceRepository,
    this.focusRecordId,
  });

  final String childId;
  final String childName;
  final String dayKey;
  final PresenceRepository presenceRepository;

  /// Se informado, esse registro aparece primeiro / destacado.
  final String? focusRecordId;

  @override
  State<PresenceStayViewScreen> createState() => _PresenceStayViewScreenState();
}

class _PresenceStayViewScreenState extends State<PresenceStayViewScreen> {
  bool _loading = true;
  String? _error;
  List<PresenceRecord> _records = const [];
  Map<String, List<PresenceAnswer>> _answersByRecordId = const {};

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final all =
          await widget.presenceRepository.listByChildId(childId: widget.childId);
      final dayRecords = all
          .where((r) => r.dayKey == widget.dayKey)
          .toList(growable: false)
        ..sort((a, b) => a.arrivedAt.compareTo(b.arrivedAt));

      final answersByRecordId = <String, List<PresenceAnswer>>{};
      for (final record in dayRecords) {
        final answers =
            await widget.presenceRepository.listAnswers(recordId: record.id);
        answers.sort((a, b) {
          final aAt = a.recordedAt ?? a.createdAt ?? DateTime(0);
          final bAt = b.recordedAt ?? b.createdAt ?? DateTime(0);
          return aAt.compareTo(bAt);
        });
        answersByRecordId[record.id] = answers;
      }

      if (!mounted) return;
      setState(() {
        _records = dayRecords;
        _answersByRecordId = answersByRecordId;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = summarizeChildDay(
      dayKey: widget.dayKey,
      records: _records,
      answersByRecordId: _answersByRecordId,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.childName),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: _loading ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(context, summary),
    );
  }

  Widget _buildBody(BuildContext context, ChildDaySummary summary) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Não foi possível carregar a estadia.\n$_error',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ordered = _orderedRecords();

    return ListView(
      key: ValueKey('stay-view-${widget.childId}-${widget.dayKey}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(
          'Estadia · ${widget.dayKey}',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          _statusLabel(summary.status),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (summary.hasIncident) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.warning_amber_outlined, color: scheme.error, size: 18),
              const SizedBox(width: 6),
              Text(
                summary.incidentAnswers.length == 1
                    ? '1 incidente neste dia'
                    : '${summary.incidentAnswers.length} incidentes neste dia',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Somente leitura: acompanhe o dia sem registrar alterações.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        if (ordered.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Text(
              'Sem registro de presença neste dia.',
              style: theme.textTheme.bodyMedium,
            ),
          )
        else
          for (final record in ordered) ...[
            const SizedBox(height: 16),
            _StayRecordCard(
              record: record,
              answers: _answersByRecordId[record.id] ?? const [],
              childName: widget.childName,
              highlighted: record.id == widget.focusRecordId,
            ),
          ],
      ],
    );
  }

  List<PresenceRecord> _orderedRecords() {
    final focus = widget.focusRecordId;
    if (focus == null) return _records;
    final preferred = <PresenceRecord>[];
    final rest = <PresenceRecord>[];
    for (final record in _records) {
      if (record.id == focus) {
        preferred.add(record);
      } else {
        rest.add(record);
      }
    }
    return [...preferred, ...rest];
  }

  static String _statusLabel(ChildDayPresenceStatus status) => switch (status) {
        ChildDayPresenceStatus.absent => 'Ausente',
        ChildDayPresenceStatus.present => 'Presente (ainda na creche)',
        ChildDayPresenceStatus.left => 'Saiu',
      };
}

class _StayRecordCard extends StatelessWidget {
  const _StayRecordCard({
    required this.record,
    required this.answers,
    required this.childName,
    required this.highlighted,
  });

  final PresenceRecord record;
  final List<PresenceAnswer> answers;
  final String childName;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final arrival = formatMinutesOfDay(minutesOfDay(record.arrivedAt));
    final departure = record.departedAt == null
        ? 'Ainda na creche'
        : formatMinutesOfDay(minutesOfDay(record.departedAt!));

    final incidents = answers.where((a) => a.isIncident).toList();
    final routine = answers.where((a) => !a.isIncident).toList();

    return Card(
      key: ValueKey('stay-record-${record.id}'),
      elevation: highlighted ? 1 : 0,
      color: highlighted
          ? scheme.primaryContainer.withValues(alpha: 0.35)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chegada $arrival · Saída $departure',
              style: theme.textTheme.titleSmall,
            ),
            if (record.isOpen)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Registro aberto',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.tertiary,
                  ),
                ),
              ),
            if (incidents.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Incidentes',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.error,
                ),
              ),
              for (final answer in incidents)
                _AnswerTile(
                  answer: answer,
                  emphasizeIncident: true,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (context) => IncidenteDetailScreen(
                          incident: PresenceIncident(
                            answer: answer,
                            recordId: record.id,
                            childId: record.childId,
                            dayKey: record.dayKey,
                          ),
                          childName: childName,
                        ),
                      ),
                    );
                  },
                ),
            ],
            if (routine.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Ocorrências e saída', style: theme.textTheme.labelLarge),
              for (final answer in routine)
                _AnswerTile(answer: answer, emphasizeIncident: false),
            ],
            if (answers.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Nenhuma ocorrência ou incidente neste registro.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.answer,
    required this.emphasizeIncident,
    this.onTap,
  });

  final PresenceAnswer answer;
  final bool emphasizeIncident;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final when = answer.recordedAt ?? answer.createdAt;
    final media = FormMediaAnswer.tryParse(answer.value);
    final time = when == null ? null : _formatTime(when);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: emphasizeIncident
          ? Icon(Icons.warning_amber_outlined, color: scheme.error)
          : media != null && media.mime.startsWith('image/')
              ? SizedBox(
                  width: 40,
                  height: 40,
                  child: FormMediaPreview(
                    media: media,
                    maxHeight: 40,
                    showLabel: false,
                  ),
                )
              : const Icon(Icons.notes_outlined),
      title: Text(answer.questionSnapshot.prompt),
      subtitle: Text(
        [
          ?time,
          answer.recordedPhase.label,
          if (answer.displayValue.isNotEmpty) answer.displayValue,
        ].join(' · '),
      ),
      trailing: onTap != null ? const Icon(Icons.chevron_right) : null,
      onTap: onTap ??
          (media != null && media.mime.startsWith('image/')
              ? () => showFormMediaFullscreen(context, media)
              : null),
    );
  }

  static String _formatTime(DateTime when) {
    final local = when.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
