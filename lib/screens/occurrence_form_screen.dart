import 'package:flutter/material.dart';

import '../forms/form_answer_editor.dart';
import '../forms/form_media_answer.dart';
import '../forms/form_question.dart';
import '../forms/form_question_repository.dart';
import '../presence/presence_answer.dart';
import '../presence/presence_repository.dart';
import '../users/user_profile.dart';

/// Fluxo "durante o dia": lista `durante_dia` com campos inline (sem card).
/// Tudo é tratado como opcional: sem seleção padrão; só grava o que o
/// cuidador tocou. Opcionais do template ficam colapsadas até o tap.
/// Um único "Registrar" no rodapé persiste os answers respondidos.
class OccurrenceFormScreen extends StatefulWidget {
  const OccurrenceFormScreen({
    super.key,
    required this.profile,
    required this.recordId,
    required this.childName,
    this.childLevelId,
    required this.formQuestionRepository,
    required this.presenceRepository,
  });

  final UserProfile profile;
  final String recordId;
  final String childName;
  final String? childLevelId;
  final FormQuestionRepository formQuestionRepository;
  final PresenceRepository presenceRepository;

  @override
  State<OccurrenceFormScreen> createState() => _OccurrenceFormScreenState();
}

class _OccurrenceFormScreenState extends State<OccurrenceFormScreen> {
  bool _showHidden = false;
  bool _submitting = false;
  final Map<String, Object?> _drafts = {};
  final Map<String, TextEditingController> _textControllers = {};
  final Set<String> _explicitGestures = {};
  final Set<String> _expandedOptionalIds = {};

  @override
  void dispose() {
    for (final c in _textControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String questionId) {
    return _textControllers.putIfAbsent(
      questionId,
      () => TextEditingController(),
    );
  }

  String? _draftOptionId(FormQuestion question) {
    final draft = _drafts[question.id];
    if (draft is String) {
      return draft;
    }
    if (draft is Map && draft['optionId'] is String) {
      return draft['optionId'] as String;
    }
    return null;
  }

  Object? _valueFor(FormQuestion question) {
    return switch (question.kind) {
      FormQuestionKind.choice => _drafts[question.id],
      FormQuestionKind.choiceOther => _drafts[question.id],
      FormQuestionKind.text =>
        _controllerFor(question.id).text.trim().isEmpty
            ? null
            : _controllerFor(question.id).text.trim(),
      FormQuestionKind.image ||
      FormQuestionKind.audio ||
      FormQuestionKind.video =>
        _drafts[question.id],
    };
  }

  bool _isAnswered(FormQuestion question) {
    if (!_explicitGestures.contains(question.id)) {
      return false;
    }
    final value = _valueFor(question);
    if (value == null) {
      return false;
    }
    if (value is String && value.trim().isEmpty) {
      return false;
    }
    if (question.kind == FormQuestionKind.choice ||
        question.kind == FormQuestionKind.choiceOther) {
      return _draftOptionId(question) != null;
    }
    if (question.kind.isMedia) {
      return FormMediaAnswer.tryParse(value) != null;
    }
    return true;
  }

  List<FormQuestion> _answeredAmong(List<FormQuestion> questions) {
    return questions.where(_isAnswered).toList();
  }

  Future<void> _submit(List<FormQuestion> visible) async {
    final toSave = _answeredAmong(visible);
    if (toSave.isEmpty || _submitting) {
      if (toSave.isEmpty && mounted) {
        Navigator.of(context).pop();
      }
      return;
    }

    setState(() => _submitting = true);
    try {
      var hadIncident = false;
      for (final question in toSave) {
        final value = _valueFor(question);
        if (value == null) {
          continue;
        }
        await widget.presenceRepository.registerAnswer(
          recordId: widget.recordId,
          question: question,
          value: value,
          recordedPhase: RecordedPhase.duranteDia,
          createdBy: widget.profile.uid,
        );
        if (question.flags.incident) {
          hadIncident = true;
        }
      }
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hadIncident
                ? 'Ocorrência registrada (inclui incidente).'
                : 'Ocorrência registrada.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on PresenceRecordClosedException {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registro já fechado; não é possível registrar.'),
        ),
      );
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível salvar: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _onChoice(FormQuestion question, String? optionId) {
    setState(() {
      if (optionId == null) {
        _drafts.remove(question.id);
        _explicitGestures.remove(question.id);
      } else {
        _drafts[question.id] = optionId;
        _explicitGestures.add(question.id);
      }
    });
  }

  void _onChoiceOther(
    FormQuestion question,
    String? optionId,
    String otherText,
  ) {
    setState(() {
      if (optionId == null) {
        _drafts.remove(question.id);
        _explicitGestures.remove(question.id);
      } else {
        _drafts[question.id] = <String, dynamic>{
          'optionId': optionId,
          if (otherText.trim().isNotEmpty) 'otherText': otherText.trim(),
        };
        _explicitGestures.add(question.id);
      }
    });
  }

  void _onText(FormQuestion question, String text) {
    setState(() {
      _drafts[question.id] = text;
      _explicitGestures.add(question.id);
    });
  }

  void _onMedia(FormQuestion question, FormMediaAnswer? media) {
    setState(() {
      if (media == null) {
        _drafts.remove(question.id);
        _explicitGestures.remove(question.id);
      } else {
        _drafts[question.id] = media.toMap();
        _explicitGestures.add(question.id);
      }
    });
  }

  Widget _editor(FormQuestion question, {required bool showPrompt}) {
    return FormAnswerEditor(
      question: question,
      showPrompt: showPrompt,
      // Ocorrência: tudo pode ficar sem resposta; chip selecionado dá para limpar.
      allowClear: true,
      selectedOptionId: _draftOptionId(question),
      textController: _controllerFor(question.id),
      mediaValue: FormMediaAnswer.tryParse(_drafts[question.id]),
      onChoice: (optionId) => _onChoice(question, optionId),
      onChoiceOther: (optionId, otherText) =>
          _onChoiceOther(question, optionId, otherText),
      onText: (text) => _onText(question, text),
      onMedia: (media) => _onMedia(question, media),
    );
  }

  Widget _buildQuestion(FormQuestion question) {
    final optional = question.flags.optional;
    final incidentLabel = question.flags.incident ? 'Incidente' : null;

    if (optional) {
      final expanded = _expandedOptionalIds.contains(question.id);
      return CollapsibleFormQuestion(
        question: question,
        expanded: expanded,
        subtitle: [
          'Opcional',
          ?incidentLabel,
        ].join(' · '),
        onToggle: () {
          setState(() {
            if (expanded) {
              _expandedOptionalIds.remove(question.id);
            } else {
              _expandedOptionalIds.add(question.id);
            }
          });
        },
        editor: _editor(question, showPrompt: false),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (incidentLabel != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                incidentLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
              ),
            ),
          _editor(question, showPrompt: true),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Ocorrência · ${widget.childName}'),
      ),
      body: StreamBuilder<List<FormQuestion>>(
        stream: widget.formQuestionRepository.watchQuestions(activeOnly: true),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Não foi possível carregar as perguntas.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snapshot.data!
              .where((q) => q.appliesToLevel(widget.childLevelId))
              .toList();
          final shortList = all
              .where(
                (q) =>
                    q.matchesCaregiverView(FormCaregiverViewFilter.duranteDia),
              )
              .toList();
          final hidden = all
              .where(
                (q) => q.matchesCaregiverView(FormCaregiverViewFilter.ocultas),
              )
              .toList();

          final visible = [
            ...shortList,
            if (_showHidden) ...hidden.where((q) => !shortList.contains(q)),
          ];

          final hasAnswer = visible.any(_isAnswered);

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Text(
                      'Toque nas respostas que deseja registrar. '
                      'Só o que for respondido é salvo.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    if (visible.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Nenhuma pergunta configurada para durante o dia.\n'
                          'Gestão pode cadastrar em Formulários.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      ...visible.map(_buildQuestion),
                    if (hidden.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () =>
                            setState(() => _showHidden = !_showHidden),
                        child: Text(
                          _showHidden
                              ? 'Ocultar mais perguntas'
                              : 'Mais perguntas',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Cancelar'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: hasAnswer && !_submitting
                            ? () => _submit(visible)
                            : null,
                        child: _submitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Registrar'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
