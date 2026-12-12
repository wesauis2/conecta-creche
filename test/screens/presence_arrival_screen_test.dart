import 'package:conecta_creche/presence/child_repository.dart';
import 'package:conecta_creche/presence/presence_repository.dart';
import 'package:conecta_creche/screens/presence_arrival_screen.dart';
import 'package:conecta_creche/users/user_profile.dart';
import 'package:conecta_creche/users/user_role.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _dayKey = '2026-09-01';

UserProfile _profile() => const UserProfile(
      uid: 'uid-gestao',
      role: UserRole.gestao,
      displayName: 'Gestão',
    );

void main() {
  late FakeFirebaseFirestore firestore;
  late ChildRepository childRepository;
  late PresenceRepository presenceRepository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    childRepository = ChildRepository(firestore: firestore);
    presenceRepository = PresenceRepository(firestore: firestore);
  });

  testWidgets('lists children and registers arrival only', (tester) async {
    final sofiaId =
        await childRepository.createChild(name: 'Sofia', createdBy: 'u1');
    await childRepository.createChild(name: 'Miguel', createdBy: 'u1');

    await tester.pumpWidget(
      MaterialApp(
        home: PresenceArrivalScreen(
          profile: _profile(),
          childRepository: childRepository,
          presenceRepository: presenceRepository,
          dayKey: _dayKey,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sofia'), findsOneWidget);
    expect(find.text('Miguel'), findsOneWidget);
    expect(find.text('Nova'), findsNothing);
    expect(find.text('Ocorrência'), findsNothing);

    await tester.tap(find.byKey(ValueKey('gestao-arrival-$sofiaId')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Registrar chegada'));
    await tester.pumpAndSettle();

    final records = await presenceRepository.listByDayKey(dayKey: _dayKey);
    expect(records, hasLength(1));
    expect(records.single.childId, sofiaId);
    expect(records.single.isOpen, isTrue);

    expect(find.text('Já presente neste dia'), findsOneWidget);
  });
}
