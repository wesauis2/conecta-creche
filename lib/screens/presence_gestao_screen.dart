import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;

import '../forms/form_question_repository.dart';
import '../presence/child.dart';
import '../presence/child_repository.dart';
import '../presence/presence_answer.dart';
import '../presence/presence_clock.dart';
import '../presence/presence_record.dart';
import '../presence/presence_repository.dart';
import '../users/user_profile.dart';
import '../users/user_repository.dart';
import '../util/pt_br_datetime.dart';
import 'presence_arrival_screen.dart';
import 'presence_stay_view_screen.dart';

enum _GestaoView { semana, mes }

enum _GestaoFilter { presentes, sairam }

/// Contagem do dia no calendário + sinais de atenção.
///
/// Número = crianças com registro no dia. Cor: vermelho se houve incidente;
/// laranja se há entrada sem saída; neutro caso contrário.
class _DayStats {
  const _DayStats({
    required this.childCount,
    required this.hasOpen,
    required this.hasIncident,
  });

  static const empty = _DayStats(
    childCount: 0,
    hasOpen: false,
    hasIncident: false,
  );

  final int childCount;
  final bool hasOpen;
  final bool hasIncident;
}

const List<String> _dowLabels = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];
const List<String> _monthAbbrevs = [
  'jan', 'fev', 'mar', 'abr', 'mai', 'jun',
  'jul', 'ago', 'set', 'out', 'nov', 'dez',
];
const List<String> _monthNames = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];

/// Gestão/admin's aggregate presença home: semana/mês (Dom->Sáb), calendário
/// compacto, lista do dia com filtros Presentes/Saíram (nenhum = ambos),
/// FAB de crianças (só chegada) e tap abre a timeline da estadia.
///
/// Ver CONTEXT.md "Visão da gestão" / "Calendário da gestão" /
/// "Filtro de presença (gestão, detalhe do dia)".
class PresenceGestaoScreen extends StatefulWidget {
  PresenceGestaoScreen({
    super.key,
    required this.profile,
    required this.childRepository,
    required this.presenceRepository,
    this.formQuestionRepository,
    this.userRepository,
    this.appBarLeadingActions = const [],
    DateTime? initialDate,
  }) : initialDate = initialDate ?? PresenceClock.now();

  final UserProfile profile;
  final ChildRepository childRepository;
  final PresenceRepository presenceRepository;

  /// Enables saída com formulário na timeline operacional.
  final FormQuestionRepository? formQuestionRepository;
  final UserRepository? userRepository;

  /// Extra actions before the Semana|Mês control (e.g. profile shortcut).
  final List<Widget> appBarLeadingActions;

  /// Overridable for tests; defaults to "now" in São Paulo civil time.
  final DateTime initialDate;

  @override
  State<PresenceGestaoScreen> createState() => _PresenceGestaoScreenState();
}

class _PresenceGestaoScreenState extends State<PresenceGestaoScreen> {
  late tz.TZDateTime _anchor;
  late String _selectedDayKey;
  _GestaoView _view = _GestaoView.semana;
  final Set<_GestaoFilter> _filters = {};
  Map<String, _DayStats> _stats = {};

  late final Stream<List<Child>> _childrenStream =
      widget.childRepository.watchChildren();

  static tz.TZDateTime _spDate(int year, int month, int day) =>
      tz.TZDateTime(PresenceClock.saoPauloLocation, year, month, day);

  static tz.TZDateTime _dateOnlyInSaoPaulo(DateTime when) {
    final sp = tz.TZDateTime.from(when, PresenceClock.saoPauloLocation);
    return _spDate(sp.year, sp.month, sp.day);
  }

  static tz.TZDateTime _parseDayKey(String key) {
    final parts = key.split('-');
    return _spDate(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  @override
  void initState() {
    super.initState();
    _anchor = _dateOnlyInSaoPaulo(widget.initialDate);
    _selectedDayKey = PresenceClock.dayKeyFor(_anchor);
    _reloadStats();
  }

  Future<_DayStats> _statsForDay(String dayKey) async {
    final records =
        await widget.presenceRepository.listByDayKey(dayKey: dayKey);
    if (records.isEmpty) {
      return _DayStats.empty;
    }
    final childIds = {for (final record in records) record.childId};
    final hasOpen = records.any((record) => record.isOpen);
    final incidents =
        await widget.presenceRepository.listIncidents(dayKey: dayKey);
    return _DayStats(
      childCount: childIds.length,
      hasOpen: hasOpen,
      hasIncident: incidents.isNotEmpty,
    );
  }

  Future<void> _reloadStats() async {
    final days = _view == _GestaoView.semana
        ? _weekDays(_anchor)
        : _monthCells(_anchor).whereType<tz.TZDateTime>().toList();

    final entries = await Future.wait(days.map((day) async {
      final key = PresenceClock.dayKeyFor(day);
      return MapEntry(key, await _statsForDay(key));
    }));

    if (!mounted) {
      return;
    }
    setState(() => _stats = Map.fromEntries(entries));
  }

  List<tz.TZDateTime> _weekDays(tz.TZDateTime anchor) {
    // DateTime.weekday: Mon=1..Sun=7; `% 7` maps Sun to 0 so the week always
    // starts on domingo. See CONTEXT.md "Calendário da gestão".
    final start = anchor.subtract(Duration(days: anchor.weekday % 7));
    return List.generate(7, (i) => start.add(Duration(days: i)));
  }

  List<tz.TZDateTime?> _monthCells(tz.TZDateTime anchor) {
    final first = _spDate(anchor.year, anchor.month, 1);
    final leading = first.weekday % 7;
    final daysInMonth = _spDate(anchor.year, anchor.month + 1, 0).day;
    final cells = <tz.TZDateTime?>[
      for (var i = 0; i < leading; i++) null,
      for (var d = 1; d <= daysInMonth; d++) _spDate(anchor.year, anchor.month, d),
    ];
    final remainder = (7 - cells.length % 7) % 7;
    cells.addAll(List.filled(remainder, null));
    return cells;
  }

  List<List<tz.TZDateTime?>> _chunk7(List<tz.TZDateTime?> cells) {
    final rows = <List<tz.TZDateTime?>>[];
    for (var i = 0; i < cells.length; i += 7) {
      rows.add(cells.sublist(i, i + 7));
    }
    return rows;
  }

  void _shiftPeriod(int delta) {
    setState(() {
      _anchor = _view == _GestaoView.semana
          ? _anchor.add(Duration(days: 7 * delta))
          : _spDate(_anchor.year, _anchor.month + delta, 1);
    });
    _reloadStats();
  }

  void _setView(_GestaoView view) {
    if (view == _view) {
      return;
    }
    setState(() {
      _view = view;
      if (view == _GestaoView.semana) {
        _anchor = _parseDayKey(_selectedDayKey);
      } else {
        final selected = _parseDayKey(_selectedDayKey);
        _anchor = _spDate(selected.year, selected.month, 1);
      }
    });
    _reloadStats();
  }

  /// Selecting a day in month view focuses that week (Dom->Sáb).
  void _selectDay(tz.TZDateTime day) {
    final deepen = _view == _GestaoView.mes;
    setState(() {
      _selectedDayKey = PresenceClock.dayKeyFor(day);
      if (deepen) {
        _view = _GestaoView.semana;
        _anchor = day;
      }
    });
    if (deepen) {
      _reloadStats();
    }
  }

  bool _matchesFilter(PresenceRecord record) {
    if (_filters.isEmpty) {
      return true;
    }
    if (record.isOpen && _filters.contains(_GestaoFilter.presentes)) {
      return true;
    }
    if (!record.isOpen && _filters.contains(_GestaoFilter.sairam)) {
      return true;
    }
    return false;
  }

  String _filterLabel(_GestaoFilter filter) => switch (filter) {
        _GestaoFilter.presentes => 'Presentes',
        _GestaoFilter.sairam => 'Saíram',
      };

  /// pt-BR empty state for the embedded list once the day has records but
  /// the selected chips exclude all of them (only possible with exactly one
  /// chip selected; none selected shows both, per CONTEXT.md "Filtro de
  /// presença (gestão, detalhe do dia)").
  String _filteredEmptyMessage() {
    if (_filters.length == 1 && _filters.contains(_GestaoFilter.presentes)) {
      return 'Nenhuma criança presente neste dia.';
    }
    if (_filters.length == 1 && _filters.contains(_GestaoFilter.sairam)) {
      return 'Nenhuma criança saiu neste dia.';
    }
    return 'Nada nos filtros selecionados.';
  }

  String _rangeLabel() {
    if (_view == _GestaoView.semana) {
      final days = _weekDays(_anchor);
      final start = days.first;
      final end = days.last;
      if (start.month == end.month) {
        return '${start.day} - ${end.day} ${_monthAbbrevs[end.month - 1]}';
      }
      return '${start.day} ${_monthAbbrevs[start.month - 1]} - '
          '${end.day} ${_monthAbbrevs[end.month - 1]}';
    }
    return '${_monthNames[_anchor.month - 1]} ${_anchor.year}';
  }

  Future<void> _openArrival() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PresenceArrivalScreen(
          profile: widget.profile,
          childRepository: widget.childRepository,
          presenceRepository: widget.presenceRepository,
          dayKey: _selectedDayKey,
        ),
      ),
    );
    if (mounted) {
      await _reloadStats();
    }
  }

  Future<void> _onRowTap(Child? child, PresenceRecord record) async {
    if (child == null) {
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => PresenceStayViewScreen(
          childId: child.id,
          childName: child.name,
          dayKey: _selectedDayKey,
          presenceRepository: widget.presenceRepository,
          focusRecordId: record.id,
          allowActions: true,
          profile: widget.profile,
          formQuestionRepository: widget.formQuestionRepository,
          userRepository: widget.userRepository,
          showRegisteredBy: widget.profile.role.canOperatePresence,
        ),
      ),
    );
    if (mounted) {
      await _reloadStats();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Presença'),
        actions: [
          ...widget.appBarLeadingActions,
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<_GestaoView>(
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              segments: const [
                ButtonSegment(
                  value: _GestaoView.semana,
                  label: Text('Semana'),
                ),
                ButtonSegment(
                  value: _GestaoView.mes,
                  label: Text('Mês'),
                ),
              ],
              selected: {_view},
              onSelectionChanged: (selection) => _setView(selection.first),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('gestao-fab-criancas'),
        tooltip: 'Crianças',
        onPressed: _openArrival,
        child: const Icon(Icons.groups_outlined),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _shiftPeriod(-1),
                  tooltip: 'Anterior',
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _rangeLabel(),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _shiftPeriod(1),
                  tooltip: 'Próximo',
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              if (velocity < -200) {
                _shiftPeriod(1);
              } else if (velocity > 200) {
                _shiftPeriod(-1);
              }
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: _view == _GestaoView.semana
                  ? _buildWeekGrid()
                  : _buildMonthGrid(),
            ),
          ),
          Expanded(child: _buildDayDetail()),
        ],
      ),
    );
  }

  Widget _dowHeader() {
    return Row(
      children: _dowLabels
          .map(
            (label) => Expanded(
              child: Center(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildWeekGrid() {
    final days = _weekDays(_anchor);
    return Column(
      key: const ValueKey('gestao-week-grid'),
      children: [
        _dowHeader(),
        const SizedBox(height: 2),
        SizedBox(
          height: 44,
          child: Row(
            children: days.map((day) {
              final key = PresenceClock.dayKeyFor(day);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _DayCell(
                    key: ValueKey('gestao-day-$key'),
                    day: day,
                    stats: _stats[key],
                    selected: key == _selectedDayKey,
                    onTap: () => _selectDay(day),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthGrid() {
    final rows = _chunk7(_monthCells(_anchor));
    return Column(
      key: const ValueKey('gestao-month-grid'),
      children: [
        _dowHeader(),
        const SizedBox(height: 2),
        for (final row in rows)
          SizedBox(
            height: 38,
            child: Row(
              children: row.map((day) {
                if (day == null) {
                  return const Expanded(child: SizedBox.shrink());
                }
                final key = PresenceClock.dayKeyFor(day);
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(1),
                    child: _DayCell(
                      key: ValueKey('gestao-day-$key'),
                      day: day,
                      stats: _stats[key],
                      selected: key == _selectedDayKey,
                      onTap: () => _selectDay(day),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildDayDetail() {
    // Crianças por fora: o FutureBuilder de incidentes remonta com o dia e
    // não pode cancelar/resubscrever o stream de nomes (ficava "removida").
    return StreamBuilder<List<Child>>(
      stream: _childrenStream,
      builder: (context, childrenSnapshot) {
        if (childrenSnapshot.hasError) {
          return _errorMessage('Não foi possível carregar as crianças.');
        }
        if (!childrenSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final childrenById = {
          for (final child in childrenSnapshot.data!) child.id: child,
        };

        return StreamBuilder<List<PresenceRecord>>(
          stream:
              widget.presenceRepository.watchByDayKey(dayKey: _selectedDayKey),
          builder: (context, recordsSnapshot) {
            if (recordsSnapshot.hasError) {
              return _errorMessage(
                'Não foi possível carregar os registros do dia.',
              );
            }
            if (!recordsSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final records = recordsSnapshot.data!;
            final openCount = records.where((r) => r.isOpen).length;
            final filtered = records.where(_matchesFilter).toList()
              ..sort((a, b) => a.arrivedAt.compareTo(b.arrivedAt));

            return FutureBuilder<List<PresenceIncident>>(
              key: ValueKey(
                'gestao-incidents-$_selectedDayKey-${records.length}-'
                '${records.map((r) => r.id).join(',')}',
              ),
              future: widget.presenceRepository.listIncidents(
                dayKey: _selectedDayKey,
              ),
              builder: (context, incidentsSnapshot) {
                final incidentRecordIds = {
                  for (final incident in incidentsSnapshot.data ?? const [])
                    incident.recordId,
                };

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (openCount > 0)
                      Container(
                        margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Atenção: $openCount registro'
                          '${openCount == 1 ? '' : 's'} aberto'
                          '${openCount == 1 ? '' : 's'} neste dia.',
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                      child: Wrap(
                        spacing: 8,
                        children: _GestaoFilter.values.map((filter) {
                          return FilterChip(
                            label: Text(_filterLabel(filter)),
                            selected: _filters.contains(filter),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _filters.add(filter);
                                } else {
                                  _filters.remove(filter);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                    Expanded(
                      child: records.isEmpty
                          ? const Center(child: Text('Sem registros neste dia.'))
                          : filtered.isEmpty
                              ? Center(
                                  child: Text(_filteredEmptyMessage()),
                                )
                              : ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(12, 4, 12, 88),
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final record = filtered[index];
                                    final child = childrenById[record.childId];
                                    return _GestaoRowTile(
                                      childName: child?.name ??
                                          '(criança removida)',
                                      record: record,
                                      hasIncident: incidentRecordIds
                                          .contains(record.id),
                                      onTap: () => _onRowTap(child, record),
                                    );
                                  },
                                ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _errorMessage(String message) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
            textAlign: TextAlign.center,
          ),
        ),
      );
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.stats,
    required this.selected,
    required this.onTap,
  });

  final tz.TZDateTime day;
  final _DayStats? stats;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = stats ?? _DayStats.empty;
    final countText = s.childCount > 0 ? '${s.childCount}' : '';
    // Cores do ColorScheme (fromSeed): error/tertiary já vêm com contraste
    // adequado no surface do tema - sem vermelho/laranja hardcoded.
    final Color? countColor;
    if (s.hasIncident) {
      countColor = scheme.error;
    } else if (s.hasOpen) {
      countColor = scheme.tertiary;
    } else if (s.childCount > 0) {
      countColor = scheme.onSurfaceVariant;
    } else {
      countColor = null;
    }

    final cellBg = selected ? scheme.primaryContainer : scheme.surface;

    return Material(
      color: cellBg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  fontSize: 12,
                  height: 1.1,
                  color: selected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurface,
                ),
              ),
              if (countText.isNotEmpty)
                Text(
                  countText,
                  key: ValueKey(
                    'gestao-day-count-${PresenceClock.dayKeyFor(day)}',
                  ),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: countColor,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GestaoRowTile extends StatelessWidget {
  const _GestaoRowTile({
    required this.childName,
    required this.record,
    required this.hasIncident,
    required this.onTap,
  });

  final String childName;
  final PresenceRecord record;
  final bool hasIncident;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final arrived = PtBrDateTime.time(
      PresenceClock.asSaoPaulo(record.arrivedAt),
    );
    final meta = record.isOpen
        ? 'Chegou $arrived'
        : 'Saiu ${PtBrDateTime.time(PresenceClock.asSaoPaulo(record.departedAt ?? record.arrivedAt))} · '
            'chegou $arrived';

    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          key: ValueKey('gestao-row-${record.id}'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: scheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              if (hasIncident) ...[
                Icon(
                  Icons.warning_amber_outlined,
                  key: ValueKey('gestao-row-incident-${record.id}'),
                  color: scheme.error,
                  size: 22,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      childName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(meta, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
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
