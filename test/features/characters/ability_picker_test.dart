import 'package:app_flutter/app/providers.dart';
import 'package:app_flutter/features/catalog/catalog.dart' show Ability;
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:app_flutter/features/characters/presentation/sections/abilities/abilities_section.dart';
import 'package:app_flutter/features/characters/presentation/viewmodels/sheet_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes/fake_character_repository.dart';

void main() {
  testWidgets('selecionar habilidade do catálogo preenche o formulário', (
    tester,
  ) async {
    const habilidade = Ability(
      nome: 'Habilidade de Teste',
      classificacao: 'Tier I',
      prereq: 'Pré-requisito de teste',
      custo: '1 PE',
      alcance: 'Pessoal',
      efeito: 'Efeito de teste',
    );
    final container = ProviderContainer(
      overrides: [
        characterRepositoryProvider.overrideWithValue(
          FakeCharacterRepository([Character(id: 'ability-test')]),
        ),
        progressaoProvider.overrideWith((ref) async => const []),
        habilidadesCatalogoProvider.overrideWith(
          (ref) async => const [habilidade],
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sheetProvider('ability-test').future);
    await container.read(habilidadesCatalogoProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: AbilitiesSection(characterId: 'ability-test')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Nova Habilidade'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+').last);
    await tester.pumpAndSettle();

    final valores = tester
        .widgetList<TextField>(find.byType(TextField))
        .map((field) => field.controller?.text)
        .toList();
    expect(valores, contains('Habilidade de Teste'));
    expect(valores, contains('Efeito de teste'));
  });
}
