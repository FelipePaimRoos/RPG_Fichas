import 'package:app_flutter/features/catalog/catalog.dart' show ProgressionRow;

import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/domain/derived_stats.dart';
import 'package:app_flutter/features/characters/domain/rules/progression.dart';
import 'package:app_flutter/shared/domain/dice.dart';

/// Calcula todos os valores derivados de uma ficha — réplica exata de
/// `atualizarCalculos`, `atualizarDeslocamentoBase` e `calcularCarga` do web.
DerivedStats computeDerived(
  Character character,
  List<ProgressionRow> progressao,
) {
  int atributo(String nome) => character.atributos
      .firstWhere(
        (a) => a.nome == nome,
        orElse: () =>
            const AttributeValue(nome: '', valor: 1, debilitado: false),
      )
      .valor;
  final agilidade = atributo('agilidade');
  final presenca = atributo('presenca');
  final vigor = atributo('vigor');
  final debForca = character.atributos
      .firstWhere((a) => a.nome == 'forca')
      .debilitado;
  final debAgilidade = character.atributos
      .firstWhere((a) => a.nome == 'agilidade')
      .debilitado;

  final cargaAtual = calculateCurrentLoad(character);
  final cargaMaxima = character.cargaMaxima;
  final cargaMaxEfetiva = debForca ? (cargaMaxima / 2).floor() : cargaMaxima;

  // Médias dos dados de Fortitude e Reflexos.
  int mediaDe(String nomePericia) {
    final index = character.pericias.indexWhere((p) => p.nome == nomePericia);
    if (index < 0) {
      return Dice.averageRoll(4);
    }
    final state = character.pericias[index];
    final faces = Dice.facesForTraining(state.treinamento);
    return Dice.averageRoll(faces) + state.bonus;
  }

  final bloqueio = character.bloqueioManual ?? mediaDe('Fortitude');
  final esquiva =
      character.esquivaManual ?? character.defesaAtual + mediaDe('Reflexos');

  // Deslocamento: penalidade de carga em pares de excesso.
  final baseM = character.deslocamentoBase;
  final baseQ = (baseM / 1.5).floor();
  final excesso = cargaAtual - cargaMaxEfetiva;
  var penalidadeM = 0;
  var penalidadeQ = 0;
  if (excesso > 0) {
    final paresExtras = (excesso / 2).floor();
    penalidadeM = paresExtras * 3;
    penalidadeQ = paresExtras * 2;
  }
  var efetivoM = (baseM - penalidadeM).clamp(0, baseM);
  var efetivoQ = (baseQ - penalidadeQ).clamp(0, baseQ);
  if (debAgilidade) {
    efetivoM = (efetivoM - 3).clamp(0, efetivoM);
    efetivoQ = (efetivoQ - 2).clamp(0, efetivoQ);
  }

  // Pontos de atributo.
  final disponiveis = ProgressionRules.pontosAtributoDisponiveis(
    character.nivel,
    progressao.map((r) => (nivel: r.nivel, categoria: r.categoria)).toList(),
  );
  final distribuidos = character.atributos.fold<int>(
    0,
    (total, a) => total + (a.valor - 1).clamp(0, a.valor - 1),
  );

  return DerivedStats(
    vidaMaxAuto: 10 + vigor * character.nivel,
    sanidadeMaxAuto: 10 + presenca * character.nivel,
    defesaAuto: 5 + agilidade + character.bonusProtecoes,
    cargaMaxima: cargaMaxima,
    cargaMaxEfetiva: cargaMaxEfetiva,
    cargaAtual: cargaAtual,
    bloqueio: bloqueio,
    esquiva: esquiva,
    deslocamentoMetros: character.deslocamentoMetrosManual ?? efetivoM,
    deslocamentoQuadrados: character.deslocamentoQuadradosManual ?? efetivoQ,
    pontosAtributoRestantes: disponiveis - distribuidos,
  );
}

/// Soma itens, armas e proteções, ignorando linhas de proteção duplicadas
/// deixadas por versões antigas do app web.
double calculateCurrentLoad(Character character) {
  final protecoesComoItens = character.protecoes
      .map((protecao) => '${protecao.nome} 🛡')
      .toSet();
  var carga = 0.0;
  for (final item in character.inventario) {
    final espacoPadrao = item.espaco == 0 ? 1 : item.espaco;
    final duplicada =
        protecoesComoItens.contains(item.nome) &&
        espacoPadrao == 1 &&
        item.descricao.trim().isEmpty;
    if (!duplicada) {
      carga += item.espaco;
    }
  }
  for (final arma in character.armas) {
    carga += arma.espaco;
  }
  for (final protecao in character.protecoes) {
    carga += protecao.espaco;
  }
  return carga;
}

/// Reaplica os valores automáticos respeitando as flags
/// `autoVida`/`autoSanidade`/`autoDefesa` (`applyAutoStats` do doc).
Character applyAutoStats(Character character, List<ProgressionRow> progressao) {
  final next = character.copy();
  applyAutoStatsInPlace(next, progressao);
  return next;
}

/// Recalcula os valores automáticos da ficha sem criar outra cópia.
void applyAutoStatsInPlace(
  Character character,
  List<ProgressionRow> progressao,
) {
  final derived = computeDerived(character, progressao);
  if (character.autoVida) {
    character.vidaMax = derived.vidaMaxAuto;
  }
  if (character.autoSanidade) {
    character.sanidadeMax = derived.sanidadeMaxAuto;
  }
  if (character.autoDefesa) {
    character.defesaAtual = derived.defesaAuto;
  }
}
