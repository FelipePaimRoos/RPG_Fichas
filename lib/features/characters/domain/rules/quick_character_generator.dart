import 'dart:math';

import 'package:app_flutter/features/catalog/catalog.dart'
    show
        Ability,
        CatalogItem,
        CatalogModification,
        InventoryItem,
        Origin,
        Power,
        Profile,
        ProgressionRow,
        Protection,
        Ritual,
        Weapon;
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/domain/rules/skills.dart'
    show periciasBase;

/// Catálogos necessários à geração de uma ficha rápida.
class QuickCharacterCatalogs {
  /// Cria o conjunto de catálogos já carregados.
  const QuickCharacterCatalogs({
    required this.origens,
    required this.perfis,
    required this.progressao,
    required this.habilidades,
    required this.poderes,
    required this.rituais,
    required this.armas,
    required this.protecoes,
    required this.modificacoesArmas,
    required this.modificacoesProtecoes,
    required this.itens,
  });

  /// Origens disponíveis.
  final List<Origin> origens;

  /// Perfis disponíveis.
  final List<Profile> perfis;

  /// Progressão de níveis.
  final List<ProgressionRow> progressao;

  /// Habilidades disponíveis.
  final List<Ability> habilidades;

  /// Poderes paranormais disponíveis.
  final List<Power> poderes;

  /// Rituais disponíveis.
  final List<Ritual> rituais;

  /// Armas disponíveis.
  final List<Weapon> armas;

  /// Proteções disponíveis.
  final List<Protection> protecoes;

  /// Modificações de armas disponíveis.
  final List<CatalogModification> modificacoesArmas;

  /// Modificações de proteções disponíveis.
  final List<CatalogModification> modificacoesProtecoes;

  /// Itens de inventário disponíveis.
  final List<CatalogItem> itens;
}

/// Erro explícito ao gerar uma ficha rápida a partir de catálogos incompletos.
class QuickCharacterGenerationException implements Exception {
  /// Cria o erro.
  const QuickCharacterGenerationException(this.message);

  /// Descrição para a interface.
  final String message;

  @override
  String toString() => message;
}

/// Gera uma ficha aleatória respeitando progressão e pré-requisitos do jogo.
class QuickCharacterGenerator {
  /// Permite injetar um gerador aleatório determinístico nos testes.
  QuickCharacterGenerator({Random? random}) : _random = random ?? Random();

  static const _elementos = ['sangue', 'morte', 'energia', 'conhecimento'];
  static const _nomesAtributos = [
    'forca',
    'agilidade',
    'intelecto',
    'presenca',
    'vigor',
  ];

  final Random _random;

  /// Cria a ficha do nível informado.
  Character generate({
    required String id,
    required int nivel,
    required QuickCharacterCatalogs catalogos,
  }) {
    if (nivel < 1 || nivel > 20) {
      throw const QuickCharacterGenerationException(
        'O nível deve ser um inteiro entre 1 e 20.',
      );
    }
    if (catalogos.origens.isEmpty || catalogos.perfis.isEmpty) {
      throw const QuickCharacterGenerationException(
        'Não há origens ou perfis disponíveis para gerar a ficha.',
      );
    }

    final progressao = catalogos.progressao
        .where((row) => row.nivel <= nivel)
        .toList();
    final aumentosAtributo = progressao
        .where((row) => row.categoria == 'Atributo')
        .length;
    final pontosAtributo = 4 + aumentosAtributo;
    final limiteAtributo = 3 + aumentosAtributo;
    final valoresAtributos = {for (final nome in _nomesAtributos) nome: 1};
    for (var ponto = 0; ponto < pontosAtributo; ponto++) {
      final elegiveis = _nomesAtributos
          .where((nome) => valoresAtributos[nome]! < limiteAtributo)
          .toList();
      if (elegiveis.isEmpty) {
        throw const QuickCharacterGenerationException(
          'Não há espaço para distribuir todos os pontos de atributo deste nível.',
        );
      }
      final atributo = _pick(elegiveis)!;
      valoresAtributos[atributo] = valoresAtributos[atributo]! + 1;
    }

    final origem = _pick(catalogos.origens)!;
    final perfil = _pick(catalogos.perfis)!;
    final nomesPericias = periciasBase.map((item) => item.nome).toSet();
    final periciasOrigem = origem.periciasTreinadas
        .where(nomesPericias.contains)
        .toSet();
    if (origem.periciasTreinadas.any(
      (nome) => _normalizar(nome).contains('escolha'),
    )) {
      periciasOrigem.addAll(
        _pickMany(
          periciasBase
              .map((item) => item.nome)
              .where((nome) => !periciasOrigem.contains(nome))
              .toList(),
          2,
        ),
      );
    }

    final limitePericias = min(
      periciasBase.length,
      3 + valoresAtributos['intelecto']! + periciasOrigem.length,
    );
    final periciasSelecionadas = {...periciasOrigem};
    periciasSelecionadas.addAll(
      _pickMany(
        periciasBase
            .map((item) => item.nome)
            .where((nome) => !periciasSelecionadas.contains(nome))
            .toList(),
        max(0, limitePericias - periciasSelecionadas.length),
      ),
    );
    final treinamento = {
      for (final nome in periciasSelecionadas) nome: 'Treinado',
    };
    if (nivel >= 7 && periciasSelecionadas.isNotEmpty) {
      treinamento[_pick(periciasSelecionadas.toList())!] = 'Veterano';
    }
    final nivelExpert = _nivelExpert(catalogos.progressao);
    if (nivel >= nivelExpert) {
      final candidatas = periciasSelecionadas
          .where((nome) => treinamento[nome] != 'Veterano')
          .toList();
      if (candidatas.isNotEmpty) {
        treinamento[_pick(candidatas)!] = 'Expert';
      }
    }

    final atributos = [
      for (final nome in _nomesAtributos)
        AttributeValue(
          nome: nome,
          valor: valoresAtributos[nome]!,
          debilitado: false,
        ),
    ];
    final pericias = [
      for (final pericia in periciasBase)
        SkillState(
          nome: pericia.nome,
          treinamento: treinamento[pericia.nome] ?? 'Destreinado',
          automaticoOrigem: origem.periciasTreinadas.contains(pericia.nome),
        ),
    ];
    final vigor = valoresAtributos['vigor']!;
    final presenca = valoresAtributos['presenca']!;
    final agilidade = valoresAtributos['agilidade']!;
    final character = Character(
      id: id,
      nivel: nivel,
      origem: origem.nome,
      perfil: perfil.nome,
      vidaAtual: 10 + vigor * nivel,
      vidaMax: 10 + vigor * nivel,
      sanidadeAtual: 10 + presenca * nivel,
      sanidadeMax: 10 + presenca * nivel,
      defesaAtual: 5 + agilidade,
      cargaMaxima: valoresAtributos['forca']! * 5,
      atributos: atributos,
      pericias: pericias,
    );

    final habilidadesAutomaticas = [
      Ability(
        nome: perfil.nome,
        classificacao: 'Habilidade de Perfil (${perfil.nome})',
        efeito: perfil.efeito,
        automatico: true,
      ),
      if (origem.habilidadeNome.isNotEmpty)
        Ability(
          nome: origem.habilidadeNome,
          classificacao: 'Habilidade de Origem (${origem.nome})',
          efeito: origem.habilidadeDescricao,
          automatico: true,
        ),
    ];
    character.habilidades = habilidadesAutomaticas;

    _adicionarRitual(character, origem, catalogos);
    final vagasHabilidadeRestantes = _adicionarPoderes(
      character,
      progressao,
      catalogos,
    );
    _adicionarHabilidades(
      character,
      habilidadesAutomaticas,
      vagasHabilidadeRestantes,
      catalogos.habilidades,
    );
    _adicionarEquipamento(character, catalogos);
    return character;
  }

  void _adicionarRitual(
    Character character,
    Origin origem,
    QuickCharacterCatalogs catalogos,
  ) {
    final ocultismoIndex = character.pericias.indexWhere(
      (item) => item.nome == 'Ocultismo',
    );
    final ocultismo = ocultismoIndex < 0
        ? null
        : character.pericias[ocultismoIndex];
    final limite = switch (_normalizar(ocultismo?.treinamento ?? '')) {
      'treinado' => 1,
      'veterano' => 2,
      'expert' => 3,
      _ => 0,
    };
    if (limite == 0) return;

    final candidatos = catalogos.rituais.where((ritual) {
      final circulo = _circulo(ritual.classificacao);
      return circulo > 0 &&
          circulo <= limite &&
          (origem.nome != 'Cultista Arrependido' || circulo == 1);
    }).toList();
    final ritual = _pick(candidatos);
    if (ritual == null) return;
    final elementos = _elementos
        .where((elemento) => _normalizar(ritual.elemento).contains(elemento))
        .toList();
    character.rituais = [
      Ritual(
        nome: ritual.nome,
        classificacao: ritual.classificacao,
        custo: ritual.custo,
        alcance: ritual.alcance,
        execucao: ritual.execucao,
        elemento: _pick(elementos) ?? _normalizar(ritual.elemento),
        efeito: ritual.efeito,
      ),
    ];
  }

  List<ProgressionRow> _adicionarPoderes(
    Character character,
    List<ProgressionRow> progressao,
    QuickCharacterCatalogs catalogos,
  ) {
    final vagas = progressao
        .where((row) => row.categoria == 'Habilidade')
        .toList();
    final limite = min(vagas.length, max(0, character.sanidadeMax - 1));
    final sorteadas = _pickMany(vagas, _random.nextInt(limite + 1));
    for (final _ in sorteadas) {
      final candidatos = <({Power poder, String elemento})>[];
      for (final poder in catalogos.poderes) {
        final elementos = _normalizar(poder.elemento).startsWith('variavel')
            ? _elementos
            : [_normalizar(poder.elemento)];
        for (final elemento in elementos) {
          if (elemento.isEmpty ||
              _poderJaAdquirido(poder, elemento, character.poderes) ||
              !_requisitoAtendido(poder.prereq, character, elemento)) {
            continue;
          }
          candidatos.add((poder: poder, elemento: elemento));
        }
      }
      final escolha = _pick(candidatos);
      if (escolha == null) break;
      final poder = escolha.poder;
      character.poderes.add(
        Power(
          nome: poder.nome,
          elemento: escolha.elemento,
          prereq: poder.prereq,
          custo: poder.custo,
          alcance: poder.alcance,
          efeito: poder.efeito,
          afinidade: poder.afinidade,
        ),
      );
    }

    character.exposicaoParanormal = 5 + character.poderes.length * 5;
    if (character.exposicaoParanormal >= 50) {
      character.afinidadeElemento = _pick(_elementos)!;
    }
    character.sanidadeAtual = character.sanidadeMax - character.poderes.length;
    final utilizadas = sorteadas.take(character.poderes.length).toSet();
    return vagas.where((vaga) => !utilizadas.contains(vaga)).toList()
      ..sort((a, b) => a.nivel.compareTo(b.nivel));
  }

  void _adicionarHabilidades(
    Character character,
    List<Ability> automaticas,
    List<ProgressionRow> vagas,
    List<Ability> catalogo,
  ) {
    final nomes = automaticas.map((item) => _normalizar(item.nome)).toSet();
    for (final vaga in vagas) {
      final tier = _normalizar(vaga.tier ?? 'Tier I');
      final candidatas = catalogo.where((habilidade) {
        return _normalizar(habilidade.classificacao) == tier &&
            !nomes.contains(_normalizar(habilidade.nome)) &&
            _requisitoAtendido(habilidade.prereq, character);
      }).toList();
      final habilidade = _pick(candidatas);
      if (habilidade == null) continue;
      character.habilidades.add(
        Ability(
          nome: habilidade.nome,
          classificacao: habilidade.classificacao,
          prereq: habilidade.prereq,
          custo: habilidade.custo,
          alcance: habilidade.alcance,
          efeito: habilidade.efeito,
        ),
      );
      nomes.add(_normalizar(habilidade.nome));
    }
  }

  void _adicionarEquipamento(
    Character character,
    QuickCharacterCatalogs catalogos,
  ) {
    var cargaUsada = 0.0;
    final arma = _pick(
      catalogos.armas.where((item) {
        return item.espaco <= character.cargaMaxima &&
            _armaPodeSerUsada(item, character);
      }).toList(),
    );
    if (arma != null) {
      var armaFicha = arma.copyWith();
      if (_armaPodeSerModificada(arma, character)) {
        armaFicha = _aplicarModificacoesArma(
          armaFicha,
          catalogos.modificacoesArmas,
          cargaUsada,
          character.cargaMaxima,
        );
      }
      character.armas.add(armaFicha);
      cargaUsada += armaFicha.espaco;
    }

    if (_random.nextBool()) {
      final protecao = _pick(
        catalogos.protecoes.where((item) {
          return item.espaco <= character.cargaMaxima - cargaUsada &&
              _protecaoPodeSerUsada(item, character);
        }).toList(),
      );
      if (protecao != null) {
        var protecaoFicha = protecao.copyWith();
        if (_grauPericia(character, 'Fortitude') >= 1) {
          protecaoFicha = _aplicarModificacoesProtecao(
            protecaoFicha,
            catalogos.modificacoesProtecoes,
            cargaUsada,
            character.cargaMaxima,
          );
        }
        var bonus = RegExp(r'-?\d+')
            .allMatches(protecao.bonusDefesa)
            .map((match) => int.parse(match.group(0)!))
            .fold(0, (total, value) => total + value);
        if (protecaoFicha.modificacoes.any(
          (nome) => _normalizar(nome) == 'reforcada',
        )) {
          bonus += 1;
          protecaoFicha = protecaoFicha.copyWith(
            bonusDefesa: _formatBonus(bonus),
          );
        }
        if (protecaoFicha.modificacoes.any(
          (nome) => _normalizar(nome) == 'blindada',
        )) {
          protecaoFicha = protecaoFicha.copyWith(
            resistenciaDano: protecaoFicha.resistenciaDano.replaceFirst(
              RegExp(r'\bRD\s*\d+', caseSensitive: false),
              'RD 5',
            ),
          );
        }
        character.protecoes.add(protecaoFicha);
        cargaUsada += protecaoFicha.espaco;
        character.bonusProtecoes += bonus;
      }
    }
    character.defesaAtual =
        5 + _atributo(character, 'agilidade') + character.bonusProtecoes;

    final opcoesItens = catalogos.itens
        .where((item) => item.espaco <= character.cargaMaxima)
        .toList();
    final espacoRestante = max(
      0,
      character.cargaMaxima - cargaUsada,
    ).toDouble();
    final limiteItens = min(4, espacoRestante.floor());
    final quantidade = espacoRestante > 0
        ? 1 + _random.nextInt(max(1, limiteItens))
        : 0;
    for (final item in _shuffled(opcoesItens)) {
      if (character.inventario.length >= quantidade) break;
      if (item.espaco <= character.cargaMaxima - cargaUsada) {
        character.inventario.add(
          InventoryItem(
            nome: item.nome,
            espaco: item.espaco,
            descricao: item.descricao,
          ),
        );
        cargaUsada += item.espaco;
      }
    }
  }

  bool _requisitoAtendido(
    String requisito,
    Character character, [
    String elementoPoder = '',
  ]) {
    final texto = _normalizar(requisito);
    if (texto.isEmpty || texto == 'nenhum') return true;
    final nex = RegExp(r'\bnex\s*(\d+)\s*%?').firstMatch(texto);
    if (nex != null &&
        character.exposicaoParanormal < (int.tryParse(nex.group(1)!) ?? 0)) {
      return false;
    }
    final semNex = texto.replaceAll(RegExp(r'\bnex\s*\d+\s*%?'), ' ');
    final grupos = semNex
        .split(RegExp(r'[,;]|\s+e\s+'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty);
    return grupos.every((grupo) {
      return grupo
          .split(RegExp(r'\s+ou\s+'))
          .any(
            (alternativa) =>
                _termoAtendido(alternativa.trim(), character, elementoPoder),
          );
    });
  }

  bool _termoAtendido(String termo, Character character, String elementoPoder) {
    final atributos = {
      for (final item in character.atributos)
        _normalizar(item.nome): item.valor,
    };
    final pericias = {
      for (final item in character.pericias)
        _normalizar(item.nome): item.treinamento,
    };
    final habilidades = {
      for (final item in character.habilidades) _normalizar(item.nome),
    };
    final poderes = {
      for (final item in character.poderes) _normalizar(item.nome),
    };

    final atributo = RegExp(
      r'^(forca|agilidade|intelecto|presenca|vigor|percepcao)\s*(\d+)$',
    ).firstMatch(termo);
    if (atributo != null) {
      final nome = atributo.group(1)!;
      final valor = int.tryParse(atributo.group(2)!) ?? 0;
      if (nome == 'percepcao') {
        return _rank(pericias['percepcao']) >= valor;
      }
      return (atributos[nome] ?? 0) >= valor;
    }

    final requisitoPoder = RegExp(
      r'^(sangue|morte|energia|conhecimento|elemento)\s*(\d+)$',
    ).firstMatch(termo);
    if (requisitoPoder != null) {
      final elemento = requisitoPoder.group(1) == 'elemento'
          ? elementoPoder
          : requisitoPoder.group(1)!;
      final adquiridos = character.poderes
          .where(
            (item) =>
                elemento.isEmpty || _normalizar(item.elemento) == elemento,
          )
          .length;
      return adquiridos >= (int.tryParse(requisitoPoder.group(2)!) ?? 1) - 1;
    }

    if (termo.contains('afinidade')) {
      if (character.afinidadeElemento.isEmpty) return false;
      final elemento = _elementoNoTexto(termo);
      return elemento == null ||
          _normalizar(character.afinidadeElemento) == elemento;
    }
    if (termo.contains('especializada em instrumentos')) return false;

    if (RegExp(r'\britua(?:l|is)\b').hasMatch(termo)) {
      final elemento = _elementoNoTexto(termo);
      final circulo = RegExp(r'(\d+)\s*(?:º|°)?\s*circulo')
          .firstMatch(termo)
          ?.group(1);
      return character.rituais.any((ritual) {
        final circuloAtual = _circulo(ritual.classificacao);
        return (elemento == null ||
                _normalizar(ritual.elemento).contains(elemento)) &&
            (circulo == null || circuloAtual == (int.tryParse(circulo) ?? 0));
      });
    }
    if (termo.startsWith('habilidade ')) {
      return habilidades.contains(termo.substring('habilidade '.length).trim());
    }
    if (termo.startsWith('poder ')) {
      return poderes.contains(termo.substring('poder '.length).trim());
    }
    if (termo.contains('especialista em elemento')) {
      return elementoPoder.isNotEmpty &&
          character.poderes.any(
            (item) => _normalizar(item.elemento) == elementoPoder,
          );
    }

    final treinamento = RegExp(
      r'^(treinamento|expert|veterano|treinado)\s+(?:(?:em|na|no|de)\s+)?(?:pericia\s+)?(.+)$',
    ).firstMatch(termo);
    var nomePericia = _normalizar(treinamento?.group(2) ?? termo)
        .replaceFirst(RegExp(r'\s*\(.*\)\s*$'), '');
    if (nomePericia == 'investigacao' || nomePericia == 'investigar') {
      nomePericia = 'procurar';
    }
    final treinamentoAtual = pericias[nomePericia];
    if (treinamentoAtual != null) {
      final requerido = treinamento?.group(1) == 'treinamento'
          ? 'treinado'
          : treinamento?.group(1) ?? 'treinado';
      return _rank(treinamentoAtual) >= _rank(requerido);
    }
    return habilidades.contains(termo) || poderes.contains(termo);
  }

  bool _poderJaAdquirido(Power poder, String elemento, List<Power> poderes) {
    final existentes = poderes
        .where((item) => _normalizar(item.nome) == _normalizar(poder.nome))
        .toList();
    if (existentes.isEmpty) return false;
    if (!RegExp(
      'pode ser escolhido m[uú]ltiplas vezes',
      caseSensitive: false,
    ).hasMatch(poder.efeito)) {
      return true;
    }
    return RegExp(
          'desde que para elementos diferentes',
          caseSensitive: false,
        ).hasMatch(poder.efeito) &&
        existentes.any((item) => _normalizar(item.elemento) == elemento);
  }

  bool _armaPodeSerUsada(Weapon arma, Character character) {
    final proficiencia = _normalizar(arma.proficiencia);
    final grau = _grauPericia(character, _periciaDaArma(arma));
    if (proficiencia == 'simples') return true;
    if (proficiencia == 'tatica') return grau >= 2;
    if (proficiencia == 'pesada') return grau >= 3;
    return false;
  }

  bool _armaPodeSerModificada(Weapon arma, Character character) {
    final proficiencia = _normalizar(arma.proficiencia);
    final grau = _grauPericia(character, _periciaDaArma(arma));
    if (proficiencia == 'simples') return grau >= 1;
    if (proficiencia == 'tatica' || proficiencia == 'pesada') return grau >= 3;
    return false;
  }

  String _periciaDaArma(Weapon arma) {
    final alcance = _normalizar(arma.alcance);
    final tipo = _normalizar(arma.tipo);
    if (alcance.contains('pessoal')) return 'Luta';
    if (alcance.isNotEmpty ||
        tipo.contains('fogo') ||
        tipo.contains('disparo') ||
        tipo.contains('arremesso')) {
      return 'Pontaria';
    }
    return 'Luta';
  }

  Weapon _aplicarModificacoesArma(
    Weapon arma,
    List<CatalogModification> catalogo,
    double cargaUsada,
    int cargaMaxima,
  ) {
    final quantidade = _random.nextInt(3);
    if (quantidade == 0) return arma;
    var espaco = arma.espaco;
    final aplicadas = <String>[];
    for (final modificacao in _shuffled(
      catalogo
          .where((item) => _modificacaoCompativelComArma(arma, item))
          .toList(),
    )) {
      if (aplicadas.length >= quantidade) break;
      final nome = _normalizar(modificacao.nome);
      final atuais = aplicadas.map(_normalizar).toSet();
      if (atuais.contains(nome) ||
          (nome == 'discreta' && atuais.contains('reforcada')) ||
          (nome == 'reforcada' && atuais.contains('discreta'))) {
        continue;
      }
      final novoEspaco = nome == 'discreta'
          ? max(0.5, espaco - 1).toDouble()
          : espaco;
      if (cargaUsada + novoEspaco > cargaMaxima) continue;
      aplicadas.add(modificacao.nome);
      espaco = novoEspaco;
    }
    return arma.copyWith(espaco: espaco, modificacoes: aplicadas);
  }

  bool _modificacaoCompativelComArma(
    Weapon arma,
    CatalogModification modificacao,
  ) {
    final requisito = _normalizar(
      modificacao.tipoArma.isNotEmpty
          ? modificacao.tipoArma
          : modificacao.aplicacao,
    );
    final tipo = _normalizar(arma.tipo);
    final nome = _normalizar(arma.nome);
    final corpoACorpo = tipo.contains('corpo a corpo');
    final arremesso =
        tipo.contains('arremesso') ||
        _normalizar(arma.alcance).contains('arremesso');
    final fogo = tipo.contains('fogo');
    final disparo = tipo.contains('disparo');
    if (requisito.isEmpty || requisito.contains('fusao de duas armas')) {
      return false;
    }
    if (requisito.contains('armas com encaixe')) {
      return false;
    }
    if (requisito == 'armas') return true;
    if (requisito.contains('armas de fogo automaticas')) {
      return [
        'fuzil de assalto',
        'submetralhadora',
        'metralhadora',
      ].any(nome.contains);
    }
    if (requisito.contains('armas de fogo nao automaticas')) {
      return fogo &&
          ['pistola', 'revolver', 'fuzil de precisao'].any(nome.contains);
    }
    if (requisito.contains('balas curtas') ||
        requisito.contains('balas longas')) {
      return fogo &&
          ![
            'espingarda',
            'bazuca',
            'lanca-chamas',
            'lancador de granadas',
            'lanca-nitrogenio',
          ].any(nome.contains);
    }
    if (requisito.contains('qualquer arma')) return true;
    if (requisito.contains('bestas e balestras')) {
      return fogo || nome.contains('besta') || nome.contains('balestra');
    }
    if (requisito.contains('armas de fogo e de disparo')) {
      return fogo || disparo;
    }
    if (requisito.contains('armas de fogo')) return fogo;
    if (requisito.contains('armas corpo a corpo apenas')) {
      final empunhadura = _normalizar(arma.empunhadura);
      return corpoACorpo &&
          (empunhadura.contains('leve') || empunhadura.contains('uma mao')) &&
          ['simples', 'tatica'].contains(_normalizar(arma.proficiencia));
    }
    if (requisito.contains('armas corpo a corpo e de arremesso')) {
      return corpoACorpo || arremesso;
    }
    if (requisito.contains('armas corpo a corpo')) return corpoACorpo;
    return false;
  }

  bool _protecaoPodeSerUsada(Protection protecao, Character character) {
    final categoria = _categoriaProtecao(protecao);
    return categoria == 'leve' ||
        categoria == 'escudo' ||
        (categoria == 'pesada' && _grauPericia(character, 'Fortitude') >= 2);
  }

  String _categoriaProtecao(Protection protecao) {
    final nome = _normalizar(protecao.nome);
    if (nome.contains('escudo')) return 'escudo';
    if (nome.contains('pesada')) return 'pesada';
    if (nome.contains('leve')) return 'leve';
    return '';
  }

  Protection _aplicarModificacoesProtecao(
    Protection protecao,
    List<CatalogModification> catalogo,
    double cargaUsada,
    int cargaMaxima,
  ) {
    final quantidade = _random.nextInt(3);
    if (quantidade == 0) return protecao;
    final categoria = _categoriaProtecao(protecao);
    var espaco = protecao.espaco;
    final aplicadas = <String>[];
    for (final modificacao in _shuffled(
      catalogo.where((item) {
        final aplicacao = _normalizar(item.aplicacao);
        if (aplicacao == 'protecoes') return true;
        if (categoria == 'leve') {
          return aplicacao.contains('leves');
        }
        if (categoria == 'pesada' || categoria == 'escudo') {
          return aplicacao.contains('pesadas') || aplicacao.contains('escudos');
        }
        return false;
      }).toList(),
    )) {
      if (aplicadas.length >= quantidade) break;
      final nome = _normalizar(modificacao.nome);
      final atuais = aplicadas.map(_normalizar).toSet();
      if (atuais.contains(nome) ||
          (nome == 'discreta' && atuais.contains('reforcada')) ||
          (nome == 'reforcada' && atuais.contains('discreta'))) {
        continue;
      }
      final novoEspaco = switch (nome) {
        'discreta' => max(categoria == 'leve' ? 1 : 0, espaco - 1).toDouble(),
        'reforcada' || 'blindada' => espaco + 1,
        _ => espaco,
      };
      if (cargaUsada + novoEspaco > cargaMaxima) continue;
      aplicadas.add(modificacao.nome);
      espaco = novoEspaco;
    }
    return protecao.copyWith(espaco: espaco, modificacoes: aplicadas);
  }

  int _grauPericia(Character character, String nome) {
    final index = character.pericias.indexWhere(
      (item) => _normalizar(item.nome) == _normalizar(nome),
    );
    final pericia = index < 0 ? null : character.pericias[index];
    return _rank(pericia?.treinamento);
  }

  int _atributo(Character character, String nome) {
    final index = character.atributos.indexWhere((item) => item.nome == nome);
    return index < 0 ? 1 : character.atributos[index].valor;
  }

  int _rank(String? treinamento) => switch (_normalizar(treinamento ?? '')) {
    'treinado' => 1,
    'veterano' => 2,
    'expert' => 3,
    _ => 0,
  };

  int _nivelExpert(List<ProgressionRow> progressao) {
    for (final row in progressao) {
      if (row.categoria == 'Perícia & Proficiência' &&
          _normalizar(row.recurso).contains('expert')) {
        return row.nivel;
      }
    }
    return 13;
  }

  String? _elementoNoTexto(String texto) {
    for (final elemento in _elementos) {
      if (texto.contains(elemento)) return elemento;
    }
    return null;
  }

  int _circulo(String texto) =>
      int.tryParse(RegExp(r'\d+').firstMatch(texto)?.group(0) ?? '') ?? 0;

  String _formatBonus(int bonus) => bonus >= 0 ? '+$bonus' : '$bonus';

  T? _pick<T>(List<T> items) =>
      items.isEmpty ? null : items[_random.nextInt(items.length)];

  List<T> _pickMany<T>(List<T> items, int quantidade) =>
      _shuffled(items).take(quantidade).toList();

  List<T> _shuffled<T>(List<T> items) => items.toList()..shuffle(_random);

  String _normalizar(String texto) => texto
      .toLowerCase()
      .replaceAll(RegExp('[áàâãä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .replaceAll('ç', 'c')
      .replaceAll(RegExp('[().]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
