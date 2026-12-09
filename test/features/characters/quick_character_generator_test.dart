import 'dart:math';

import 'package:app_flutter/features/catalog/catalog.dart';
import 'package:app_flutter/features/characters/domain/rules/quick_character_generator.dart';
import 'package:app_flutter/features/characters/domain/rules/skills.dart'
    show periciasBase;
import 'package:flutter_test/flutter_test.dart';

void main() {
  const progressao = [
    ProgressionRow(
      nivel: 2,
      categoria: 'Habilidade',
      recurso: 'Habilidade Tier I',
      tier: 'Tier I',
    ),
    ProgressionRow(nivel: 4, categoria: 'Atributo', recurso: '+1 ponto'),
    ProgressionRow(
      nivel: 7,
      categoria: 'Perícia & Proficiência',
      recurso: '1ª Subida de Perícia (Veterano)',
    ),
    ProgressionRow(
      nivel: 8,
      categoria: 'Habilidade',
      recurso: 'Habilidade Tier II',
      tier: 'Tier II',
    ),
    ProgressionRow(nivel: 10, categoria: 'Atributo', recurso: '+1 ponto'),
    ProgressionRow(
      nivel: 13,
      categoria: 'Perícia & Proficiência',
      recurso: '1ª Subida de Perícia (Expert)',
    ),
  ];
  const catalogos = QuickCharacterCatalogs(
    origens: [
      Origin(
        nome: 'Acadêmico',
        periciasTreinadas: ['Ocultismo'],
        habilidadeNome: 'Pesquisa',
        habilidadeDescricao: 'Pesquisa em arquivos.',
      ),
    ],
    perfis: [Profile(nome: 'Analista', efeito: 'Analisa pistas.')],
    progressao: progressao,
    habilidades: [
      Ability(nome: 'Habilidade I', classificacao: 'Tier I'),
      Ability(nome: 'Habilidade II', classificacao: 'Tier II'),
    ],
    poderes: [Power(nome: 'Poder de Sangue', elemento: 'Sangue')],
    rituais: [Ritual(nome: 'Ritual inicial', classificacao: '1° Círculo')],
    armas: [
      Weapon(
        nome: 'Faca',
        proficiencia: 'Simples',
        tipo: 'Corpo a Corpo',
        alcance: 'Pessoal',
      ),
    ],
    protecoes: [Protection(nome: 'Proteção Leve', bonusDefesa: '+1')],
    modificacoesArmas: [],
    modificacoesProtecoes: [],
    itens: [CatalogItem(nome: 'Kit', espaco: 1)],
  );

  test('gera uma ficha consistente com nível, origem e progressão', () {
    final character = QuickCharacterGenerator(random: Random(7))
        .generate(id: 'quick-1', nivel: 13, catalogos: catalogos);
    final atributos = {
      for (final atributo in character.atributos) atributo.nome: atributo.valor,
    };

    expect(character.id, 'quick-1');
    expect(character.nivel, 13);
    expect(character.origem, 'Acadêmico');
    expect(character.perfil, 'Analista');
    expect(character.vidaMax, 10 + atributos['vigor']! * 13);
    expect(character.sanidadeMax, 10 + atributos['presenca']! * 13);
    expect(character.cargaMaxima, atributos['forca']! * 5);
    expect(character.pericias, hasLength(periciasBase.length));
    expect(
      character.pericias
          .singleWhere((pericia) => pericia.nome == 'Ocultismo')
          .automaticoOrigem,
      isTrue,
    );
    expect(
      character.pericias.any((pericia) => pericia.treinamento == 'Expert'),
      isTrue,
    );
    expect(
      character.habilidades.any((habilidade) => habilidade.automatico),
      isTrue,
    );
    expect(
      character.habilidades
          .where((habilidade) => !habilidade.automatico)
          .length,
      lessThanOrEqualTo(2 - character.poderes.length),
    );
  });

  test('rejeita níveis fora do intervalo aceito', () {
    expect(
      () =>
          QuickCharacterGenerator(random: Random(1))
              .generate(id: 'invalid', nivel: 21, catalogos: catalogos),
      throwsA(isA<QuickCharacterGenerationException>()),
    );
  });
}
