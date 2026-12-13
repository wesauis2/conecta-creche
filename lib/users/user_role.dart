enum UserRole {
  admin,
  gestao,
  cuidador,
  responsavel,
  convidado;

  static UserRole fromFirestore(String? value) {
    return UserRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => UserRole.convidado,
    );
  }

  /// Maior valor = mais privilégio (checagens de escalação de papel).
  int get rank => switch (this) {
        UserRole.admin => 4,
        UserRole.gestao => 3,
        UserRole.cuidador => 2,
        UserRole.responsavel => 1,
        UserRole.convidado => 0,
      };

  bool get canManageUsers => rank >= UserRole.gestao.rank;

  /// Cuidador+ opera presença no dia (catálogo, chegada/saída, parecer). Ver CONTEXT.md
  /// "Cuidador+".
  bool get canOperatePresence => rank >= UserRole.cuidador.rank;

  /// Gestão+ inativa criança no catálogo. Ver CONTEXT.md "Inativação de criança".
  bool get canInactivateChild => rank >= UserRole.gestao.rank;

  /// Gestão+ configura o template compartilhado `form_questions`. Ver CONTEXT.md
  /// "Formulário configurável".
  bool get canConfigureForms => rank >= UserRole.gestao.rank;

  /// Gestão+ cadastra níveis e turmas e vincula crianças. Ver CONTEXT.md
  /// "Nível" e "Turma".
  bool get canManageLevelsAndClasses => rank >= UserRole.gestao.rank;

  /// Gestão+ cria/edita publicações oficiais do mural. Ver CONTEXT.md "Mural".
  bool get canPublishMural => rank >= UserRole.gestao.rank;

  /// Só admin altera chegada/saída após criação ou apaga registro. Ver CONTEXT.md
  /// "Chegada" e "Saída".
  bool get canAdminPresence => rank >= UserRole.admin.rank;

  bool canAssign(UserRole target) => target.rank <= rank;

  bool canManage(UserRole other) => other.rank <= rank;

  String get label => switch (this) {
        UserRole.admin => 'Admin',
        UserRole.gestao => 'Gestão',
        UserRole.cuidador => 'Cuidador',
        UserRole.responsavel => 'Responsável',
        UserRole.convidado => 'Convidado',
      };

  /// Chip / filter label (gestão shown as "Gestor").
  String get filterLabel => switch (this) {
        UserRole.gestao => 'Gestor',
        _ => label,
      };

  /// Papéis que o admin pode assumir em memória no Menu (debug / preview).
  static const previewRoles = <UserRole>[
    UserRole.responsavel,
    UserRole.cuidador,
    UserRole.gestao,
    UserRole.admin,
  ];
}

/// Filtro de listagens de usuários: o papel pedido, e - se quem vê é admin -
/// também os admins (para o próprio admin aparecer no resultado).
bool matchesManagedUserFilter({
  required UserRole userRole,
  required UserRole filter,
  required UserRole viewerRole,
}) {
  if (userRole == filter) {
    return true;
  }
  return viewerRole == UserRole.admin && userRole == UserRole.admin;
}
