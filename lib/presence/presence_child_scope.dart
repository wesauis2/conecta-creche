import '../users/user_role.dart';

/// Quais crianças o viewer vê na presença, a partir de valores já carregados.
///
/// - Gestão/admin: todas.
/// - Cuidador sem turma: todas (inclui criança sem turma).
/// - Cuidador com turma(s): união das crianças dessas turmas.
bool isChildVisibleInPresence({
  required UserRole viewerRole,
  required Set<String> viewerClassIds,
  required String? childClassId,
}) {
  if (viewerRole.canInactivateChild) {
    return true;
  }
  if (viewerClassIds.isEmpty) {
    return true;
  }
  if (childClassId == null || childClassId.isEmpty) {
    return false;
  }
  return viewerClassIds.contains(childClassId);
}

/// Turmas ativas em que [caregiverUid] está em `caregiverUids`.
Set<String> classIdsForCaregiver({
  required String caregiverUid,
  required Iterable<({String id, List<String> caregiverUids, bool active})>
      classes,
}) {
  return {
    for (final schoolClass in classes)
      if (schoolClass.active &&
          schoolClass.caregiverUids.contains(caregiverUid))
        schoolClass.id,
  };
}
