import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tutanak_studyosu/features/templates/domain/template_document.dart';
import 'package:tutanak_studyosu/features/templates/presentation/widgets/template_page_view.dart';

void main() {
  testWidgets('önizlemede teknik anahtar yerine alan etiketi gösterilir', (
    WidgetTester tester,
  ) async {
    const String technicalKey = 'TOPLANTI_ADI';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TemplatePageView(
            page: TemplatePageSettings(),
            scale: 0.5,
            showFooter: false,
            fieldLabels: <String, String>{technicalKey: 'Toplantı adı'},
            blocks: <TemplateBlock>[
              TemplateBlock(
                id: 'paragraph',
                type: TemplateBlockType.paragraph,
                text: 'Toplantı: {{$technicalKey}}',
              ),
              TemplateBlock(
                id: 'table',
                type: TemplateBlockType.table,
                tableRows: <List<String>>[
                  <String>['{{$technicalKey}}'],
                ],
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Toplantı: [Toplantı adı]'), findsOneWidget);
    expect(find.text('[Toplantı adı]'), findsOneWidget);
    expect(find.textContaining(technicalKey), findsNothing);
  });
}
