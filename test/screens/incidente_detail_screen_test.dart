import 'package:conecta_creche/forms/form_question.dart';
import 'package:conecta_creche/presence/presence_answer.dart';
import 'package:conecta_creche/presence/presence_repository.dart';
import 'package:conecta_creche/screens/incidente_detail_screen.dart';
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
      recordedAt: withAudit ? DateTime.utc(2026, 8, 30, 14) : null,
      createdAt: withAudit ? DateTime.utc(2026, 8, 30, 14) : null,
      createdBy: withAudit ? 'cuid-1' : null,
    ),
    recordId: 'rec-1',
    childId: 'child-1',
    dayKey: '2026-08-30',
  );
}

void main() {
  testWidgets('mostra criança, pergunta, resposta e metadados', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: IncidenteDetailScreen(
          incident: _sampleIncident(),
          childName: 'Sofia',
        ),
      ),
    );

    expect(find.text('Detalhe do incidente'), findsOneWidget);
    expect(find.text('Sofia'), findsOneWidget);
    expect(find.text('Temperatura elevada?'), findsOneWidget);
    expect(find.text('Sim'), findsOneWidget);
    expect(find.text('Durante o dia'), findsWidgets);
    expect(find.text('cuid-1'), findsOneWidget);
    expect(find.text('rec-1'), findsOneWidget);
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
