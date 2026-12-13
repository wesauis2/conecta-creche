import 'package:conecta_creche/presence/presence_child_scope.dart';
import 'package:conecta_creche/users/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isChildVisibleInPresence', () {
    test('gestão and admin see every child', () {
      expect(
        isChildVisibleInPresence(
          viewerRole: UserRole.gestao,
          viewerClassIds: {'c1'},
          childClassId: null,
        ),
        isTrue,
      );
      expect(
        isChildVisibleInPresence(
          viewerRole: UserRole.admin,
          viewerClassIds: const {},
          childClassId: 'other',
        ),
        isTrue,
      );
    });

    test('cuidador without classes sees every child', () {
      expect(
        isChildVisibleInPresence(
          viewerRole: UserRole.cuidador,
          viewerClassIds: const {},
          childClassId: null,
        ),
        isTrue,
      );
      expect(
        isChildVisibleInPresence(
          viewerRole: UserRole.cuidador,
          viewerClassIds: const {},
          childClassId: 'c1',
        ),
        isTrue,
      );
    });

    test('cuidador with classes sees only children in those classes', () {
      expect(
        isChildVisibleInPresence(
          viewerRole: UserRole.cuidador,
          viewerClassIds: {'c1', 'c2'},
          childClassId: 'c2',
        ),
        isTrue,
      );
      expect(
        isChildVisibleInPresence(
          viewerRole: UserRole.cuidador,
          viewerClassIds: {'c1'},
          childClassId: 'c9',
        ),
        isFalse,
      );
      expect(
        isChildVisibleInPresence(
          viewerRole: UserRole.cuidador,
          viewerClassIds: {'c1'},
          childClassId: null,
        ),
        isFalse,
      );
    });
  });

  group('classIdsForCaregiver', () {
    test('returns active classes that list the caregiver', () {
      final ids = classIdsForCaregiver(
        caregiverUid: 'u1',
        classes: [
          (id: 'a', caregiverUids: ['u1'], active: true),
          (id: 'b', caregiverUids: ['u2'], active: true),
          (id: 'c', caregiverUids: ['u1'], active: false),
          (id: 'd', caregiverUids: ['u1', 'u3'], active: true),
        ],
      );
      expect(ids, {'a', 'd'});
    });
  });
}
