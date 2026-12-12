import 'package:flutter/material.dart';

import '../forms/form_media_answer.dart';
import '../forms/form_media_preview.dart';
import '../presence/child.dart';
import '../presence/child_repository.dart';
import '../presence/presence_answer.dart';
import '../presence/presence_clock.dart';
import '../presence/presence_repository.dart';
import '../users/user_repository.dart';
import '../util/pt_br_datetime.dart';
import 'incidente_detail_screen.dart';

/// Visão global de incidentes (gestão+): lista filtrável e detalhe ao tocar.
/// Ver CONTEXT.md "Incidente".
class IncidentesScreen extends StatefulWidget {
  IncidentesScreen({
    super.key,
    required this.presenceRepository,
    required this.childRepository,
    this.userRepository,
    String? initialDayKey,
  }) : initialDayKey = initialDayKey ?? PresenceClock.todayDayKey();

  final PresenceRepository presenceRepository;
  final ChildRepository childRepository;
  final UserRepository? userRepository;

  /// Dia civil inicial do filtro (default = hoje SP). `null` no state interno
  /// significa "todos os dias"; o construtor só escolhe o default inicial.
  final String initialDayKey;

  @override
  State<IncidentesScreen> createState() => _IncidentesScreenState();
}

class _IncidentesScreenState extends State<IncidentesScreen> {
  late String? _dayKey = widget.initialDayKey;
  String? _childId;
  RecordedPhase? _phase;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<Child> _children = const [];
  List<PresenceIncident> _incidents = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _bootstrap();
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final next = _searchController.text.trim().toLowerCase();
    if (next == _searchQuery) return;
    setState(() => _searchQuery = next);
  }

  Future<void> _bootstrap() async {
    try {
      final children = await widget.childRepository.listActiveChildren();
      if (!mounted) return;
      setState(() => _children = children);
      await _reload();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final incidents = await widget.presenceRepository.listIncidents(
        dayKey: _dayKey,
        childId: _childId,
      );
      if (!mounted) return;
      setState(() {
        _incidents = incidents;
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

  String _childName(String childId) {
    for (final child in _children) {
      if (child.id == childId) return child.name;
    }
    return childId;
  }

  List<PresenceIncident> get _filteredIncidents {
    return _incidents.where((incident) {
      if (_phase != null && incident.answer.recordedPhase != _phase) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      final answer = incident.answer;
      final haystack = [
        _childName(incident.childId),
        answer.questionSnapshot.prompt,
        answer.displayValue,
        incident.dayKey,
        answer.recordedPhase.label,
      ].join(' ').toLowerCase();
      return haystack.contains(_searchQuery);
    }).toList(growable: false);
  }

  Future<void> _pickDay() async {
    final now = PresenceClock.now();
    final initial =
        _dayKey != null ? DateTime.tryParse(_dayKey!) ?? now : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      helpText: 'Filtrar por dia',
      cancelText: 'Todos',
      confirmText: 'Filtrar',
    );
    if (!mounted) return;
    // cancelText still returns null: treat as "todos os dias".
    setState(() {
      _dayKey = picked == null ? null : PresenceClock.dayKeyFor(picked);
    });
    await _reload();
  }

  void _openDetail(PresenceIncident incident) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => IncidenteDetailScreen(
          incident: incident,
          childName: _childName(incident.childId),
          presenceRepository: widget.presenceRepository,
          userRepository: widget.userRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Incidentes'),
        actions: [
          IconButton(
            key: const ValueKey('incidentes-reload'),
            tooltip: 'Atualizar',
            onPressed: _loading ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              key: const ValueKey('incidentes-search'),
              controller: _searchController,
              decoration: InputDecoration(
                labelText: 'Buscar',
                hintText: 'Criança, pergunta ou resposta',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpar busca',
                        onPressed: () {
                          _searchController.clear();
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('incidentes-day-filter'),
                    onPressed: _pickDay,
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(
                      _dayKey == null
                          ? 'Todos os dias'
                          : PtBrDateTime.dayKey(_dayKey!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    key: const ValueKey('incidentes-child-filter'),
                    initialValue: _childId,
                    decoration: const InputDecoration(
                      labelText: 'Criança',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Todas'),
                      ),
                      for (final child in _children)
                        DropdownMenuItem<String?>(
                          value: child.id,
                          child: Text(child.name),
                        ),
                    ],
                    onChanged: (value) async {
                      setState(() => _childId = value);
                      await _reload();
                    },
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                FilterChip(
                  key: const ValueKey('incidentes-phase-all'),
                  label: const Text('Todas as fases'),
                  selected: _phase == null,
                  onSelected: (_) => setState(() => _phase = null),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  key: const ValueKey('incidentes-phase-dia'),
                  label: Text(RecordedPhase.duranteDia.label),
                  selected: _phase == RecordedPhase.duranteDia,
                  onSelected: (_) => setState(
                    () => _phase = RecordedPhase.duranteDia,
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  key: const ValueKey('incidentes-phase-saida'),
                  label: Text(RecordedPhase.saida.label),
                  selected: _phase == RecordedPhase.saida,
                  onSelected: (_) =>
                      setState(() => _phase = RecordedPhase.saida),
                ),
              ],
            ),
          ),
          if (!_loading && _error == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _filteredIncidents.length == 1
                      ? '1 incidente'
                      : '${_filteredIncidents.length} incidentes',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
            ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Não foi possível carregar os incidentes.\n$_error',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final visible = _filteredIncidents;
    if (visible.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Nenhum incidente neste filtro.',
            key: ValueKey('incidentes-empty'),
          ),
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;

    return ListView.separated(
      key: const ValueKey('incidentes-list'),
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
      itemCount: visible.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final incident = visible[index];
        final answer = incident.answer;
        final when = answer.recordedAt ?? answer.createdAt;
        final subtitle = [
          PtBrDateTime.dayKey(incident.dayKey),
          if (when != null)
            PtBrDateTime.dateTime(PresenceClock.asSaoPaulo(when)),
          answer.recordedPhase.label,
          if (answer.displayValue.isNotEmpty) answer.displayValue,
        ].join(' · ');

        final media = FormMediaAnswer.tryParse(answer.value);
        return ListTile(
          key: ValueKey('incident-${answer.id}'),
          leading: media != null && media.mime.startsWith('image/')
              ? SizedBox(
                  width: 48,
                  height: 48,
                  child: FormMediaPreview(
                    media: media,
                    maxHeight: 48,
                    showLabel: false,
                  ),
                )
              : Icon(Icons.warning_amber_outlined, color: scheme.error),
          title: Text(_childName(incident.childId)),
          subtitle: Text(
            '${answer.questionSnapshot.prompt}\n$subtitle',
          ),
          isThreeLine: true,
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _openDetail(incident),
        );
      },
    );
  }
}
