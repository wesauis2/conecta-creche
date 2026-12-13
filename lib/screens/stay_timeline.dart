import 'package:flutter/material.dart';

import '../presence/presence_answer.dart';
import '../presence/presence_clock.dart';
import '../presence/presence_record.dart';
import '../util/pt_br_datetime.dart';

/// Timeline visual da estadia (chegada -> respostas -> saída), compartilhada
/// entre a vista da gestão e os relatórios do responsável.
class StayTimeline extends StatelessWidget {
  const StayTimeline({
    super.key,
    required this.records,
    required this.answersByRecordId,
    this.focusRecordId,
    this.onAnswerTap,
  });

  final List<PresenceRecord> records;
  final Map<String, List<PresenceAnswer>> answersByRecordId;
  final String? focusRecordId;
  final void Function(PresenceRecord record, PresenceAnswer answer)?
      onAnswerTap;

  @override
  Widget build(BuildContext context) {
    final events = buildStayTimelineEvents(
      records: records,
      answersByRecordId: answersByRecordId,
      focusRecordId: focusRecordId,
    );
    if (events.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Sem registro de presença neste dia.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < events.length; i++)
          _StayTimelineRow(
            event: events[i],
            isFirst: i == 0,
            isLast: i == events.length - 1,
            highlighted: events[i].recordId == focusRecordId &&
                events[i].kind == StayTimelineKind.arrival,
            onAnswerTap: events[i].answer == null || onAnswerTap == null
                ? null
                : () {
                    final record = _recordById(events[i].recordId);
                    final answer = events[i].answer;
                    if (record != null && answer != null) {
                      onAnswerTap!(record, answer);
                    }
                  },
          ),
      ],
    );
  }

  PresenceRecord? _recordById(String id) {
    for (final record in records) {
      if (record.id == id) return record;
    }
    return null;
  }
}

enum StayTimelineKind { arrival, departure, open, incident, occurrence }

class StayTimelineEvent {
  const StayTimelineEvent({
    required this.kind,
    required this.at,
    required this.recordId,
    required this.title,
    required this.subtitle,
    this.value,
    this.answer,
  });

  final StayTimelineKind kind;
  final DateTime at;
  final String recordId;
  final String title;
  final String subtitle;
  final String? value;
  final PresenceAnswer? answer;
}

List<StayTimelineEvent> buildStayTimelineEvents({
  required List<PresenceRecord> records,
  required Map<String, List<PresenceAnswer>> answersByRecordId,
  String? focusRecordId,
}) {
  final ordered = _orderedRecords(records, focusRecordId);
  final events = <StayTimelineEvent>[];
  for (final record in ordered) {
    events.add(
      StayTimelineEvent(
        kind: StayTimelineKind.arrival,
        at: record.arrivedAt,
        recordId: record.id,
        title: 'Chegada',
        subtitle: PtBrDateTime.time(PresenceClock.asSaoPaulo(record.arrivedAt)),
      ),
    );
    for (final answer in answersByRecordId[record.id] ?? const []) {
      final when = answer.recordedAt ?? answer.createdAt ?? record.arrivedAt;
      final kindLabel = answer.isIncident ? 'Incidente' : 'Ocorrência';
      final value = answer.displayValue.trim();
      events.add(
        StayTimelineEvent(
          kind: answer.isIncident
              ? StayTimelineKind.incident
              : StayTimelineKind.occurrence,
          at: when,
          recordId: record.id,
          title: kindLabel,
          subtitle: answer.questionSnapshot.prompt,
          value: value.isEmpty ? null : value,
          answer: answer,
        ),
      );
    }
    if (record.departedAt != null) {
      events.add(
        StayTimelineEvent(
          kind: StayTimelineKind.departure,
          at: record.departedAt!,
          recordId: record.id,
          title: 'Saída',
          subtitle: PtBrDateTime.time(
            PresenceClock.asSaoPaulo(record.departedAt!),
          ),
        ),
      );
    } else if (record.isOpen) {
      events.add(
        StayTimelineEvent(
          kind: StayTimelineKind.open,
          at: record.arrivedAt,
          recordId: record.id,
          title: 'Ainda na creche',
          subtitle: 'Registro aberto',
        ),
      );
    }
  }
  return events;
}

List<PresenceRecord> _orderedRecords(
  List<PresenceRecord> records,
  String? focusRecordId,
) {
  if (focusRecordId == null) return records;
  final preferred = <PresenceRecord>[];
  final rest = <PresenceRecord>[];
  for (final record in records) {
    if (record.id == focusRecordId) {
      preferred.add(record);
    } else {
      rest.add(record);
    }
  }
  return [...preferred, ...rest];
}

class _StayTimelineRow extends StatelessWidget {
  const _StayTimelineRow({
    required this.event,
    required this.isFirst,
    required this.isLast,
    required this.highlighted,
    this.onAnswerTap,
  });

  final StayTimelineEvent event;
  final bool isFirst;
  final bool isLast;
  final bool highlighted;
  final VoidCallback? onAnswerTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isIncident = event.kind == StayTimelineKind.incident;
    final tappable = onAnswerTap != null;

    final icon = switch (event.kind) {
      StayTimelineKind.arrival => Icons.login,
      StayTimelineKind.departure => Icons.logout,
      StayTimelineKind.open => Icons.schedule,
      StayTimelineKind.incident => Icons.warning_amber_outlined,
      StayTimelineKind.occurrence => Icons.notes_outlined,
    };
    final iconColor = isIncident
        ? scheme.error
        : highlighted
            ? scheme.primary
            : scheme.onSurfaceVariant;

    final timeLabel = PtBrDateTime.time(PresenceClock.asSaoPaulo(event.at));

    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 28,
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isFirst
                          ? Colors.transparent
                          : scheme.outlineVariant,
                    ),
                  ),
                  Icon(icon, size: 20, color: iconColor),
                  Expanded(
                    child: Container(
                      width: 2,
                      color: isLast
                          ? Colors.transparent
                          : scheme.outlineVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          timeLabel,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          event.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: isIncident ? scheme.error : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      event.subtitle,
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (event.value case final value?) ...[
                      const SizedBox(height: 2),
                      Text(
                        value,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w400,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (tappable)
              Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );

    if (!tappable) {
      return content;
    }
    return InkWell(
      key: ValueKey('stay-event-${event.answer?.id ?? event.kind.name}'),
      onTap: onAnswerTap,
      borderRadius: BorderRadius.circular(8),
      child: content,
    );
  }
}
