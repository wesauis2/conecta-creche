import 'package:conecta_creche/forms/form_question.dart';
import 'package:conecta_creche/presence/presence_answer.dart';
import 'package:conecta_creche/presence/presence_repository.dart';
import 'package:conecta_creche/screens/incidente_detail_screen.dart';
import 'package:conecta_creche/users/user_profile.dart';
import 'package:conecta_creche/users/user_repository.dart';
import 'package:conecta_creche/users/user_role.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

PresenceIncident _sampleIncident({bool withAudit = true}) {
  return PresenceIncident(
    answer: PresenceAnswer(
      id: 'ans-1',
      questionSnapshot: QuestionSnapshot.fromQuestion(
        FormQuestion(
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
      ),
      value: 'sim',
      flagsSnapshot: const FormQuestionFlags(duranteDia: true, incident: true),
      recordedPhase: RecordedPhase.duranteDia,
      recordedAt: withAudit ? DateTime.utc(2026, 8, 30, 17) : null,
      createdAt: withAudit ? DateTime.utc(2026, 8, 30, 17) : null,
      createdBy: withAudit ? 'cuid-1' : null,
    ),
    recordId: 'rec-1',
    childId: 'child-1',
    dayKey: '2026-08-30',
  );
}

void main() {
  testWidgets('mostra pergunta/resposta estilo form e data pt-BR sem ids',
      (tester) async {
    final firestore = FakeFirebaseFirestore();
    await firestore.collection('users').doc('cuid-1').set({
      'uid': 'cuid-1',
      'displayName': 'Ana Cuidadora',
      'email': 'ana@creche.test',
    });
    await firestore.collection('user_roles').doc('cuid-1').set({
      'role': UserRole.cuidador.name,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: IncidenteDetailScreen(
          incident: _sampleIncident(),
          childName: 'Sofia',
          userRepository: UserRepository(firestore: firestore),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Detalhe do incidente'), findsOneWidget);
    expect(find.text('Sofia'), findsOneWidget);
    expect(find.text('Temperatura elevada?'), findsOneWidget);
    expect(find.text('Sim'), findsOneWidget);
    expect(find.text('Durante o dia'), findsWidgets);
    expect(find.textContaining('30/08/2026'), findsWidgets);
    expect(find.text('Registrado por'), findsOneWidget);
    expect(find.text('Ana Cuidadora'), findsOneWidget);
    expect(find.text('cuid-1'), findsNothing);
    expect(find.text('rec-1'), findsNothing);
    expect(find.text('ans-1'), findsNothing);
    expect(find.text('Ver estadia do dia'), findsNothing);
  });

  testWidgets('com repositorio oferece atalho para ver estadia', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: IncidenteDetailScreen(
          incident: _sampleIncident(withAudit: false),
          childName: 'Sofia',
          presenceRepository: PresenceRepository(
            firestore: FakeFirebaseFirestore(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Ver estadia do dia'), findsOneWidget);
  });
}
