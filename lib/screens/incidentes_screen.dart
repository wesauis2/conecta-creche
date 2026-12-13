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
///
/// Linha visual alinhada à presença: cards com faixa de alerta, pergunta +
/// resposta no resumo; toque abre o detalhe completo.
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
        PtBrDateTime.dayKey(incident.dayKey),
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
    final theme = Theme.of(context);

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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              key: const ValueKey('incidentes-search'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar criança, pergunta ou resposta',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpar busca',
                        onPressed: _searchController.clear,
                        icon: const Icon(Icons.clear),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('incidentes-day-filter'),
                    onPressed: _pickDay,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_today_outlined, size: 18),
                    label: Text(
                      _dayKey == null
                          ? 'Todos os dias'
                          : PtBrDateTime.dayKey(_dayKey!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String?>(
                    key: const ValueKey('incidentes-child-filter'),
                    initialValue: _childId,
                    decoration: InputDecoration(
                      labelText: 'Criança',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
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
              child: Text(
                _filteredIncidents.length == 1
                    ? '1 incidente'
                    : '${_filteredIncidents.length} incidentes',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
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

    return ListView.separated(
      key: const ValueKey('incidentes-list'),
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      itemCount: visible.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final incident = visible[index];
        return _IncidenteRowTile(
          incident: incident,
          childName: _childName(incident.childId),
          onTap: () => _openDetail(incident),
        );
      },
    );
  }
}

class _IncidenteRowTile extends StatelessWidget {
  const _IncidenteRowTile({
    required this.incident,
    required this.childName,
    required this.onTap,
  });

  final PresenceIncident incident;
  final String childName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final answer = incident.answer;
    final when = answer.recordedAt ?? answer.createdAt;
    final media = FormMediaAnswer.tryParse(answer.value);
    final valueText = answer.displayValue.trim();
    final meta = [
      PtBrDateTime.dayKey(incident.dayKey),
      if (when != null) PtBrDateTime.time(PresenceClock.asSaoPaulo(when)),
      answer.recordedPhase.label,
    ].join(' · ');

    return Material(
      key: ValueKey('incident-${answer.id}'),
      color: Color.alphaBlend(
        scheme.errorContainer.withValues(alpha: 0.35),
        scheme.surface,
      ),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: scheme.error),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_outlined,
                            key: ValueKey('incident-warning-${answer.id}'),
                            color: scheme.error,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              childName,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.errorContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              answer.recordedPhase.label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onErrorContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        answer.questionSnapshot.prompt,
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (valueText.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          valueText,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w400,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (media != null && media.mime.startsWith('image/')) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: FormMediaPreview(
                            media: media,
                            maxHeight: 72,
                            showLabel: false,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        meta,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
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
