import 'package:conecta_creche/forms/form_answer_editor.dart';
import 'package:conecta_creche/forms/form_question.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('initialSelectedOptionId', () {
    const options = [
      FormQuestionOption(id: 'sim', label: 'Sim'),
      FormQuestionOption(id: 'nao', label: 'Não'),
    ];

    test('required choice returns defaultOptionId when applyDefaults', () {
      final q = FormQuestion(
        id: 'q1',
        prompt: 'Comeu?',
        kind: FormQuestionKind.choice,
        options: options,
        defaultOptionId: 'sim',
        flags: const FormQuestionFlags(),
        sortIndex: 0,
        active: true,
        createdBy: 'u1',
        updatedBy: 'u1',
      );
      expect(initialSelectedOptionId(q), 'sim');
      expect(initialSelectedOptionId(q, applyDefaults: true), 'sim');
    });

    test('applyDefaults false returns null (ocorrência)', () {
      final q = FormQuestion(
        id: 'q1',
        prompt: 'Comeu?',
        kind: FormQuestionKind.choice,
        options: options,
        defaultOptionId: 'sim',
        flags: const FormQuestionFlags(),
        sortIndex: 0,
        active: true,
        createdBy: 'u1',
        updatedBy: 'u1',
      );
      expect(initialSelectedOptionId(q, applyDefaults: false), isNull);
    });

    test('optional choice returns null even with defaultOptionId', () {
      final q = FormQuestion(
        id: 'q2',
        prompt: 'Anexo?',
        kind: FormQuestionKind.choice,
        options: options,
        defaultOptionId: 'sim',
        flags: const FormQuestionFlags(optional: true),
        sortIndex: 0,
        active: true,
        createdBy: 'u1',
        updatedBy: 'u1',
      );
      expect(initialSelectedOptionId(q), isNull);
    });

    test('text kind returns null', () {
      final q = FormQuestion(
        id: 'q3',
        prompt: 'Nota',
        kind: FormQuestionKind.text,
        options: const [],
        flags: const FormQuestionFlags(),
        sortIndex: 0,
        active: true,
        createdBy: 'u1',
        updatedBy: 'u1',
      );
      expect(initialSelectedOptionId(q), isNull);
    });
  });
}
