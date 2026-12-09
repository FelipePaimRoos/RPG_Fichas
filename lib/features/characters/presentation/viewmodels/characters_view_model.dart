import 'dart:convert';
import 'dart:typed_data';

import 'package:app_flutter/app/providers.dart';
import 'package:app_flutter/features/catalog/catalog.dart' show CatalogItem;
import 'package:app_flutter/features/characters/data/mappers/character_pdf_exporter.dart';
import 'package:app_flutter/features/characters/data/mappers/export_envelope.dart';
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/domain/character_summary.dart';
import 'package:app_flutter/features/characters/domain/rules/derived.dart';
import 'package:app_flutter/features/characters/domain/rules/quick_character_generator.dart';
import 'package:app_flutter/shared/utils/id.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider do dashboard (lista de fichas).
final charactersProvider =
    AsyncNotifierProvider<CharactersViewModel, List<CharacterSummary>>(
      CharactersViewModel.new,
    );

/// ViewModel do dashboard: lista, criar, excluir e exportar fichas.
class CharactersViewModel extends AsyncNotifier<List<CharacterSummary>> {
  @override
  Future<List<CharacterSummary>> build() =>
      ref.watch(characterRepositoryProvider).list();

  /// Cria uma ficha nova (nome opcional), abre os valores de vida/sanidade
  /// e retorna o id — o fluxo do web abre a ficha em seguida.
  Future<String> createCharacter(String nome) async {
    final repository = ref.watch(characterRepositoryProvider);
    final id = gerarId();
    final character = Character(id: id, nome: nome.trim());
    final progressao = await ref.watch(progressaoProvider.future);
    final comAuto = applyAutoStats(character, progressao);
    // O web abre a ficha nova com vida/sanidade cheias.
    comAuto
      ..vidaAtual = comAuto.vidaMax
      ..sanidadeAtual = comAuto.sanidadeMax;
    await repository.save(comAuto);
    await refresh();
    return id;
  }

  /// Gera e salva uma ficha aleatória do nível escolhido.
  Future<String> createQuickCharacter(int nivel) async {
    final repository = ref.watch(characterRepositoryProvider);
    final catalogRepository = ref.watch(catalogRepositoryProvider);
    final itens = <CatalogItem>[];
    for (final categoria in [
      'operacionais',
      'acessorios',
      'explosivos',
      'amaldiçoados',
      'paranormais',
      'medicamentos',
      'municoes',
    ]) {
      itens.addAll(await catalogRepository.loadItens(categoria));
    }

    final catalogos = QuickCharacterCatalogs(
      origens: await catalogRepository.loadOrigens(),
      perfis: await catalogRepository.loadPerfis(),
      progressao: await catalogRepository.loadProgressao(),
      habilidades: await catalogRepository.loadHabilidades(),
      poderes: await catalogRepository.loadPoderes(),
      rituais: await catalogRepository.loadRituais(),
      armas: await catalogRepository.loadArmas(),
      protecoes: await catalogRepository.loadProtecoes(),
      modificacoesArmas: await catalogRepository.loadModificacoesArmas(),
      modificacoesProtecoes: await catalogRepository
          .loadModificacoesProtecoes(),
      itens: itens,
    );
    final id = gerarId();
    final character = QuickCharacterGenerator().generate(
      id: id,
      nivel: nivel,
      catalogos: catalogos,
    );
    await repository.save(character);
    await refresh();
    return id;
  }

  /// Exclui a ficha após confirmação (a confirmação é da tela).
  Future<void> deleteCharacter(String id) async {
    await ref.watch(characterRepositoryProvider).delete(id);
    await refresh();
  }

  /// Exporta a ficha como JSON (envelope do web). Retorna mensagem para o
  /// dashboard: caminho salvo ou null quando cancelado.
  Future<String?> exportCharacter(String id) async {
    final repository = ref.watch(characterRepositoryProvider);
    final character = await repository.get(id);
    if (character == null) {
      throw StateError(
        'A ficha selecionada não foi encontrada neste dispositivo.',
      );
    }
    final envelope = ExportEnvelope.build(character.toJson());
    final fileName = _safeFileName(character.nome);
    final savedPath = await ref
        .watch(fileGatewayProvider)
        .saveFile(
          fileName: '$fileName.json',
          bytes: Uint8List.fromList(utf8.encode(jsonEncode(envelope))),
          mimeType: 'application/json',
        );
    return savedPath;
  }

  /// Exporta uma ficha em PDF para impressão ou compartilhamento.
  Future<String?> exportCharacterPdf(String id) async {
    final character = await ref.watch(characterRepositoryProvider).get(id);
    if (character == null) {
      throw StateError(
        'A ficha selecionada não foi encontrada neste dispositivo.',
      );
    }
    final bytes = await CharacterPdfExporter.build(
      character,
      await ref.watch(progressaoProvider.future),
    );
    final fileName = _safeFileName(character.nome);
    return await ref
        .watch(fileGatewayProvider)
        .saveFile(
          fileName: '$fileName.pdf',
          bytes: Uint8List.fromList(bytes),
          mimeType: 'application/pdf',
        );
  }

  /// Recarrega a lista.
  Future<void> refresh() async {
    ref.invalidate(charactersProvider);
  }
}

/// Remove caracteres inválidos para nome de arquivo (como o web faz).
String _safeFileName(String nome) {
  final base = nome.isEmpty ? 'ficha' : nome;
  final sanitized = base.replaceAll(RegExp(r'[<>:"/\\|?*]+'), '_');
  return sanitized.isEmpty ? 'ficha' : sanitized;
}
