import 'package:flutter/material.dart';

import '../presence/presence_answer.dart';
import '../presence/presence_clock.dart';
import '../users/user_repository.dart';
import '../util/pt_br_datetime.dart';
import 'form_media_answer.dart';
import 'form_media_preview.dart';

/// Exibe pergunta + resposta no mesmo espírito do [FormAnswerEditor]:
/// prompt em [TextTheme.bodyLarge]; valor como label sem negrito.
///
/// Não mostra ids. Metadados úteis (fase, horário, registrado por) ficam
/// abaixo, com o mesmo padrão de rótulo + valor.
class FormAnswerView extends StatelessWidget {
  const FormAnswerView({
    super.key,
    required this.answer,
    this.registeredByName,
    this.showPhase = true,
    this.showWhen = true,
    this.showRegisteredBy = true,
    this.emphasizeIncident = false,
    this.onTap,
  });

  final PresenceAnswer answer;

  /// Nome legível de quem registrou (nunca uid).
  final String? registeredByName;

  final bool showPhase;
  final bool showWhen;
  final bool showRegisteredBy;
  final bool emphasizeIncident;
  final VoidCallback? onTap;

  /// Estilo da resposta: como label do formulário, sem negrito.
  static TextStyle? answerStyle(ThemeData theme) {
    final base = theme.inputDecorationTheme.labelStyle ??
        theme.textTheme.bodyLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        );
    return base?.copyWith(fontWeight: FontWeight.w400);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final media = FormMediaAnswer.tryParse(answer.value);
    final when = answer.recordedAt ?? answer.createdAt;
    final valueText =
        answer.displayValue.isEmpty ? (media == null ? '-' : null) : answer.displayValue;
    final valueStyle = answerStyle(theme);

    final child = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (emphasizeIncident) ...[
                Icon(
                  Icons.warning_amber_outlined,
                  color: scheme.error,
                  size: 20,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  answer.questionSnapshot.prompt,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
          if (valueText != null) ...[
            const SizedBox(height: 4),
            Text(valueText, style: valueStyle),
          ],
          if (media != null) ...[
            const SizedBox(height: 8),
            if (media.mime.startsWith('image/'))
              FormMediaPreview(
                media: media,
                maxHeight: 120,
                showLabel: true,
              )
            else
              Text(
                media.displayLabel,
                style: valueStyle,
              ),
          ],
          if (showPhase || showWhen || (showRegisteredBy && registeredByName != null)) ...[
            const SizedBox(height: 8),
            if (showPhase)
              _MetaBlock(
                label: 'Fase',
                value: answer.recordedPhase.label,
              ),
            if (showWhen && when != null)
              _MetaBlock(
                label: 'Quando',
                value: PtBrDateTime.dateTime(PresenceClock.asSaoPaulo(when)),
              ),
            if (showRegisteredBy && registeredByName != null)
              _MetaBlock(
                label: 'Registrado por',
                value: registeredByName!,
              ),
          ],
        ],
      ),
    );

    if (onTap == null) {
      return child;
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: child,
    );
  }
}

class _MetaBlock extends StatelessWidget {
  const _MetaBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 2),
          Text(value, style: FormAnswerView.answerStyle(theme)),
        ],
      ),
    );
  }
}

/// Resolve o nome de quem registrou e monta [FormAnswerView] (sem uid).
///
/// [showRegisteredBy] fica ligado só para quem opera presença
/// (gestor/cuidador/admin) - responsável não vê quem registrou.
class FormAnswerViewResolved extends StatelessWidget {
  const FormAnswerViewResolved({
    super.key,
    required this.answer,
    this.userRepository,
    this.showPhase = true,
    this.showWhen = true,
    this.showRegisteredBy = false,
    this.emphasizeIncident = false,
    this.onTap,
  });

  final PresenceAnswer answer;
  final UserRepository? userRepository;
  final bool showPhase;
  final bool showWhen;
  final bool showRegisteredBy;
  final bool emphasizeIncident;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final uid = answer.createdBy;
    final users = userRepository;
    final resolveName = showRegisteredBy && uid != null && users != null;
    if (!resolveName) {
      return FormAnswerView(
        answer: answer,
        emphasizeIncident: emphasizeIncident,
        showPhase: showPhase,
        showWhen: showWhen,
        showRegisteredBy: false,
        onTap: onTap,
      );
    }
    return FutureBuilder<String?>(
      future: users.displayNameForUid(uid),
      builder: (context, snapshot) {
        return FormAnswerView(
          answer: answer,
          emphasizeIncident: emphasizeIncident,
          showPhase: showPhase,
          showWhen: showWhen,
          registeredByName: snapshot.data,
          onTap: onTap,
        );
      },
    );
  }
}
