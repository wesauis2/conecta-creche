import 'package:conecta_creche/users/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserRole.canOperatePresence', () {
    test('is true for cuidador and above', () {
      expect(UserRole.cuidador.canOperatePresence, isTrue);
      expect(UserRole.gestao.canOperatePresence, isTrue);
      expect(UserRole.admin.canOperatePresence, isTrue);
    });

    test('is false below cuidador', () {
      expect(UserRole.convidado.canOperatePresence, isFalse);
      expect(UserRole.responsavel.canOperatePresence, isFalse);
    });
  });

  group('UserRole.canInactivateChild', () {
    test('is true for gestao and admin', () {
      expect(UserRole.gestao.canInactivateChild, isTrue);
      expect(UserRole.admin.canInactivateChild, isTrue);
    });

    test('is false below gestao', () {
      expect(UserRole.convidado.canInactivateChild, isFalse);
      expect(UserRole.responsavel.canInactivateChild, isFalse);
      expect(UserRole.cuidador.canInactivateChild, isFalse);
    });
  });

  group('UserRole.canConfigureForms', () {
    test('is true for gestao and admin', () {
      expect(UserRole.gestao.canConfigureForms, isTrue);
      expect(UserRole.admin.canConfigureForms, isTrue);
    });

    test('is false below gestao', () {
      expect(UserRole.convidado.canConfigureForms, isFalse);
      expect(UserRole.responsavel.canConfigureForms, isFalse);
      expect(UserRole.cuidador.canConfigureForms, isFalse);
    });
  });

  group('UserRole.canManageLevelsAndClasses', () {
    test('is true for gestao and admin', () {
      expect(UserRole.gestao.canManageLevelsAndClasses, isTrue);
      expect(UserRole.admin.canManageLevelsAndClasses, isTrue);
    });

    test('is false below gestao', () {
      expect(UserRole.convidado.canManageLevelsAndClasses, isFalse);
      expect(UserRole.responsavel.canManageLevelsAndClasses, isFalse);
      expect(UserRole.cuidador.canManageLevelsAndClasses, isFalse);
    });
  });

  group('UserRole.canPublishMural', () {
    test('is true for gestao and admin', () {
      expect(UserRole.gestao.canPublishMural, isTrue);
      expect(UserRole.admin.canPublishMural, isTrue);
    });

    test('is false below gestao', () {
      expect(UserRole.convidado.canPublishMural, isFalse);
      expect(UserRole.responsavel.canPublishMural, isFalse);
      expect(UserRole.cuidador.canPublishMural, isFalse);
    });
  });

  group('UserRole.canAdminPresence', () {
    test('is true only for admin', () {
      expect(UserRole.admin.canAdminPresence, isTrue);
    });

    test('is false for every other role', () {
      expect(UserRole.convidado.canAdminPresence, isFalse);
      expect(UserRole.responsavel.canAdminPresence, isFalse);
      expect(UserRole.cuidador.canAdminPresence, isFalse);
      expect(UserRole.gestao.canAdminPresence, isFalse);
    });
  });

  group('matchesManagedUserFilter', () {
    test('keeps the selected role for any viewer', () {
      expect(
        matchesManagedUserFilter(
          userRole: UserRole.responsavel,
          filter: UserRole.responsavel,
        ),
        isTrue,
      );
      expect(
        matchesManagedUserFilter(
          userRole: UserRole.cuidador,
          filter: UserRole.responsavel,
        ),
        isFalse,
      );
    });

    test('admins only match the Admin filter', () {
      expect(
        matchesManagedUserFilter(
          userRole: UserRole.admin,
          filter: UserRole.admin,
        ),
        isTrue,
      );
      expect(
        matchesManagedUserFilter(
          userRole: UserRole.admin,
          filter: UserRole.responsavel,
        ),
        isFalse,
      );
      expect(
        matchesManagedUserFilter(
          userRole: UserRole.admin,
          filter: UserRole.convidado,
        ),
        isFalse,
      );
    });
  });
}
