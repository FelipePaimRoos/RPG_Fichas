import 'package:app_flutter/features/characters/data/mappers/character_pdf_exporter.dart';
import 'package:app_flutter/features/characters/domain/character.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'gera bytes PDF para uma ficha, inclusive sem listas preenchidas',
    () async {
      final bytes = await CharacterPdfExporter.build(
        Character(id: 'pdf-1', nome: 'Ana'),
        const [],
      );

      expect(bytes.take(5).toList(), [37, 80, 68, 70, 45]);
      expect(bytes.length, greaterThan(500));
    },
  );
}
