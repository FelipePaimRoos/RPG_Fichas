import 'package:app_flutter/app/providers.dart';
import 'package:app_flutter/features/catalog/catalog.dart' show Profile;
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/presentation/sections/general/general_section.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/sheet_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes/fake_character_repository.dart';

void main() {
  testWidgets('clicar novamente em Ímpeto 1 desmarca todos os espaços', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        characterRepositoryProvider.overrideWithValue(
          FakeCharacterRepository([Character(id: 'executor')]),
        ),
        origensProvider.overrideWith((ref) async => const []),
        perfisProvider.overrideWith(
          (ref) async => const [Profile(nome: 'Executor')],
        ),
        progressaoProvider.overrideWith((ref) async => const []),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sheetProvider('executor').future);
    await container.read(perfisProvider.future);
    await container.read(progressaoProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: GeneralSection(characterId: 'executor')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Executor').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('1').last);
    await tester.pumpAndSettle();
    expect(container.read(sheetProvider('executor')).requireValue.impeto, 1);

    await tester.tap(find.text('1').last);
    await tester.pumpAndSettle();
    expect(container.read(sheetProvider('executor')).requireValue.impeto, 0);

    await container.read(sheetProvider('executor').notifier).flush();
  });
}
