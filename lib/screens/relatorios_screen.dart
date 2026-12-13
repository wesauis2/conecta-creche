import 'package:flutter/material.dart';

import '../presence/child.dart';
import '../presence/child_repository.dart';
import '../presence/presence_answer.dart';
import '../presence/presence_clock.dart';
import '../presence/presence_record.dart';
import '../presence/presence_repository.dart';
import '../reports/report_aggregation.dart';
import '../util/pt_br_datetime.dart';
import 'presence_stay_view_screen.dart';

/// Tab Relatórios do responsável: macro->micro só das crianças vinculadas.
/// Cards e timeline alinhados à presença da gestão; sem "Registrado por".
class RelatoriosScreen extends StatefulWidget {
  RelatoriosScreen({
    super.key,
    required this.responsibleUid,
    required this.childRepository,
    required this.presenceRepository,
    DateTime? now,
  }) : now = now ?? PresenceClock.now();

  final String responsibleUid;
  final ChildRepository childRepository;
  final PresenceRepository presenceRepository;

  /// Âncora do período (default = agora SP). Injetável nos testes.
  final DateTime now;

  @override
  State<RelatoriosScreen> createState() => _RelatoriosScreenState();
}

class _ChildReportBundle {
  const _ChildReportBundle({
    required this.child,
    required this.today,
    required this.periodRecords,
    required this.answersByRecordId,
    required this.routine,
  });

  final Child child;
  final ChildDaySummary today;
  final List<PresenceRecord> periodRecords;
  final Map<String, List<PresenceAnswer>> answersByRecordId;
  final RoutinePeriodStats routine;
}

class _RelatoriosScreenState extends State<RelatoriosScreen> {
  late DateTime _anchor = DateTime(
    widget.now.year,
    widget.now.month,
    widget.now.day,
  );

  bool _loading = true;
  String? _error;
  List<_ChildReportBundle> _bundles = const [];

  ReportPeriod get _period => ReportPeriod.weekContaining(_anchor);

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
      final children = await widget.childRepository
          .listChildrenForResponsible(widget.responsibleUid);

      if (children.isEmpty) {
        if (!mounted) return;
        setState(() {
          _bundles = const [];
          _loading = false;
        });
        return;
      }

      final period = _period;
      final dayKeys = period.dayKeys.toSet();
      final periodRecords = <PresenceRecord>[];
      for (final child in children) {
        final childRecords =
            await widget.presenceRepository.listByChildId(childId: child.id);
        for (final record in childRecords) {
          if (dayKeys.contains(record.dayKey)) {
            periodRecords.add(record);
          }
        }
      }

      final answersByRecordId = <String, List<PresenceAnswer>>{};
      for (final record in periodRecords) {
        answersByRecordId[record.id] =
            await widget.presenceRepository.listAnswers(recordId: record.id);
      }

      final todayKey = PresenceClock.dayKeyFor(widget.now);
      final bundles = <_ChildReportBundle>[];
      for (final child in children) {
        final childRecords = periodRecords
            .where((r) => r.childId == child.id)
            .toList(growable: false);
        final childAnswers = <String, List<PresenceAnswer>>{
          for (final record in childRecords)
            record.id: answersByRecordId[record.id] ?? const [],
        };
        bundles.add(
          _ChildReportBundle(
            child: child,
            today: summarizeChildDay(
              dayKey: todayKey,
              records: childRecords,
              answersByRecordId: childAnswers,
            ),
            periodRecords: childRecords,
            answersByRecordId: childAnswers,
            routine: routineStatsForPeriod(records: childRecords),
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _bundles = bundles;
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

  void _shiftWeek(int deltaWeeks) {
    setState(() {
      _anchor = _anchor.add(Duration(days: 7 * deltaWeeks));
    });
    _reload();
  }

  void _openChildDetail(_ChildReportBundle bundle) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _RelatorioChildDetailScreen(
          bundle: bundle,
          period: _period,
          presenceRepository: widget.presenceRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatórios'),
        actions: [
          IconButton(
            key: const ValueKey('relatorios-reload'),
            tooltip: 'Atualizar',
            onPressed: _loading ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading && _bundles.isEmpty && _error == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _bundles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Não foi possível carregar os relatórios.\n$_error',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (!_loading && _bundles.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Nenhuma criança vinculada.\n'
            'Peça à gestão para associar as crianças à sua conta.',
            key: ValueKey('relatorios-empty'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final period = _period;
    return Column(
      children: [
        _WeekNavigator(
          startDayKey: period.startDayKey,
          endDayKey: period.endDayKey,
          onPrevious: () => _shiftWeek(-1),
          onNext: () => _shiftWeek(1),
        ),
        Expanded(
          child: ListView(
            key: const ValueKey('relatorios-list'),
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            children: [
              for (final bundle in _bundles) ...[
                _ChildMacroCard(
                  bundle: bundle,
                  onTap: () => _openChildDetail(bundle),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _WeekNavigator extends StatelessWidget {
  const _WeekNavigator({
    required this.startDayKey,
    required this.endDayKey,
    required this.onPrevious,
    required this.onNext,
  });

  final String startDayKey;
  final String endDayKey;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('relatorios-week-prev'),
            onPressed: onPrevious,
            tooltip: 'Semana anterior',
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              'Semana ${PtBrDateTime.dayKey(startDayKey)} até '
              '${PtBrDateTime.dayKey(endDayKey)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            key: const ValueKey('relatorios-week-next'),
            onPressed: onNext,
            tooltip: 'Próxima semana',
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _ChildMacroCard extends StatelessWidget {
  const _ChildMacroCard({required this.bundle, required this.onTap});

  final _ChildReportBundle bundle;
  final VoidCallback onTap;

  /// Dia mais recente da semana com incidente, se houver.
  String? get _weekIncidentDayKey {
    String? dayKey;
    for (final record in bundle.periodRecords) {
      final answers = bundle.answersByRecordId[record.id] ?? const [];
      if (!answers.any((a) => a.isIncident)) {
        continue;
      }
      if (dayKey == null || record.dayKey.compareTo(dayKey) > 0) {
        dayKey = record.dayKey;
      }
    }
    return dayKey;
  }

  String? get _arrivedTodayLabel {
    final today = bundle.today;
    if (today.status != ChildDayPresenceStatus.present &&
        today.status != ChildDayPresenceStatus.left) {
      return null;
    }
    if (today.records.isEmpty) {
      return null;
    }
    final record = today.records.first;
    return 'Chegou às ${PtBrDateTime.time(PresenceClock.asSaoPaulo(record.arrivedAt))}';
  }

  String? get _leftTodayLabel {
    final today = bundle.today;
    if (today.status != ChildDayPresenceStatus.left) {
      return null;
    }
    PresenceRecord? closed;
    for (final record in today.records) {
      if (record.departedAt == null) {
        continue;
      }
      if (closed == null ||
          record.departedAt!.isAfter(closed.departedAt!)) {
        closed = record;
      }
    }
    final departedAt = closed?.departedAt;
    if (departedAt == null) {
      return null;
    }
    return 'Saiu às ${PtBrDateTime.time(PresenceClock.asSaoPaulo(departedAt))}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final incidentDay = _weekIncidentDayKey;
    final arrived = _arrivedTodayLabel;
    final left = _leftTodayLabel;
    final lines = <String>[
      if (incidentDay != null)
        'Incidente em ${PtBrDateTime.dayKey(incidentDay)}',
      ?arrived,
      ?left,
    ];

    return Material(
      key: ValueKey('relatorio-child-${bundle.child.id}'),
      color: scheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          decoration: BoxDecoration(
            border: Border.all(color: scheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bundle.child.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final line in lines) ...[
                      const SizedBox(height: 4),
                      Text(
                        line,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: line.startsWith('Incidente')
                              ? scheme.error
                              : scheme.onSurfaceVariant,
                          fontWeight: line.startsWith('Incidente')
                              ? FontWeight.w600
                              : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _WellbeingChip(wellbeing: _weekWellbeing(bundle)),
              Icon(
                Icons.chevron_right,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Badge do card da lista: resume a semana (incidente > presença > ausente).
ChildDayWellbeing _weekWellbeing(_ChildReportBundle bundle) {
  var sawPresence = false;
  var sawOpen = false;
  for (final dayKey in {
    for (final record in bundle.periodRecords) record.dayKey,
  }) {
    final summary = summarizeChildDay(
      dayKey: dayKey,
      records: bundle.periodRecords,
      answersByRecordId: bundle.answersByRecordId,
    );
    if (summary.hasIncident) {
      return ChildDayWellbeing.incident;
    }
    if (summary.status == ChildDayPresenceStatus.present) {
      sawOpen = true;
      sawPresence = true;
    } else if (summary.status == ChildDayPresenceStatus.left) {
      sawPresence = true;
    }
  }
  if (!sawPresence) {
    return ChildDayWellbeing.absent;
  }
  if (sawOpen) {
    return ChildDayWellbeing.attention;
  }
  return ChildDayWellbeing.well;
}

String? _arrivedLabel(ChildDaySummary summary) {
  if (summary.status != ChildDayPresenceStatus.present &&
      summary.status != ChildDayPresenceStatus.left) {
    return null;
  }
  if (summary.records.isEmpty) {
    return null;
  }
  final record = summary.records.first;
  return 'Chegou às ${PtBrDateTime.time(PresenceClock.asSaoPaulo(record.arrivedAt))}';
}

String? _leftLabel(ChildDaySummary summary) {
  if (summary.status != ChildDayPresenceStatus.left) {
    return null;
  }
  PresenceRecord? closed;
  for (final record in summary.records) {
    if (record.departedAt == null) {
      continue;
    }
    if (closed == null || record.departedAt!.isAfter(closed.departedAt!)) {
      closed = record;
    }
  }
  final departedAt = closed?.departedAt;
  if (departedAt == null) {
    return null;
  }
  return 'Saiu às ${PtBrDateTime.time(PresenceClock.asSaoPaulo(departedAt))}';
}

class _WellbeingChip extends StatelessWidget {
  const _WellbeingChip({required this.wellbeing});

  final ChildDayWellbeing wellbeing;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (wellbeing) {
      ChildDayWellbeing.well => ('Bem', Colors.green.shade700),
      ChildDayWellbeing.attention => ('Atenção', Colors.orange.shade800),
      ChildDayWellbeing.incident =>
        ('Incidente', Theme.of(context).colorScheme.error),
      ChildDayWellbeing.absent => ('Ausente', Colors.blueGrey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _RelatorioChildDetailScreen extends StatelessWidget {
  const _RelatorioChildDetailScreen({
    required this.bundle,
    required this.period,
    required this.presenceRepository,
  });

  final _ChildReportBundle bundle;
  final ReportPeriod period;
  final PresenceRepository presenceRepository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(bundle.child.name)),
      body: ListView(
        key: ValueKey('relatorio-detail-${bundle.child.id}'),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        children: [
          for (final dayKey in period.dayKeys) ...[
            _DaySummaryCard(
              dayKey: dayKey,
              child: bundle.child,
              summary: summarizeChildDay(
                dayKey: dayKey,
                records: bundle.periodRecords,
                answersByRecordId: bundle.answersByRecordId,
              ),
              presenceRepository: presenceRepository,
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _DaySummaryCard extends StatelessWidget {
  const _DaySummaryCard({
    required this.dayKey,
    required this.child,
    required this.summary,
    required this.presenceRepository,
  });

  final String dayKey;
  final Child child;
  final ChildDaySummary summary;
  final PresenceRepository presenceRepository;

  void _openTimeline(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PresenceStayViewScreen(
          childId: child.id,
          childName: child.name,
          dayKey: dayKey,
          presenceRepository: presenceRepository,
          showRegisteredBy: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final arrived = _arrivedLabel(summary);
    final left = _leftLabel(summary);
    final incidents = summary.incidentAnswers;
    final tinted = summary.hasIncident
        ? Color.alphaBlend(
            scheme.errorContainer.withValues(alpha: 0.35),
            scheme.surface,
          )
        : scheme.surface;

    return Material(
      key: ValueKey('relatorio-day-$dayKey'),
      color: tinted,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openTimeline(context),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (summary.hasIncident)
                Container(width: 5, color: scheme.error),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (summary.hasIncident) ...[
                            Icon(
                              Icons.warning_amber_outlined,
                              color: scheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              PtBrDateTime.dayKey(dayKey),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          _WellbeingChip(wellbeing: summary.wellbeing),
                        ],
                      ),
                      if (arrived != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          arrived,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (left != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          left,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      for (final answer in incidents) ...[
                        const SizedBox(height: 8),
                        Text(
                          answer.questionSnapshot.prompt,
                          style: theme.textTheme.bodyLarge,
                        ),
                        if (answer.displayValue.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            answer.displayValue.trim(),
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w400,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Icon(
                  Icons.chevron_right,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
