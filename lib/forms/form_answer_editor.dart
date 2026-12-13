import 'package:flutter/material.dart';

import 'form_media_answer.dart';
import 'form_media_field.dart';
import 'form_question.dart';

/// Initial chip selection for a choice question.
///
/// - [applyDefaults] true (saída obrigatória): uses [FormQuestion.defaultOptionId]
/// - false / optional: null so unanswered stays distinguishable from a deliberate
///   answer (ocorrência trata tudo como opcional).
String? initialSelectedOptionId(
  FormQuestion question, {
  bool applyDefaults = true,
}) {
  if (question.kind != FormQuestionKind.choice &&
      question.kind != FormQuestionKind.choiceOther) {
    return null;
  }
  if (!applyDefaults || question.flags.optional) {
    return null;
  }
  return question.defaultOptionId;
}

/// Inline answer controls for one [FormQuestion] (chips / text / media).
///
/// Layout is prompt then fields: no card. Unselected choice chips use an
/// outlined primary look; selected keep the filled ChoiceChip style.
///
/// Com [canClear], tocar de novo no chip selecionado limpa a resposta
/// (perguntas opcionais / ocorrência).
class FormAnswerEditor extends StatelessWidget {
  const FormAnswerEditor({
    super.key,
    required this.question,
    required this.textController,
    required this.onChoice,
    required this.onChoiceOther,
    required this.onText,
    required this.onMedia,
    this.mediaValue,
    this.selectedOptionId,
    this.labelSuffix = '',
    this.showPrompt = true,
    this.allowClear,
  });

  final FormQuestion question;
  final String? selectedOptionId;
  final TextEditingController textController;
  final FormMediaAnswer? mediaValue;

  /// `null` limpa a seleção (só quando [canClear] é true).
  final void Function(String? optionId) onChoice;
  final void Function(String? optionId, String otherText) onChoiceOther;
  final ValueChanged<String> onText;
  final ValueChanged<FormMediaAnswer?> onMedia;
  final String labelSuffix;

  /// When false, only the answer controls are built (prompt rendered outside,
  /// e.g. on a collapsed optional header).
  final bool showPrompt;

  /// Override: `null` usa [FormQuestionFlags.optional].
  final bool? allowClear;

  /// Permite desmarcar o chip selecionado (opcional / ocorrência).
  bool get canClear => allowClear ?? question.flags.optional;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showPrompt) ...[
          Text(
            '${question.prompt}$labelSuffix',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 8),
        ],
        switch (question.kind) {
          FormQuestionKind.choice || FormQuestionKind.choiceOther => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: question.options.map((option) {
                    final selected = selectedOptionId == option.id;
                    return ChoiceChip(
                      key: ValueKey('choice-${question.id}-${option.id}'),
                      label: Text(option.label),
                      selected: selected,
                      showCheckmark: false,
                      side: BorderSide(color: scheme.primary),
                      selectedColor: scheme.primaryContainer,
                      labelStyle: TextStyle(
                        color: selected
                            ? scheme.onPrimaryContainer
                            : scheme.primary,
                      ),
                      backgroundColor: Colors.transparent,
                      onSelected: (nowSelected) {
                        if (!nowSelected) {
                          if (!canClear) {
                            return;
                          }
                          if (question.kind == FormQuestionKind.choiceOther) {
                            onChoiceOther(null, textController.text);
                          } else {
                            onChoice(null);
                          }
                          return;
                        }
                        if (question.kind == FormQuestionKind.choiceOther) {
                          onChoiceOther(option.id, textController.text);
                        } else {
                          onChoice(option.id);
                        }
                      },
                    );
                  }).toList(),
                ),
                if (question.kind == FormQuestionKind.choiceOther) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: textController,
                    decoration: const InputDecoration(
                      labelText: 'Outra (texto livre)',
                    ),
                    onChanged: (text) {
                      final optionId = selectedOptionId;
                      if (optionId != null) {
                        onChoiceOther(optionId, text);
                      }
                    },
                  ),
                ],
              ],
            ),
          FormQuestionKind.text => TextField(
              controller: textController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Resposta'),
              onChanged: onText,
            ),
          FormQuestionKind.image ||
          FormQuestionKind.audio ||
          FormQuestionKind.video =>
            FormMediaField(
              kind: question.kind,
              value: mediaValue,
              onChanged: onMedia,
            ),
        },
      ],
    );
  }
}

/// Optional/extra question: title only until tapped, then expands to show
/// [FormAnswerEditor] fields (same pattern as the old ListTile list).
class CollapsibleFormQuestion extends StatelessWidget {
  const CollapsibleFormQuestion({
    super.key,
    required this.question,
    required this.expanded,
    required this.onToggle,
    required this.editor,
    this.subtitle,
  });

  final FormQuestion question;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget editor;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(question.prompt),
            subtitle: subtitle == null ? null : Text(subtitle!),
            trailing: Icon(
              expanded ? Icons.expand_less : Icons.chevron_right,
            ),
            onTap: onToggle,
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: editor,
            ),
        ],
      ),
    );
  }
}
