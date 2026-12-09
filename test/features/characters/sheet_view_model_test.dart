import 'package:app_flutter/app/providers.dart';
import 'package:app_flutter/features/catalog/catalog.dart' show Origin;
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/sheet_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes/fake_character_repository.dart';

void main() {
  test('AUTO recalcula máximos sem alterar vida e sanidade atuais', () async {
    final character = Character(
      id: 'level-up',
      vidaAtual: 11,
      vidaMax: 11,
      sanidadeAtual: 11,
      sanidadeMax: 11,
    );
    final repository = FakeCharacterRepository([character]);
    final container = ProviderContainer(
      overrides: [
        characterRepositoryProvider.overrideWithValue(repository),
        progressaoProvider.overrideWith((ref) async => const []),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sheetProvider('level-up').future);
    final viewModel = container.read(sheetProvider('level-up').notifier);
    await viewModel.setNivel(3);

    final atualizada = container.read(sheetProvider('level-up')).requireValue;
    expect(atualizada.vidaAtual, 11);
    expect(atualizada.vidaMax, 13);
    expect(atualizada.sanidadeAtual, 11);
    expect(atualizada.sanidadeMax, 13);

    await viewModel.setVidaAtual(5);
    await viewModel.setSanidadeAtual(4);
    await viewModel.setNivel(4);
    final novaAtualizada = container
        .read(sheetProvider('level-up'))
        .requireValue;
    expect(novaAtualizada.vidaAtual, 5);
    expect(novaAtualizada.vidaMax, 14);
    expect(novaAtualizada.sanidadeAtual, 4);
    expect(novaAtualizada.sanidadeMax, 14);

    await viewModel.setVidaAtual(14);
    await viewModel.setSanidadeAtual(14);
    await viewModel.setNivel(1);
    final reducaoNivel = container.read(sheetProvider('level-up')).requireValue;
    expect(reducaoNivel.vidaAtual, 14);
    expect(reducaoNivel.vidaMax, 11);
    expect(reducaoNivel.sanidadeAtual, 14);
    expect(reducaoNivel.sanidadeMax, 11);
    await viewModel.flush();
  });

  test('cálculos de bloqueio e deslocamento podem ser religados', () async {
    final character = Character(id: 'manual-values');
    final repository = FakeCharacterRepository([character]);
    final container = ProviderContainer(
      overrides: [
        characterRepositoryProvider.overrideWithValue(repository),
        progressaoProvider.overrideWith((ref) async => const []),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sheetProvider('manual-values').future);
    final viewModel = container.read(sheetProvider('manual-values').notifier);

    await viewModel.setAutoBloqueio(value: false);
    await viewModel.setAutoDeslocamento(value: false);
    var atualizada = container
        .read(sheetProvider('manual-values'))
        .requireValue;
    expect(atualizada.bloqueioManual, 2);
    expect(atualizada.deslocamentoMetrosManual, 9);
    expect(atualizada.deslocamentoQuadradosManual, 6);

    await viewModel.setBloqueioManual(8);
    await viewModel.setDeslocamentoMetrosManual(14);
    await viewModel.setAutoBloqueio(value: true);
    await viewModel.setAutoDeslocamento(value: true);
    atualizada = container.read(sheetProvider('manual-values')).requireValue;
    expect(atualizada.bloqueioManual, isNull);
    expect(atualizada.deslocamentoMetrosManual, isNull);
    expect(atualizada.deslocamentoQuadradosManual, isNull);
    await viewModel.flush();
  });

  test('habilidade de origem mantém nome e descrição do catálogo', () async {
    final repository = FakeCharacterRepository([
      Character(id: 'origin-ability'),
    ]);
    final container = ProviderContainer(
      overrides: [
        characterRepositoryProvider.overrideWithValue(repository),
        progressaoProvider.overrideWith((ref) async => const []),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sheetProvider('origin-ability').future);
    final viewModel = container.read(sheetProvider('origin-ability').notifier);
    const origem = Origin(
      nome: 'Acadêmico',
      habilidadeNome: 'Saber de Cabeça',
      habilidadeDescricao: 'Você domina conhecimentos acadêmicos.',
    );
    await viewModel.setOrigem(origem.nome, origem);

    final habilidade = container
        .read(sheetProvider('origin-ability'))
        .requireValue
        .habilidades
        .single;
    expect(habilidade.nome, 'Saber de Cabeça');
    expect(habilidade.efeito, 'Você domina conhecimentos acadêmicos.');
    expect(habilidade.classificacao, 'Habilidade de Origem (Acadêmico)');
    expect(habilidade.automatico, isTrue);
    await viewModel.flush();
  });
}
