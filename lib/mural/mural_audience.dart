import '../users/user_role.dart';

/// Quem vê um post do mural / recebe notificação, a partir de valores.
///
/// - `postClassIds` vazio = todos.
/// - Gestão/admin sempre veem.
/// - Cuidadores das turmas alvo.
/// - Responsáveis de crianças nessas turmas.
bool canViewMuralPost({
  required UserRole viewerRole,
  required List<String> postClassIds,
  required Set<String> viewerCaregiverClassIds,
  required Set<String> viewerResponsibleChildClassIds,
}) {
  if (viewerRole.canPublishMural) {
    return true;
  }
  if (postClassIds.isEmpty) {
    return true;
  }
  for (final classId in postClassIds) {
    if (viewerCaregiverClassIds.contains(classId)) {
      return true;
    }
    if (viewerResponsibleChildClassIds.contains(classId)) {
      return true;
    }
  }
  return false;
}

/// UIDs alvo para notificação de um post com turmas.
///
/// Quando [postClassIds] está vazio, retorna `null` (broadcast).
/// Caso contrário: cuidadores das turmas + responsáveis das crianças nelas.
Set<String>? muralNotificationRecipientUids({
  required List<String> postClassIds,
  required Iterable<({String id, List<String> caregiverUids, bool active})>
      classes,
  required Iterable<({String? classId, List<String> responsibleUids, bool active})>
      children,
}) {
  if (postClassIds.isEmpty) {
    return null;
  }
  final target = postClassIds.toSet();
  final recipients = <String>{};

  for (final schoolClass in classes) {
    if (!schoolClass.active || !target.contains(schoolClass.id)) {
      continue;
    }
    recipients.addAll(schoolClass.caregiverUids);
  }

  for (final child in children) {
    if (!child.active) {
      continue;
    }
    final classId = child.classId;
    if (classId == null || !target.contains(classId)) {
      continue;
    }
    recipients.addAll(child.responsibleUids);
  }

  return recipients;
}
