import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:conecta_creche/forms/form_question.dart';
import 'package:conecta_creche/presence/child_repository.dart';
import 'package:conecta_creche/presence/presence_answer.dart';
import 'package:conecta_creche/presence/presence_repository.dart';
import 'package:conecta_creche/screens/stay_answers_edit_screen.dart';
import 'package:conecta_creche/users/user_profile.dart';
import 'package:conecta_creche/users/user_role.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

FormQuestion _q({
  required String id,
  required String prompt,
  bool incident = false,
}) {
  return FormQuestion(
    id: id,
    prompt: prompt,
    kind: FormQuestionKind.choice,
    options: const [
      FormQuestionOption(id: 'sim', label: 'Sim'),
      FormQuestionOption(id: 'nao', label: 'Não'),
    ],
    flags: FormQuestionFlags(duranteDia: true, incident: incident),
    sortIndex: 0,
    active: true,
  );
}

void main() {
  late FakeFirebaseFirestore firestore;
  late ChildRepository childRepository;
  late PresenceRepository presenceRepository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    childRepository = ChildRepository(firestore: firestore);
    presenceRepository = PresenceRepository(firestore: firestore);
  });

  testWidgets('edita várias answers do dia de uma vez', (tester) async {
    final sofiaId =
        await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
    final recordId = await presenceRepository.registerArrival(
      childId: sofiaId,
      dayKey: '2026-08-30',
      arrivedAt: DateTime.utc(2026, 8, 30, 12),
      createdBy: 'u1',
    );
    final createdAt = DateTime.utc(2026, 8, 30, 14);
    final a1 = await presenceRepository.registerAnswer(
      recordId: recordId,
      question: _q(id: 'q1', prompt: 'Temperatura elevada?', incident: true),
      value: 'nao',
      recordedPhase: RecordedPhase.duranteDia,
      createdBy: 'u1',
      recordedAt: createdAt,
    );
    final a2 = await presenceRepository.registerAnswer(
      recordId: recordId,
      question: _q(id: 'q2', prompt: 'Almoçou bem?'),
      value: 'sim',
      recordedPhase: RecordedPhase.duranteDia,
      createdBy: 'u1',
      recordedAt: createdAt.add(const Duration(hours: 1)),
    );
    for (final id in [a1, a2]) {
      await firestore
          .collection('presence_records')
          .doc(recordId)
          .collection('answers')
          .doc(id)
          .update({'createdAt': Timestamp.fromDate(createdAt)});
    }

    final answers =
        await presenceRepository.listAnswers(recordId: recordId);

    await tester.pumpWidget(
      MaterialApp(
        home: StayAnswersEditScreen(
          profile: const UserProfile(
            uid: 'gestor-1',
            role: UserRole.gestao,
            displayName: 'Gestor',
          ),
          recordId: recordId,
          childName: 'Sofia',
          answers: answers,
          presenceRepository: presenceRepository,
          now: createdAt.add(const Duration(hours: 2)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('stay-answers-edit')), findsOneWidget);
    expect(find.text('Temperatura elevada?'), findsOneWidget);
    expect(find.text('Almoçou bem?'), findsOneWidget);

    // Troca a 1ª resposta nao -> sim (chip Sim da primeira pergunta).
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sim').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('stay-answers-edit-save')));
    await tester.pumpAndSettle();

    final updated = await presenceRepository.listAnswers(recordId: recordId);
    final byId = {for (final a in updated) a.id: a};
    expect(byId[a1]!.value, 'sim');
    expect(byId[a2]!.value, 'sim');
    expect(byId[a1]!.updatedBy, 'gestor-1');
  });

  testWidgets('fora da janela fica somente leitura', (tester) async {
    final sofiaId =
        await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
    final recordId = await presenceRepository.registerArrival(
      childId: sofiaId,
      dayKey: '2026-08-30',
      arrivedAt: DateTime.utc(2026, 8, 30, 12),
      createdBy: 'u1',
    );
    final createdAt = DateTime.utc(2026, 8, 30, 14);
    final answerId = await presenceRepository.registerAnswer(
      recordId: recordId,
      question: _q(id: 'q1', prompt: 'Temperatura elevada?', incident: true),
      value: 'nao',
      recordedPhase: RecordedPhase.duranteDia,
      createdBy: 'u1',
      recordedAt: createdAt,
    );
    await firestore
        .collection('presence_records')
        .doc(recordId)
        .collection('answers')
        .doc(answerId)
        .update({'createdAt': Timestamp.fromDate(createdAt)});

    final answers =
        await presenceRepository.listAnswers(recordId: recordId);

    await tester.pumpWidget(
      MaterialApp(
        home: StayAnswersEditScreen(
          profile: const UserProfile(
            uid: 'gestor-1',
            role: UserRole.gestao,
          ),
          recordId: recordId,
          childName: 'Sofia',
          answers: answers,
          presenceRepository: presenceRepository,
          now: createdAt.add(const Duration(hours: 25)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Somente leitura'), findsOneWidget);
    expect(find.text('Não'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    expect(
      find.byKey(const ValueKey('stay-answers-edit-save')),
      findsOneWidget,
    );
    final save = tester.widget<FilledButton>(
      find.byKey(const ValueKey('stay-answers-edit-save')),
    );
    expect(save.onPressed, isNull);
  });
}
