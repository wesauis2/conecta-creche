import 'package:flutter/material.dart';

import '../forms/form_question_repository.dart';
import '../presence/parecer.dart';
import '../presence/presence_answer.dart';
import '../presence/presence_clock.dart';
import '../presence/presence_record.dart';
import '../presence/presence_repository.dart';
import '../reports/report_aggregation.dart';
import '../users/user_profile.dart';
import '../users/user_repository.dart';
import '../util/pt_br_datetime.dart';
import 'exit_form_screen.dart';
import 'occurrence_form_screen.dart';
import 'parecer_form_screen.dart';
import 'presence_answer_detail_screen.dart';
import 'stay_answers_edit_screen.dart';

/// Timeline da estadia de uma criança em um dia.
///
/// Eventos em ordem cronológica (chegada -> respostas -> saída), cada um
/// numa linha própria. Respostas abrem o detalhe; a lista só mostra resumo
/// (hora + prompt), para o detalhe valer a pena.
///
/// Com [allowActions] e [profile], a gestão pode **ocorrência** /
/// **registrar saída** (registro aberto) ou **editar** (fechado).
/// [showRegisteredBy] só para quem opera presença.
class PresenceStayViewScreen extends StatefulWidget {
  const PresenceStayViewScreen({
    super.key,
    required this.childId,
    required this.childName,
    required this.dayKey,
    required this.presenceRepository,
    this.focusRecordId,
    this.allowActions = false,
    this.profile,
    this.formQuestionRepository,
    this.userRepository,
    this.showRegisteredBy = false,
  });

  final String childId;
  final String childName;
  final String dayKey;
  final PresenceRepository presenceRepository;

  /// Se informado, esse registro aparece primeiro / destacado.
  final String? focusRecordId;

  /// Mostra ações Ocorrência / Editar / Registrar saída (gestão).
  final bool allowActions;
  final UserProfile? profile;
  final FormQuestionRepository? formQuestionRepository;
  final UserRepository? userRepository;

  /// Quem registrou - só gestor/cuidador/admin.
  final bool showRegisteredBy;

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

  PresenceRecord? get _actionRecord {
    final ordered = _orderedRecords();
    if (ordered.isEmpty) {
      return null;
    }
    return ordered.first;
  }

  bool get _canRegisterExit =>
      widget.allowActions &&
      widget.profile != null &&
      (_actionRecord?.isOpen ?? false);

  bool get _canRegisterOccurrence =>
      _canRegisterExit && widget.formQuestionRepository != null;

  List<PresenceAnswer> get _actionAnswers {
    final record = _actionRecord;
    if (record == null) return const [];
    return _answersByRecordId[record.id] ?? const [];
  }

  /// Editar answers do dia (quando há respostas) ou parecer legado (registro
  /// fechado sem answers de formulário).
  bool get _canEdit {
    if (!widget.allowActions ||
        widget.profile == null ||
        _actionRecord == null) {
      return false;
    }
    if (_actionAnswers.isNotEmpty) {
      return true;
    }
    return !_actionRecord!.isOpen;
  }

  Future<void> _registerOccurrence() async {
    final record = _actionRecord;
    final profile = widget.profile;
    final forms = widget.formQuestionRepository;
    if (record == null || !record.isOpen || profile == null || forms == null) {
      return;
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => OccurrenceFormScreen(
          profile: profile,
          recordId: record.id,
          childName: widget.childName,
          formQuestionRepository: forms,
          presenceRepository: widget.presenceRepository,
        ),
      ),
    );
    if (mounted) {
      await _reload();
    }
  }

  Future<void> _registerExit() async {
    final record = _actionRecord;
    final profile = widget.profile;
    if (record == null || !record.isOpen || profile == null) {
      return;
    }

    final useExitForm = widget.formQuestionRepository != null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Registrar saída?'),
        content: Text(
          useExitForm
              ? 'Confirma a saída de ${widget.childName} agora? '
                  'Em seguida você preenche o formulário de saída.'
              : 'Confirma a saída de ${widget.childName} agora? '
                  'Em seguida você preenche o parecer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Registrar saída'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    if (useExitForm) {
      final closed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => ExitFormScreen(
            profile: profile,
            recordId: record.id,
            childName: widget.childName,
            formQuestionRepository: widget.formQuestionRepository!,
            presenceRepository: widget.presenceRepository,
          ),
        ),
      );
      if (closed == true && mounted) {
        await _reload();
      }
      return;
    }

    final parecer = await Navigator.of(context).push<Parecer>(
      MaterialPageRoute(
        builder: (context) => ParecerFormScreen(
          title: 'Saída · ${widget.childName}',
          confirmLabel: 'Confirmar saída',
        ),
      ),
    );
    if (parecer == null || !mounted) {
      return;
    }

    try {
      await widget.presenceRepository.registerDeparture(
        recordId: record.id,
        departedAt: PresenceClock.now(),
        parecer: parecer,
        updatedBy: profile.uid,
      );
      if (mounted) {
        await _reload();
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível registrar a saída: $error')),
        );
      }
    }
  }

  Future<void> _editDay() async {
    final record = _actionRecord;
    final profile = widget.profile;
    if (record == null || profile == null) {
      return;
    }

    final answers = _actionAnswers;
    if (answers.isNotEmpty) {
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => StayAnswersEditScreen(
            profile: profile,
            recordId: record.id,
            childName: widget.childName,
            answers: answers,
            presenceRepository: widget.presenceRepository,
          ),
        ),
      );
      if (saved == true && mounted) {
        await _reload();
      }
      return;
    }

    if (record.isOpen) {
      return;
    }

    final parecer = await Navigator.of(context).push<Parecer>(
      MaterialPageRoute(
        builder: (context) => ParecerFormScreen(
          title: 'Parecer · ${widget.childName}',
          confirmLabel: 'Salvar parecer',
          initialParecer: record.parecer,
        ),
      ),
    );
    if (parecer == null || !mounted) {
      return;
    }

    try {
      await widget.presenceRepository.updateParecer(
        recordId: record.id,
        parecer: parecer,
        updatedBy: profile.uid,
      );
      if (mounted) {
        await _reload();
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível salvar o parecer: $error')),
        );
      }
    }
  }

  void _openAnswerDetail(PresenceRecord record, PresenceAnswer answer) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PresenceAnswerDetailScreen(
          answer: answer,
          childName: widget.childName,
          dayKey: record.dayKey,
          recordId: record.id,
          childId: record.childId,
          userRepository: widget.userRepository,
          showRegisteredBy: widget.showRegisteredBy,
        ),
      ),
    );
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
      bottomNavigationBar: _buildActionBar(),
    );
  }

  Widget? _buildActionBar() {
    if (_loading || _error != null) {
      return null;
    }
    if (!_canRegisterExit && !_canEdit && !_canRegisterOccurrence) {
      return null;
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            if (_canEdit) ...[
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('stay-action-edit'),
                  onPressed: _editDay,
                  child: const Text('Editar'),
                ),
              ),
              if (_canRegisterOccurrence || _canRegisterExit)
                const SizedBox(width: 12),
            ],
            if (_canRegisterOccurrence) ...[
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('stay-action-occurrence'),
                  onPressed: _registerOccurrence,
                  child: const Text('Ocorrência'),
                ),
              ),
              if (_canRegisterExit) const SizedBox(width: 12),
            ],
            if (_canRegisterExit)
              Expanded(
                child: FilledButton(
                  key: const ValueKey('stay-action-exit'),
                  onPressed: _registerExit,
                  child: const Text('Registrar saída'),
                ),
              ),
          ],
        ),
      ),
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
    final events = _buildEvents();

    return ListView(
      key: ValueKey('stay-view-${widget.childId}-${widget.dayKey}'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(
          'Estadia · ${PtBrDateTime.dayKey(widget.dayKey)}',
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
        if (!widget.allowActions) ...[
          const SizedBox(height: 8),
          Text(
            'Somente leitura: acompanhe o dia sem registrar alterações.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        if (events.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Text(
              'Sem registro de presença neste dia.',
              style: theme.textTheme.bodyMedium,
            ),
          )
        else ...[
          const SizedBox(height: 16),
          for (var i = 0; i < events.length; i++)
            _TimelineRow(
              event: events[i],
              isFirst: i == 0,
              isLast: i == events.length - 1,
              highlighted: events[i].recordId == widget.focusRecordId &&
                  events[i].kind == _TimelineKind.arrival,
              onAnswerTap: events[i].answer == null
                  ? null
                  : () => _openAnswerDetail(
                        _recordById(events[i].recordId)!,
                        events[i].answer!,
                      ),
            ),
        ],
      ],
    );
  }

  PresenceRecord? _recordById(String id) {
    for (final record in _records) {
      if (record.id == id) return record;
    }
    return null;
  }

  List<_TimelineEvent> _buildEvents() {
    final events = <_TimelineEvent>[];
    for (final record in _orderedRecords()) {
      events.add(
        _TimelineEvent(
          kind: _TimelineKind.arrival,
          at: record.arrivedAt,
          recordId: record.id,
          title: 'Chegada',
          subtitle: PtBrDateTime.time(PresenceClock.asSaoPaulo(record.arrivedAt)),
        ),
      );
      for (final answer in _answersByRecordId[record.id] ?? const []) {
        final when = answer.recordedAt ?? answer.createdAt ?? record.arrivedAt;
        final kindLabel = answer.isIncident ? 'Incidente' : 'Ocorrência';
        final value = answer.displayValue.trim();
        events.add(
          _TimelineEvent(
            kind: answer.isIncident
                ? _TimelineKind.incident
                : _TimelineKind.occurrence,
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
          _TimelineEvent(
            kind: _TimelineKind.departure,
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
          _TimelineEvent(
            kind: _TimelineKind.open,
            at: record.arrivedAt,
            recordId: record.id,
            title: 'Ainda na creche',
            subtitle: 'Registro aberto',
          ),
        );
      }
    }
    // Ordem por registro (já cronológico) + respostas ordenadas; sem
    // reordenar globalmente para manter "ainda na creche" no fim do bloco.
    return events;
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

enum _TimelineKind { arrival, departure, open, incident, occurrence }

class _TimelineEvent {
  const _TimelineEvent({
    required this.kind,
    required this.at,
    required this.recordId,
    required this.title,
    required this.subtitle,
    this.value,
    this.answer,
  });

  final _TimelineKind kind;
  final DateTime at;
  final String recordId;
  final String title;
  final String subtitle;

  /// Resposta legível (abaixo da pergunta), quando houver.
  final String? value;
  final PresenceAnswer? answer;
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.event,
    required this.isFirst,
    required this.isLast,
    required this.highlighted,
    this.onAnswerTap,
  });

  final _TimelineEvent event;
  final bool isFirst;
  final bool isLast;
  final bool highlighted;
  final VoidCallback? onAnswerTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isIncident = event.kind == _TimelineKind.incident;
    final tappable = onAnswerTap != null;

    final icon = switch (event.kind) {
      _TimelineKind.arrival => Icons.login,
      _TimelineKind.departure => Icons.logout,
      _TimelineKind.open => Icons.schedule,
      _TimelineKind.incident => Icons.warning_amber_outlined,
      _TimelineKind.occurrence => Icons.notes_outlined,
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
