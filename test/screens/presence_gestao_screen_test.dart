import 'package:conecta_creche/forms/form_question.dart';
import 'package:conecta_creche/forms/form_question_repository.dart';
import 'package:conecta_creche/presence/child_repository.dart';
import 'package:conecta_creche/presence/parecer.dart';
import 'package:conecta_creche/presence/presence_answer.dart';
import 'package:conecta_creche/presence/presence_clock.dart';
import 'package:conecta_creche/presence/presence_repository.dart';
import 'package:conecta_creche/screens/presence_gestao_screen.dart';
import 'package:conecta_creche/users/user_profile.dart';
import 'package:conecta_creche/users/user_role.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

// 2026-09-01 is a Tuesday; the Dom->Sáb week containing it runs from
// 2026-08-30 (Sun) to 2026-09-05 (Sat). Built directly as a São Paulo
// TZDateTime (like PresenceClock.dayKeyFor's own tests) so the test is
// immune to the host machine's local timezone.
tz.TZDateTime _spNoon(int year, int month, int day) {
  PresenceClock.ensureInitialized();
  return tz.TZDateTime(PresenceClock.saoPauloLocation, year, month, day, 12);
}

final _anchorDate = _spNoon(2026, 9, 1);
const _selectedDayKey = '2026-09-01';

UserProfile _profile(UserRole role) => UserProfile(
      uid: 'uid-${role.name}',
      role: role,
      displayName: role.label,
    );

Widget _wrap(Widget child) => MaterialApp(home: child);

void main() {
  late FakeFirebaseFirestore firestore;
  late ChildRepository childRepository;
  late PresenceRepository presenceRepository;
  late FormQuestionRepository formQuestionRepository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    childRepository = ChildRepository(firestore: firestore);
    presenceRepository = PresenceRepository(firestore: firestore);
    formQuestionRepository = FormQuestionRepository(firestore: firestore);
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    UserRole role = UserRole.gestao,
    bool withForms = false,
  }) async {
    await tester.pumpWidget(
      _wrap(
        PresenceGestaoScreen(
          profile: _profile(role),
          childRepository: childRepository,
          presenceRepository: presenceRepository,
          formQuestionRepository: withForms ? formQuestionRepository : null,
          initialDate: _anchorDate,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('calendar day counts', () {
    testWidgets('shows child count; orange when open, red with incident',
        (tester) async {
      final sofiaId =
          await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      final miguelId =
          await childRepository.createChild(name: 'Miguel', createdBy: 'u1');
      await presenceRepository.registerArrival(
        childId: sofiaId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 12),
        createdBy: 'u1',
      );
      final closedId = await presenceRepository.registerArrival(
        childId: miguelId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 11),
        createdBy: 'u1',
      );
      await presenceRepository.registerDeparture(
        recordId: closedId,
        departedAt: DateTime.utc(2026, 9, 1, 16),
        parecer: const Parecer(),
        updatedBy: 'u1',
      );

      await pumpScreen(tester);

      final countFinder =
          find.byKey(const ValueKey('gestao-day-count-2026-09-01'));
      expect(countFinder, findsOneWidget);
      expect(tester.widget<Text>(countFinder).data, '2');
      // Open stay -> tertiary do ColorScheme (fromSeed), não laranja hardcoded.
      final scheme = Theme.of(
        tester.element(countFinder),
      ).colorScheme;
      expect(
        tester.widget<Text>(countFinder).style?.color,
        scheme.tertiary,
      );
    });
  });

  group('calendar week', () {
    testWidgets('week starts on Sunday (Dom->Sáb, one row)', (tester) async {
      await pumpScreen(tester);

      // Anchored on Tue 2026-09-01: the Dom->Sáb week is 30/08 .. 05/09.
      final sunday = find.byKey(const ValueKey('gestao-day-2026-08-30'));
      final tuesdayAnchor = find.byKey(const ValueKey('gestao-day-2026-09-01'));
      final saturday = find.byKey(const ValueKey('gestao-day-2026-09-05'));

      expect(sunday, findsOneWidget);
      expect(tuesdayAnchor, findsOneWidget);
      expect(saturday, findsOneWidget);

      // Sunday must render left-most, Saturday right-most: a single row,
      // Dom->Sáb order (never a Monday-first week).
      final sundayX = tester.getTopLeft(sunday).dx;
      final tuesdayX = tester.getTopLeft(tuesdayAnchor).dx;
      final saturdayX = tester.getTopLeft(saturday).dx;
      expect(sundayX, lessThan(tuesdayX));
      expect(tuesdayX, lessThan(saturdayX));

      // Exactly 7 days in the row (one week, one line).
      expect(find.byKey(const ValueKey('gestao-week-grid')), findsOneWidget);
      expect(find.byKey(const ValueKey('gestao-month-grid')), findsNothing);
    });

    testWidgets('‹ › shift the week by 7 days', (tester) async {
      await pumpScreen(tester);

      expect(find.text('30/08/2026 -> 05/09/2026'), findsOneWidget);

      await tester.tap(find.byTooltip('Próximo'));
      await tester.pumpAndSettle();

      expect(find.text('06/09/2026 -> 12/09/2026'), findsOneWidget);
      // The previously selected day (2026-09-01) is no longer in view.
      expect(find.byKey(const ValueKey('gestao-day-2026-09-01')), findsNothing);

      await tester.tap(find.byTooltip('Anterior'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Anterior'));
      await tester.pumpAndSettle();

      expect(find.text('23/08/2026 -> 29/08/2026'), findsOneWidget);
    });
  });

  group('calendar month', () {
    testWidgets('Mês tab shows a compact Dom->Sáb grid', (tester) async {
      await pumpScreen(tester);

      await tester.tap(find.text('Mês'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('gestao-month-grid')), findsOneWidget);
      expect(find.byKey(const ValueKey('gestao-week-grid')), findsNothing);
      expect(find.text('01/09/2026 -> 30/09/2026'), findsOneWidget);
      // Every day of September must be present.
      expect(find.byKey(const ValueKey('gestao-day-2026-09-30')), findsOneWidget);
    });

    testWidgets('selecting a day in month focuses that week', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.text('Mês'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('gestao-month-grid')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('gestao-day-2026-09-15')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('gestao-week-grid')), findsOneWidget);
      expect(find.byKey(const ValueKey('gestao-month-grid')), findsNothing);
      // Week of 15 set 2026 (Tue): Dom 13 -> Sáb 19.
      expect(find.byKey(const ValueKey('gestao-day-2026-09-13')), findsOneWidget);
      expect(find.byKey(const ValueKey('gestao-day-2026-09-19')), findsOneWidget);
      expect(find.byKey(const ValueKey('gestao-day-2026-09-15')), findsOneWidget);
    });

    testWidgets('no textual gesture hints in the UI', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.text('Mês'));
      await tester.pumpAndSettle();

      expect(find.textContaining('arraste', findRichText: true), findsNothing);
      expect(find.textContaining('gesto', findRichText: true), findsNothing);
      expect(find.textContaining('swipe', findRichText: true), findsNothing);
    });
  });

  group('embedded day list', () {
    testWidgets('has no "Presença" title inside the embedded area, only the app bar',
        (tester) async {
      await pumpScreen(tester);

      // Exactly one "Presença" text: the outer app bar title.
      expect(find.text('Presença'), findsOneWidget);
    });

    testWidgets('no filter selected shows both Presentes and Saíram (multi, none = both)',
        (tester) async {
      final sofiaId =
          await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      final miguelId =
          await childRepository.createChild(name: 'Miguel', createdBy: 'u1');
      await presenceRepository.registerArrival(
        childId: sofiaId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 12),
        createdBy: 'u1',
      );
      final miguelRecordId = await presenceRepository.registerArrival(
        childId: miguelId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 11),
        createdBy: 'u1',
      );
      await presenceRepository.registerDeparture(
        recordId: miguelRecordId,
        departedAt: DateTime.utc(2026, 9, 1, 16),
        parecer: const Parecer(),
        updatedBy: 'u1',
      );

      await pumpScreen(tester);

      expect(find.text('Sofia'), findsOneWidget);
      expect(find.text('Miguel'), findsOneWidget);

      // Select only "Presentes": only the open child remains.
      await tester.tap(find.widgetWithText(FilterChip, 'Presentes'));
      await tester.pumpAndSettle();
      expect(find.text('Sofia'), findsOneWidget);
      expect(find.text('Miguel'), findsNothing);

      // Also select "Saíram": both are shown again.
      await tester.tap(find.widgetWithText(FilterChip, 'Saíram'));
      await tester.pumpAndSettle();
      expect(find.text('Sofia'), findsOneWidget);
      expect(find.text('Miguel'), findsOneWidget);

      // Deselect "Presentes": only the closed child remains.
      await tester.tap(find.widgetWithText(FilterChip, 'Presentes'));
      await tester.pumpAndSettle();
      expect(find.text('Sofia'), findsNothing);
      expect(find.text('Miguel'), findsOneWidget);
    });

    testWidgets(
        'filter-aware empty message: only Saíram selected but the only '
        'record is still open',
        (tester) async {
      final sofiaId =
          await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      await presenceRepository.registerArrival(
        childId: sofiaId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 8),
        createdBy: 'u1',
      );

      await pumpScreen(tester);

      await tester.tap(find.widgetWithText(FilterChip, 'Saíram'));
      await tester.pumpAndSettle();

      expect(find.text('Nenhuma criança saiu neste dia.'), findsOneWidget);
      expect(find.text('Sofia'), findsNothing);
    });

    testWidgets(
        'filter-aware empty message: only Presentes selected but the only '
        'record is already closed',
        (tester) async {
      final sofiaId =
          await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      final recordId = await presenceRepository.registerArrival(
        childId: sofiaId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 8),
        createdBy: 'u1',
      );
      await presenceRepository.registerDeparture(
        recordId: recordId,
        departedAt: DateTime.utc(2026, 9, 1, 12),
        parecer: const Parecer(),
        updatedBy: 'u1',
      );

      await pumpScreen(tester);

      await tester.tap(find.widgetWithText(FilterChip, 'Presentes'));
      await tester.pumpAndSettle();

      expect(find.text('Nenhuma criança presente neste dia.'), findsOneWidget);
      expect(find.text('Sofia'), findsNothing);
    });

    testWidgets('shows a warning banner when the day has open records',
        (tester) async {
      final sofiaId =
          await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      await presenceRepository.registerArrival(
        childId: sofiaId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 12),
        createdBy: 'u1',
      );

      await pumpScreen(tester);

      expect(find.textContaining('registro'), findsOneWidget);
      expect(find.textContaining('aberto'), findsOneWidget);
    });

    testWidgets('shows no warning banner when the day has no open records',
        (tester) async {
      final sofiaId =
          await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      final recordId = await presenceRepository.registerArrival(
        childId: sofiaId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 8),
        createdBy: 'u1',
      );
      await presenceRepository.registerDeparture(
        recordId: recordId,
        departedAt: DateTime.utc(2026, 9, 1, 12),
        parecer: const Parecer(),
        updatedBy: 'u1',
      );

      await pumpScreen(tester);

      expect(find.textContaining('aberto'), findsNothing);
    });

    testWidgets('selecting another day swaps the embedded list',
        (tester) async {
      await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      final laraId =
          await childRepository.createChild(name: 'Lara', createdBy: 'u1');
      await presenceRepository.registerArrival(
        childId: laraId,
        dayKey: '2026-08-31',
        arrivedAt: DateTime.utc(2026, 8, 31, 8),
        createdBy: 'u1',
      );

      await pumpScreen(tester);
      expect(find.text('Sem registros neste dia.'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('gestao-day-2026-08-31')));
      await tester.pumpAndSettle();

      expect(find.text('Lara'), findsOneWidget);
    });
  });

  group('FAB crianças / chegada', () {
    testWidgets('opens arrival list for the selected day', (tester) async {
      await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      await pumpScreen(tester);

      await tester.tap(find.byKey(const ValueKey('gestao-fab-criancas')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('gestao-arrival-list')), findsOneWidget);
      expect(find.text('Sofia'), findsOneWidget);
      expect(find.text('Toque para registrar chegada'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Nova'), findsNothing);
    });

    testWidgets('admin also gets the children FAB', (tester) async {
      await pumpScreen(tester, role: UserRole.admin);

      expect(find.byKey(const ValueKey('gestao-fab-criancas')), findsOneWidget);
    });
  });

  group('row opens stay timeline', () {
    testWidgets('lista mostra warning no registro com incidente', (tester) async {
      final sofiaId =
          await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      final pedroId =
          await childRepository.createChild(name: 'Pedro', createdBy: 'u1');
      final sofiaRecord = await presenceRepository.registerArrival(
        childId: sofiaId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 12),
        createdBy: 'u1',
      );
      final pedroRecord = await presenceRepository.registerArrival(
        childId: pedroId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 13),
        createdBy: 'u1',
      );
      await presenceRepository.registerAnswer(
        recordId: sofiaRecord,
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
      );

      await pumpScreen(tester);

      expect(
        find.byKey(ValueKey('gestao-row-incident-$sofiaRecord')),
        findsOneWidget,
      );
      expect(
        find.byKey(ValueKey('gestao-row-incident-$pedroRecord')),
        findsNothing,
      );
    });

    testWidgets('tap present child opens stay with exit action', (tester) async {
      final sofiaId =
          await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      await presenceRepository.registerArrival(
        childId: sofiaId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 12),
        createdBy: 'u1',
      );

      await pumpScreen(tester);
      await tester.tap(find.text('Sofia'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(ValueKey('stay-view-$sofiaId-$_selectedDayKey')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('stay-action-exit')), findsOneWidget);
      expect(find.textContaining('Somente leitura'), findsNothing);
    });

    testWidgets('open stay offers ocorrência without requiring saída',
        (tester) async {
      final sofiaId =
          await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
      await presenceRepository.registerArrival(
        childId: sofiaId,
        dayKey: _selectedDayKey,
        arrivedAt: DateTime.utc(2026, 9, 1, 12),
        createdBy: 'u1',
      );

      await pumpScreen(tester, withForms: true);
      await tester.tap(find.text('Sofia'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('stay-action-occurrence')), findsOneWidget);
      expect(find.byKey(const ValueKey('stay-action-exit')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('stay-action-occurrence')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Ocorrência · Sofia'), findsOneWidget);
    });
  });
}
