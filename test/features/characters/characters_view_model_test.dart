import 'package:app_flutter/app/providers.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/characters_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes/fake_character_repository.dart';

void main() {
  test(
    'criar ficha atualiza a lista sem invalidar o próprio provider',
    () async {
      final repository = FakeCharacterRepository([]);
      final container = ProviderContainer(
        overrides: [
          characterRepositoryProvider.overrideWithValue(repository),
          progressaoProvider.overrideWith((ref) async => const []),
        ],
      );
      addTearDown(container.dispose);

      expect(await container.read(charactersProvider.future), isEmpty);

      final id = await container
          .read(charactersProvider.notifier)
          .createCharacter('Artemis');
      final fichas = await container.read(charactersProvider.future);

      expect(fichas.map((ficha) => ficha.id), contains(id));
      expect(fichas.single.nome, 'Artemis');
    },
  );
}
