import 'package:app_flutter/app/providers.dart';
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/sheet_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes/fake_character_repository.dart';

void main() {
  test('níveis ganhos aumentam vida e sanidade atuais e máximas', () async {
    final character = Character(
      id: 'level-up',
      vidaAtual: 9,
      vidaMax: 11,
      sanidadeAtual: 7,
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
    expect(atualizada.sanidadeAtual, 9);
    expect(atualizada.sanidadeMax, 13);
    await viewModel.flush();
  });
}
