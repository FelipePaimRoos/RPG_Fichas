import 'package:app_flutter/features/catalog/data/asset_catalog_repository.dart';
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/domain/rules/skills.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final repository = AssetCatalogRepository();

  group('Catálogos (assets)', () {
    test('armas carregam com proficiência e espaço', () async {
      final armas = await repository.loadArmas();
      expect(armas, isNotEmpty);
      for (final arma in armas) {
        expect(arma.nome, isNotEmpty);
        expect(arma.proficiencia, isNotEmpty);
        expect(arma.personalizada, isFalse);
        expect(arma.espaco, greaterThanOrEqualTo(0));
      }
    });

    test('proteções carregam com tipo e bônus', () async {
      final protecoes = await repository.loadProtecoes();
      expect(protecoes, isNotEmpty);
      for (final protecao in protecoes) {
        expect(protecao.nome, isNotEmpty);
        expect(protecao.tipo, isNotEmpty);
        expect(protecao.personalizada, isFalse);
      }
    });

    test('habilidades normalizam tier e defaults do backend', () async {
      final habilidades = await repository.loadHabilidades();
      expect(habilidades, isNotEmpty);
      for (final habilidade in habilidades) {
        expect(habilidade.classificacao, startsWith('Tier'));
        expect(habilidade.custo, isNotEmpty);
        expect(habilidade.alcance, isNotEmpty);
        expect(habilidade.prereq, isNotEmpty);
      }
    });

    test('rituais normalizam círculo', () async {
      final rituais = await repository.loadRituais();
      expect(rituais, isNotEmpty);
      for (final ritual in rituais) {
        expect(ritual.classificacao, contains('Círculo'));
      }
    });

    test('poderes carregam com elemento', () async {
      final poderes = await repository.loadPoderes();
      expect(poderes, isNotEmpty);
      for (final poder in poderes) {
        expect(poder.nome, isNotEmpty);
        expect(poder.elemento, isNotEmpty);
      }
    });

    test('itens por categoria carregam (e inválida falha)', () async {
      final operacionais = await repository.loadItens('operacionais');
      expect(operacionais, isNotEmpty);
      for (final item in operacionais) {
        expect(item.nome, isNotEmpty);
      }
      await expectLater(
        () => repository.loadItens('categoria-inexistente'),
        throwsA(isA<StateError>()),
      );
    });

    test('explosivos carregam o formato padronizado', () async {
      final explosivos = await repository.loadItens('explosivos');

      expect(explosivos, isNotEmpty);
      final galao = explosivos.singleWhere(
        (item) => item.nome == 'Galão Vermelho',
      );
      expect(galao.espaco, 2);
      expect(galao.mecanismo, 'Nenhum');
      expect(galao.detonacao, isNotEmpty);
      expect(galao.efeito, isNotEmpty);
      expect(galao.dano, '8d6 Fogo');
      expect(galao.resistencia, contains('Reflexos'));

      for (final explosivo in explosivos) {
        expect(explosivo.nome, isNotEmpty);
        expect(explosivo.espaco, greaterThan(0));
        expect(explosivo.detonacao, isNotEmpty);
        expect(explosivo.efeito, isNotEmpty);
      }
    });

    test('itens amaldiçoados carregam os campos do novo catálogo', () async {
      final itens = await repository.loadItens('amaldiçoados');

      expect(itens, isNotEmpty);
      final coracao = itens.singleWhere(
        (item) => item.nome == 'Coração Pulsante',
      );
      expect(coracao.tipo, 'Item Amaldiçoado Especial');
      expect(coracao.elemento, 'Sangue');
      expect(coracao.equivalenciaDeMaldicao, '2 Maldições de Sangue');
      expect(coracao.efeito, contains('Sangue'));

      for (final item in itens) {
        expect(item.nome, isNotEmpty);
        expect(item.tipo, isNotEmpty);
        expect(item.elemento, isNotEmpty);
        expect(item.equivalenciaDeMaldicao, isNotEmpty);
        expect(item.efeito, isNotEmpty);
      }
    });

    test('itens paranormais carregam nome, espaço e efeito', () async {
      final itens = await repository.loadItens('paranormais');

      expect(itens, isNotEmpty);
      final lente = itens.singleWhere(
        (item) => item.nome == 'Lente de Revelação',
      );
      expect(lente.espaco, 0);
      expect(lente.efeito, contains('corpórea'));

      final valete = itens.singleWhere(
        (item) => item.nome == 'Valete da Salvação',
      );
      expect(valete.espaco, 0.5);

      for (final item in itens) {
        expect(item.nome, isNotEmpty);
        expect(item.efeito, isNotEmpty);
        expect(item.espaco, greaterThanOrEqualTo(0));
      }
    });

    test('modificações e maldições são filtradas por tipo', () async {
      final modsArmas = await repository.loadModificacoesArmas();
      final modsProtecoes = await repository.loadModificacoesProtecoes();
      final maldsArmas = await repository.loadMaldicoesArmas();
      final maldsProtecoes = await repository.loadMaldicoesProtecoes();
      final maldsAcessorios = await repository.loadMaldicoesAcessorios();

      for (final mod in modsArmas) {
        expect(mod.tipoArma.isNotEmpty || mod.aplicacao.isNotEmpty, isTrue);
      }
      final longa = modsArmas.firstWhere((mod) => mod.nome == 'Alongada');
      expect(longa.aplicacao, 'Armas de Fogo');
      expect(longa.descricao, isNotEmpty);
      expect(longa.textoDetalhado, contains('bônus de +2'));
      expect(modsArmas.map((mod) => mod.nome), contains('Dum Dum'));
      for (final mod in modsProtecoes) {
        expect(mod.aplicacao.toLowerCase(), contains('prote'));
      }
      for (final mald in maldsArmas) {
        expect(mald.aplicacao.isNotEmpty || mald.tipo.isNotEmpty, isTrue);
        expect(
          mald.aplicacao.toLowerCase().contains('arma') ||
              mald.tipo.contains('Arma'),
          isTrue,
        );
      }
      for (final mald in maldsProtecoes) {
        expect(
          mald.aplicacao.toLowerCase().contains('prote') ||
              mald.tipo.contains('Proteç'),
          isTrue,
        );
      }
      expect(modsArmas.isNotEmpty, isTrue);
      expect(maldsArmas.isNotEmpty, isTrue);
      expect(maldsProtecoes.isNotEmpty, isTrue);
      expect(maldsAcessorios.isNotEmpty, isTrue);
      final antielemento = maldsArmas.firstWhere(
        (mald) => mald.nome == 'Antielemento',
      );
      expect(antielemento.aplicacao, 'Armas');
      expect(antielemento.elemento, 'Conhecimento');
      expect(antielemento.efeito, contains('SAN'));
    });

    test('origens/perfis/progressão carregam e validam', () async {
      final origens = await repository.loadOrigens();
      final perfis = await repository.loadPerfis();
      final progressao = await repository.loadProgressao();

      expect(origens, isNotEmpty);
      for (final origem in origens) {
        expect(origem.nome, isNotEmpty);
        expect(origem.habilidadeNome, isNotEmpty);
      }
      expect(perfis.map((p) => p.nome), containsAll(['Analista', 'Executor']));
      expect(progressao.length, 20);
      expect(progressao.first.nivel, 1);
      expect(progressao.last.nivel, 20);
    });
  });

  group('Regra de perícias da origem (portada do backend)', () {
    final base = SkillRules.defaultStates();
    int idx(String nome) => base.indexWhere((p) => p.nome == nome);

    test('perícia concedida e destreinada vira Treinada automática', () {
      final resultado = SkillRules.reconciliarOrigem(base, [
        'Ciências',
        'Procurar',
      ]);
      final ciencias = resultado[idx('Ciências')];
      expect(ciencias.treinamento, 'Treinado');
      expect(ciencias.automaticoOrigem, isTrue);
    });

    test('perícia concedida já treinada mantém o nível do usuário', () {
      final modificada = [...base]
        ..[idx('Ciências')] = const SkillState(
          nome: 'Ciências',
          treinamento: 'Veterano',
        );
      final resultado = SkillRules.reconciliarOrigem(modificada, ['Ciências']);
      expect(resultado[idx('Ciências')].treinamento, 'Veterano');
    });

    test(
      'perícia da origem permanece automática após destreinar e retreinar',
      () {
        var resultado = SkillRules.reconciliarOrigem(base, ['Ciências']);
        resultado = [
          for (final pericia in resultado)
            if (pericia.nome == 'Ciências')
              pericia.copyWith(
                treinamento: 'Destreinado',
                automaticoOrigem: true,
              )
            else
              pericia,
        ];
        resultado = [
          for (final pericia in resultado)
            if (pericia.nome == 'Ciências')
              pericia.copyWith(
                treinamento: 'Treinado',
                automaticoOrigem: pericia.automaticoOrigem,
              )
            else
              pericia,
        ];

        final ciencias = resultado[idx('Ciências')];
        expect(ciencias.treinamento, 'Treinado');
        expect(ciencias.automaticoOrigem, isTrue);
        expect(SkillRules.contar(resultado).treinadas, 0);
      },
    );

    test('perícia que deixou de ser concedida volta a Destreinada', () {
      final comOrigem = SkillRules.reconciliarOrigem(base, ['Ciências']);
      final semOrigem = SkillRules.reconciliarOrigem(comOrigem, []);
      final ciencias = semOrigem[idx('Ciências')];
      expect(ciencias.treinamento, 'Destreinado');
      expect(ciencias.automaticoOrigem, isFalse);
    });
  });
}
