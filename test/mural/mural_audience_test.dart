import 'package:conecta_creche/mural/mural_audience.dart';
import 'package:conecta_creche/users/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('canViewMuralPost', () {
    test('empty classIds is visible to everyone', () {
      expect(
        canViewMuralPost(
          viewerRole: UserRole.responsavel,
          postClassIds: const [],
          viewerCaregiverClassIds: const {},
          viewerResponsibleChildClassIds: const {},
        ),
        isTrue,
      );
    });

    test('gestão and admin always see targeted posts', () {
      expect(
        canViewMuralPost(
          viewerRole: UserRole.gestao,
          postClassIds: const ['c1'],
          viewerCaregiverClassIds: const {},
          viewerResponsibleChildClassIds: const {},
        ),
        isTrue,
      );
      expect(
        canViewMuralPost(
          viewerRole: UserRole.admin,
          postClassIds: const ['c1'],
          viewerCaregiverClassIds: const {},
          viewerResponsibleChildClassIds: const {},
        ),
        isTrue,
      );
    });

    test('caregiver of a targeted class can view', () {
      expect(
        canViewMuralPost(
          viewerRole: UserRole.cuidador,
          postClassIds: const ['c1', 'c2'],
          viewerCaregiverClassIds: {'c2'},
          viewerResponsibleChildClassIds: const {},
        ),
        isTrue,
      );
    });

    test('responsible of a child in a targeted class can view', () {
      expect(
        canViewMuralPost(
          viewerRole: UserRole.responsavel,
          postClassIds: const ['c1'],
          viewerCaregiverClassIds: const {},
          viewerResponsibleChildClassIds: {'c1'},
        ),
        isTrue,
      );
    });

    test('outsider cannot view targeted post', () {
      expect(
        canViewMuralPost(
          viewerRole: UserRole.cuidador,
          postClassIds: const ['c1'],
          viewerCaregiverClassIds: {'c9'},
          viewerResponsibleChildClassIds: {'c8'},
        ),
        isFalse,
      );
    });
  });

  group('muralNotificationRecipientUids', () {
    test('empty classIds means broadcast (null)', () {
      expect(
        muralNotificationRecipientUids(
          postClassIds: const [],
          classes: const [],
          children: const [],
        ),
        isNull,
      );
    });

    test('collects caregivers and responsibles of targeted classes', () {
      final recipients = muralNotificationRecipientUids(
        postClassIds: const ['c1', 'c2'],
        classes: [
          (id: 'c1', caregiverUids: ['care-a'], active: true),
          (id: 'c2', caregiverUids: ['care-b'], active: true),
          (id: 'c3', caregiverUids: ['care-c'], active: true),
          (id: 'c1', caregiverUids: ['care-inactive'], active: false),
        ],
        children: [
          (
            classId: 'c1',
            responsibleUids: ['resp-a', 'resp-b'],
            active: true,
          ),
          (classId: 'c3', responsibleUids: ['resp-other'], active: true),
          (classId: 'c2', responsibleUids: ['resp-inactive'], active: false),
          (classId: null, responsibleUids: ['resp-none'], active: true),
        ],
      );

      expect(
        recipients,
        {'care-a', 'care-b', 'resp-a', 'resp-b'},
      );
    });
  });
}
