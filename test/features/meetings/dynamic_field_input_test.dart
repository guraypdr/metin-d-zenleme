import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutanak_studyosu/features/meetings/presentation/meetings_screen.dart';
import 'package:tutanak_studyosu/features/templates/domain/template_document.dart';

void main() {
  testWidgets('tekli seçim alanı seçenekleri dropdown üzerinden kaydeder', (
    WidgetTester tester,
  ) async {
    final TextEditingController controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DynamicFieldInput(
            field: const TemplateField(
              key: 'KATILIMCI',
              label: 'Katılımcı adı',
              type: TemplateFieldType.select,
              options: <String>['Ayşe Yılmaz', 'Mehmet Demir'],
            ),
            controller: controller,
          ),
        ),
      ),
    );

    expect(find.text('Katılımcı adı'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayşe Yılmaz').last);
    await tester.pumpAndSettle();

    expect(controller.text, 'Ayşe Yılmaz');
  });

  testWidgets('çoklu seçim alanı seçimleri sıralı biçimde biriktirir', (
    WidgetTester tester,
  ) async {
    final TextEditingController controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DynamicFieldInput(
            field: const TemplateField(
              key: 'GOREVLER',
              label: 'Görevler',
              type: TemplateFieldType.multiSelect,
              options: <String>['Başkan', 'Yazman', 'Üye'],
            ),
            controller: controller,
          ),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(FilterChip, 'Başkan'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilterChip, 'Üye'));
    await tester.pump();
    expect(controller.text, 'Başkan, Üye');

    await tester.tap(find.widgetWithText(FilterChip, 'Başkan'));
    await tester.pump();
    expect(controller.text, 'Üye');
  });
}
