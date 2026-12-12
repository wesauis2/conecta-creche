import 'package:conecta_creche/forms/form_answer_editor.dart';
import 'package:conecta_creche/forms/form_question.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

FormQuestion _choice({
  required bool optional,
  FormQuestionKind kind = FormQuestionKind.choice,
}) {
  return FormQuestion(
    id: 'q1',
    prompt: 'Comeu?',
    kind: kind,
    options: const [
      FormQuestionOption(id: 'sim', label: 'Sim'),
      FormQuestionOption(id: 'nao', label: 'Não'),
    ],
    defaultOptionId: 'sim',
    flags: FormQuestionFlags(optional: optional),
    sortIndex: 0,
    active: true,
    createdBy: 'u1',
    updatedBy: 'u1',
  );
}

class _Harness extends StatefulWidget {
  const _Harness({
    required this.question,
    this.allowClear,
    this.initialOptionId,
  });

  final FormQuestion question;
  final bool? allowClear;
  final String? initialOptionId;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  late String? selected = widget.initialOptionId;
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: FormAnswerEditor(
          question: widget.question,
          allowClear: widget.allowClear,
          selectedOptionId: selected,
          textController: controller,
          onChoice: (id) => setState(() => selected = id),
          onChoiceOther: (id, _) => setState(() => selected = id),
          onText: (_) {},
          onMedia: (_) {},
        ),
      ),
    );
  }
}

void main() {
  group('FormAnswerEditor clear', () {
    testWidgets('optional chip can be deselected', (tester) async {
      await tester.pumpWidget(_Harness(question: _choice(optional: true)));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Sim'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Sim')).selected,
        isTrue,
      );

      await tester.tap(find.widgetWithText(ChoiceChip, 'Sim'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Sim')).selected,
        isFalse,
      );
    });

    testWidgets('required chip ignores deselect unless allowClear',
        (tester) async {
      await tester.pumpWidget(
        _Harness(
          question: _choice(optional: false),
          initialOptionId: 'sim',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Sim'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Sim')).selected,
        isTrue,
      );
    });

    testWidgets('allowClear true clears even required flags', (tester) async {
      await tester.pumpWidget(
        _Harness(
          question: _choice(optional: false),
          allowClear: true,
          initialOptionId: 'sim',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Sim'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Sim')).selected,
        isFalse,
      );
    });
  });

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
