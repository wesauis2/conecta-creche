import 'package:conecta_creche/forms/form_question.dart';
import 'package:conecta_creche/presence/child_repository.dart';
import 'package:conecta_creche/presence/presence_answer.dart';
import 'package:conecta_creche/presence/presence_repository.dart';
import 'package:conecta_creche/screens/presence_stay_view_screen.dart';
import 'package:conecta_creche/users/user_profile.dart';
import 'package:conecta_creche/users/user_repository.dart';
import 'package:conecta_creche/users/user_role.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late ChildRepository childRepository;
  late PresenceRepository presenceRepository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    childRepository = ChildRepository(firestore: firestore);
    presenceRepository = PresenceRepository(firestore: firestore);
  });

  testWidgets('timeline resume: abre detalhe; registrado por só com flag',
      (tester) async {
    await firestore.collection('users').doc('u1').set({
      'uid': 'u1',
      'displayName': 'Ana Cuidadora',
    });

    final sofiaId =
        await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
    final recordId = await presenceRepository.registerArrival(
      childId: sofiaId,
      dayKey: '2026-08-30',
      arrivedAt: DateTime.utc(2026, 8, 30, 12),
      createdBy: 'u1',
    );
    await presenceRepository.registerAnswer(
      recordId: recordId,
      question: FormQuestion(
        id: 'q-inc',
        prompt: 'Temperatura elevada?',
        kind: FormQuestionKind.choice,
        options: const [
          FormQuestionOption(id: 'sim', label: 'Sim'),
          FormQuestionOption(id: 'nao', label: 'Não'),
        ],
        flags: const FormQuestionFlags(duranteDia: true, incident: true),
        sortIndex: 0,
        active: true,
      ),
      value: 'sim',
      recordedPhase: RecordedPhase.duranteDia,
      createdBy: 'u1',
      recordedAt: DateTime.utc(2026, 8, 30, 14),
    );
    await presenceRepository.registerAnswer(
      recordId: recordId,
      question: FormQuestion(
        id: 'q-rotina',
        prompt: 'Almoçou bem?',
        kind: FormQuestionKind.choice,
        options: const [
          FormQuestionOption(id: 'sim', label: 'Sim'),
          FormQuestionOption(id: 'nao', label: 'Não'),
        ],
        flags: const FormQuestionFlags(duranteDia: true),
        sortIndex: 1,
        active: true,
      ),
      value: 'sim',
      recordedPhase: RecordedPhase.duranteDia,
      createdBy: 'u1',
      recordedAt: DateTime.utc(2026, 8, 30, 15),
    );

    final users = UserRepository(firestore: firestore);

    await tester.pumpWidget(
      MaterialApp(
        home: PresenceStayViewScreen(
          childId: sofiaId,
          childName: 'Sofia',
          dayKey: '2026-08-30',
          presenceRepository: presenceRepository,
          focusRecordId: recordId,
          userRepository: users,
          showRegisteredBy: true,
          profile: const UserProfile(
            uid: 'u1',
            displayName: 'Ana',
            email: 'ana@test',
            role: UserRole.cuidador,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(ValueKey('stay-view-$sofiaId-2026-08-30')),
      findsOneWidget,
    );
    expect(find.textContaining('1 incidente neste dia'), findsOneWidget);
    expect(find.text('Chegada'), findsOneWidget);
    expect(find.text('Incidente'), findsOneWidget);
    expect(find.text('Ocorrência'), findsOneWidget);
    expect(find.text('Temperatura elevada?'), findsOneWidget);
    expect(find.text('Almoçou bem?'), findsOneWidget);
    expect(find.text('Sim'), findsWidgets);
    expect(find.text('Registrado por'), findsNothing);
    expect(find.textContaining('Somente leitura'), findsOneWidget);

    await tester.tap(find.text('Temperatura elevada?'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhe do incidente'), findsOneWidget);
    expect(find.text('Sim'), findsOneWidget);
    expect(find.text('Registrado por'), findsOneWidget);
    expect(find.text('Ana Cuidadora'), findsOneWidget);
  });

  testWidgets('responsável não vê registrado por no detalhe', (tester) async {
    final sofiaId =
        await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
    final recordId = await presenceRepository.registerArrival(
      childId: sofiaId,
      dayKey: '2026-08-30',
      arrivedAt: DateTime.utc(2026, 8, 30, 12),
      createdBy: 'u1',
    );
    await presenceRepository.registerAnswer(
      recordId: recordId,
      question: FormQuestion(
        id: 'q-inc',
        prompt: 'Temperatura elevada?',
        kind: FormQuestionKind.choice,
        options: const [
          FormQuestionOption(id: 'sim', label: 'Sim'),
          FormQuestionOption(id: 'nao', label: 'Não'),
        ],
        flags: const FormQuestionFlags(duranteDia: true, incident: true),
        sortIndex: 0,
        active: true,
      ),
      value: 'sim',
      recordedPhase: RecordedPhase.duranteDia,
      createdBy: 'u1',
      recordedAt: DateTime.utc(2026, 8, 30, 14),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PresenceStayViewScreen(
          childId: sofiaId,
          childName: 'Sofia',
          dayKey: '2026-08-30',
          presenceRepository: presenceRepository,
          showRegisteredBy: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Temperatura elevada?'));
    await tester.pumpAndSettle();

    expect(find.text('Detalhe do incidente'), findsOneWidget);
    expect(find.text('Sim'), findsOneWidget);
    expect(find.text('Registrado por'), findsNothing);
  });
}
