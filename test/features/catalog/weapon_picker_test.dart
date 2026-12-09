import 'package:app_flutter/features/catalog/presentation/pickers/weapon_picker.dart'
    show WeaponForm;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('form de arma funciona dentro de uma rolagem vertical', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(width: 740, child: WeaponForm(onSave: (_) {})),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
