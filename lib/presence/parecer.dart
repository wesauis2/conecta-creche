/// Chorou? Opções do parecer v1; padrão "não".
enum ParecerChorou { nao, umPouco, muito }

/// Rótulo pt-BR do grupo de botões para [ParecerChorou]. Ver CONTEXT.md "Parecer".
extension ParecerChorouLabel on ParecerChorou {
  String get label => switch (this) {
        ParecerChorou.nao => 'Não',
        ParecerChorou.umPouco => 'Um pouco',
        ParecerChorou.muito => 'Muito',
      };
}

/// Comportamento? Opções do parecer v1; padrão "tranquilo".
enum ParecerComportamento { tranquilo, agitado, precisouDeAtencao }

/// Rótulo pt-BR do grupo de botões para [ParecerComportamento].
extension ParecerComportamentoLabel on ParecerComportamento {
  String get label => switch (this) {
        ParecerComportamento.tranquilo => 'Tranquilo',
        ParecerComportamento.agitado => 'Agitado',
        ParecerComportamento.precisouDeAtencao => 'Precisou de atenção',
      };
}

/// Comeu? Opções do parecer v1; padrão "bem".
enum ParecerComeu { bem, parcial, pouco, nao }

/// Rótulo pt-BR do grupo de botões para [ParecerComeu].
extension ParecerComeuLabel on ParecerComeu {
  String get label => switch (this) {
        ParecerComeu.bem => 'Bem',
        ParecerComeu.parcial => 'Parcial',
        ParecerComeu.pouco => 'Pouco',
        ParecerComeu.nao => 'Não',
      };
}

/// Dormiu? Opções do parecer v1; padrão "cochilou".
enum ParecerDormiu { sim, cochilou, nao }

/// Rótulo pt-BR do grupo de botões para [ParecerDormiu].
extension ParecerDormiuLabel on ParecerDormiu {
  String get label => switch (this) {
        ParecerDormiu.sim => 'Sim',
        ParecerDormiu.cochilou => 'Cochilou',
        ParecerDormiu.nao => 'Não',
      };
}

/// Evacuações? Opções do parecer v1; padrão "normal".
enum ParecerEvacuacoes { normal, naoFez, atencao }

/// Rótulo pt-BR do grupo de botões para [ParecerEvacuacoes].
extension ParecerEvacuacoesLabel on ParecerEvacuacoes {
  String get label => switch (this) {
        ParecerEvacuacoes.normal => 'Normal',
        ParecerEvacuacoes.naoFez => 'Não fez',
        ParecerEvacuacoes.atencao => 'Atenção',
      };
}

/// Humor geral? Opções do parecer v1; padrão "contente".
enum ParecerHumor { contente, neutro, irritado }

/// Rótulo pt-BR do grupo de botões para [ParecerHumor].
extension ParecerHumorLabel on ParecerHumor {
  String get label => switch (this) {
        ParecerHumor.contente => 'Contente',
        ParecerHumor.neutro => 'Neutro',
        ParecerHumor.irritado => 'Irritado',
      };
}

/// Fixed quick-answer questionnaire filled at departure ("saída").
///
/// Each question is a closed set of button-group options (never a
/// dropdown), with the SPEC v1 default pre-selected. See CONTEXT.md
/// "Parecer" and SPEC.md "Further Notes".
class Parecer {
  const Parecer({
    this.chorou = ParecerChorou.nao,
    this.comportamento = ParecerComportamento.tranquilo,
    this.comeu = ParecerComeu.bem,
    this.dormiu = ParecerDormiu.cochilou,
    this.evacuacoes = ParecerEvacuacoes.normal,
    this.humor = ParecerHumor.contente,
  });

  final ParecerChorou chorou;
  final ParecerComportamento comportamento;
  final ParecerComeu comeu;
  final ParecerDormiu dormiu;
  final ParecerEvacuacoes evacuacoes;
  final ParecerHumor humor;

  Map<String, dynamic> toMap() => {
        'chorou': chorou.name,
        'comportamento': comportamento.name,
        'comeu': comeu.name,
        'dormiu': dormiu.name,
        'evacuacoes': evacuacoes.name,
        'humor': humor.name,
      };

  factory Parecer.fromMap(Map<String, dynamic> map) {
    return Parecer(
      chorou: _enumFromName(ParecerChorou.values, map['chorou'],
          ParecerChorou.nao),
      comportamento: _enumFromName(ParecerComportamento.values,
          map['comportamento'], ParecerComportamento.tranquilo),
      comeu:
          _enumFromName(ParecerComeu.values, map['comeu'], ParecerComeu.bem),
      dormiu: _enumFromName(
          ParecerDormiu.values, map['dormiu'], ParecerDormiu.cochilou),
      evacuacoes: _enumFromName(ParecerEvacuacoes.values, map['evacuacoes'],
          ParecerEvacuacoes.normal),
      humor: _enumFromName(
          ParecerHumor.values, map['humor'], ParecerHumor.contente),
    );
  }

  static T _enumFromName<T extends Enum>(
    List<T> values,
    Object? name,
    T fallback,
  ) {
    if (name is! String) {
      return fallback;
    }
    return values.firstWhere(
      (value) => value.name == name,
      orElse: () => fallback,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Parecer &&
      other.chorou == chorou &&
      other.comportamento == comportamento &&
      other.comeu == comeu &&
      other.dormiu == dormiu &&
      other.evacuacoes == evacuacoes &&
      other.humor == humor;

  @override
  int get hashCode =>
      Object.hash(chorou, comportamento, comeu, dormiu, evacuacoes, humor);

  @override
  String toString() => 'Parecer(${toMap()})';
}
