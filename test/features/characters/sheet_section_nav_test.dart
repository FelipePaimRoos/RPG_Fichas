import 'package:app_flutter/features/characters/presentation/widgets/sheet_section_nav.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('expande o sumário sem overflow', (tester) async {
    tester.view
      ..physicalSize = const Size(800, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned(
                top: 20,
                right: 20,
                child: SheetSectionNav(activeId: 'todos', onSelect: (_) {}),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(InkWell).first);
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(find.text('SUMÁRIO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
