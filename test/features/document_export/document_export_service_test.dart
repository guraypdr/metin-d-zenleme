import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tutanak_studyosu/features/document_export/data/document_export_service.dart';
import 'package:tutanak_studyosu/features/templates/domain/template_document.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Türkçe metin ve tablolu belge DOCX olarak üretilir', () async {
    final document = TemplateDocument.empty(page: const TemplatePageSettings())
        .copyWith(
          blocks: const <TemplateBlock>[
            TemplateBlock(
              id: 'heading',
              type: TemplateBlockType.heading,
              text: 'ğüşİıöçĞÜŞİÖÇ Toplantı Tutanağı',
            ),
            TemplateBlock(
              id: 'table',
              type: TemplateBlockType.table,
              tableRows: <List<String>>[
                <String>['Başlık', 'Açıklama'],
                <String>['Karar', 'Gündem kabul edildi.'],
              ],
            ),
            TemplateBlock(id: 'break', type: TemplateBlockType.pageBreak),
          ],
        );

    final bytes = await DocumentExportService().exportDocx(document);

    expect(bytes, isNotEmpty);
    expect(bytes.first, 0x50);
    expect(bytes.take(4).toList(), <int>[0x50, 0x4B, 0x03, 0x04]);
  });

  test('PDF çıktısı oluşturulur', () async {
    final document = TemplateDocument.empty(page: const TemplatePageSettings())
        .copyWith(
          blocks: const <TemplateBlock>[
            TemplateBlock(
              id: 'paragraph',
              type: TemplateBlockType.paragraph,
              text: 'ğüşİıöçĞÜŞİÖÇ PDF metni',
            ),
          ],
        );

    final bytes = await DocumentExportService().exportPdf(document);
    final header = ascii.decode(bytes.take(4).toList());

    expect(bytes, isNotEmpty);
    expect(header, '%PDF');
  });
}
