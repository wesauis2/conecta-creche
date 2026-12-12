import 'package:flutter/material.dart';

import '../forms/form_answer_editor.dart';
import '../forms/form_media_answer.dart';
import '../forms/form_question.dart';
import '../presence/presence_answer.dart';
import '../presence/presence_clock.dart';
import '../presence/presence_repository.dart';
import '../users/user_profile.dart';
import '../util/pt_br_datetime.dart';

/// Edita de uma vez todas as answers de um registro (durante o dia + saída).
///
/// Prefill a partir dos snapshots; só persiste o que mudou e ainda está
/// dentro da janela de 24h ([AnswerEditGuard]).
class StayAnswersEditScreen extends StatefulWidget {
  const StayAnswersEditScreen({
    super.key,
    required this.profile,
    required this.recordId,
    required this.childName,
    required this.answers,
    required this.presenceRepository,
    this.now,
  });

  final UserProfile profile;
  final String recordId;
  final String childName;
  final List<PresenceAnswer> answers;
  final PresenceRepository presenceRepository;

  /// Injetável nos testes (janela de 24h).
  final DateTime? now;

  @override
  State<StayAnswersEditScreen> createState() => _StayAnswersEditScreenState();
}

class _StayAnswersEditScreenState extends State<StayAnswersEditScreen> {
  bool _submitting = false;
  late final Map<String, Object?> _drafts;
  late final Map<String, Object?> _originals;
  final Map<String, TextEditingController> _textControllers = {};

  DateTime get _now => widget.now ?? PresenceClock.now();

  @override
  void initState() {
    super.initState();
    _drafts = {};
    _originals = {};
    for (final answer in widget.answers) {
      final value = answer.value;
      _originals[answer.id] = value;
      _drafts[answer.id] = value;
      if (answer.questionSnapshot.kind == FormQuestionKind.text &&
          value is String) {
        _controllerFor(answer.id).text = value;
      } else if (answer.questionSnapshot.kind == FormQuestionKind.choiceOther &&
          value is Map) {
        final other = (value['otherText'] ?? value['other']) as String?;
        if (other != null) {
          _controllerFor(answer.id).text = other;
        }
      }
    }
  }

  @override
  void dispose() {
    for (final c in _textControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String answerId) {
    return _textControllers.putIfAbsent(
      answerId,
      () => TextEditingController(),
    );
  }

  FormQuestion _questionFor(PresenceAnswer answer) {
    final snap = answer.questionSnapshot;
    return FormQuestion(
      id: snap.id,
      prompt: snap.prompt,
      kind: snap.kind,
      options: snap.options,
      defaultOptionId: snap.defaultOptionId,
      flags: answer.flagsSnapshot,
      sortIndex: 0,
      active: true,
    );
  }

  bool _editable(PresenceAnswer answer) {
    final createdAt = answer.createdAt;
    if (createdAt == null) return false;
    return AnswerEditGuard.canEdit(createdAt: createdAt, now: _now);
  }

  String? _draftOptionId(PresenceAnswer answer) {
    final draft = _drafts[answer.id];
    if (draft is String) return draft;
    if (draft is Map && draft['optionId'] is String) {
      return draft['optionId'] as String;
    }
    return null;
  }

  Object? _currentValue(PresenceAnswer answer) {
    final question = _questionFor(answer);
    return switch (question.kind) {
      FormQuestionKind.choice => _drafts[answer.id],
      FormQuestionKind.choiceOther => _drafts[answer.id],
      FormQuestionKind.text =>
        _controllerFor(answer.id).text.trim().isEmpty
            ? null
            : _controllerFor(answer.id).text.trim(),
      FormQuestionKind.image ||
      FormQuestionKind.audio ||
      FormQuestionKind.video =>
        _drafts[answer.id],
    };
  }

  bool _valuesEqual(Object? a, Object? b) {
    if (identical(a, b)) return true;
    if (a == b) return true;
    if (a is Map && b is Map) {
      if (a.length != b.length) return false;
      for (final key in a.keys) {
        if (!b.containsKey(key) || !_valuesEqual(a[key], b[key])) {
          return false;
        }
      }
      return true;
    }
    return false;
  }

  bool get _hasChanges {
    for (final answer in widget.answers) {
      if (!_editable(answer)) continue;
      if (!_valuesEqual(_currentValue(answer), _originals[answer.id])) {
        return true;
      }
    }
    return false;
  }

  Future<void> _save() async {
    if (!_hasChanges || _submitting) return;
    setState(() => _submitting = true);
    try {
      var updated = 0;
      for (final answer in widget.answers) {
        if (!_editable(answer)) continue;
        final next = _currentValue(answer);
        if (_valuesEqual(next, _originals[answer.id])) continue;
        await widget.presenceRepository.updateAnswer(
          recordId: widget.recordId,
          answerId: answer.id,
          value: next,
          updatedBy: widget.profile.uid,
          now: _now,
        );
        updated++;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updated == 1
                ? '1 resposta atualizada.'
                : '$updated respostas atualizadas.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on AnswerEditWindowException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Uma das respostas saiu da janela de 24h e não pode mais ser editada.',
          ),
        ),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível salvar: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final editableCount =
        widget.answers.where(_editable).length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Editar · ${widget.childName}'),
      ),
      body: ListView(
        key: const ValueKey('stay-answers-edit'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            'Altere as respostas do dia de uma vez. '
            'Só entram na janela de 24h após o registro.',
            style: theme.textTheme.bodyMedium,
          ),
          if (editableCount < widget.answers.length) ...[
            const SizedBox(height: 8),
            Text(
              'Respostas fora da janela aparecem só para leitura.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (widget.answers.isEmpty)
            const Text('Nenhuma resposta neste registro.')
          else
            for (final answer in widget.answers) ...[
              _buildAnswerBlock(answer),
              const SizedBox(height: 16),
            ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed:
                    _submitting ? null : () => Navigator.of(context).pop(false),
                child: const Text('Cancelar'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                key: const ValueKey('stay-answers-edit-save'),
                onPressed: _hasChanges && !_submitting ? _save : null,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Salvar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerBlock(PresenceAnswer answer) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final when = answer.recordedAt ?? answer.createdAt;
    final phase = answer.recordedPhase.label;
    final editable = _editable(answer);
    final question = _questionFor(answer);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (answer.isIncident) ...[
              Icon(Icons.warning_amber_outlined, color: scheme.error, size: 18),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                [
                  phase,
                  if (when != null)
                    PtBrDateTime.dateTime(PresenceClock.asSaoPaulo(when)),
                  if (!editable) 'Somente leitura',
                ].join(' · '),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: editable ? scheme.onSurfaceVariant : scheme.outline,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!editable)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(question.prompt, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 4),
              Text(
                answer.displayValue.isEmpty ? '-' : answer.displayValue,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          )
        else
          FormAnswerEditor(
            key: ValueKey('edit-answer-${answer.id}'),
            question: question,
            allowClear: false,
            selectedOptionId: _draftOptionId(answer),
            textController: _controllerFor(answer.id),
            mediaValue: FormMediaAnswer.tryParse(_drafts[answer.id]),
            onChoice: (optionId) {
              setState(() => _drafts[answer.id] = optionId);
            },
            onChoiceOther: (optionId, otherText) {
              setState(() {
                if (optionId == null) {
                  _drafts[answer.id] = null;
                } else {
                  _drafts[answer.id] = <String, dynamic>{
                    'optionId': optionId,
                    if (otherText.trim().isNotEmpty)
                      'otherText': otherText.trim(),
                  };
                }
              });
            },
            onText: (text) {
              setState(() => _drafts[answer.id] = text);
            },
            onMedia: (media) {
              setState(() {
                _drafts[answer.id] = media?.toMap();
              });
            },
          ),
      ],
    );
  }
}
