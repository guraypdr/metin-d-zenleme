import '../../../core/utils/id_generator.dart';
import 'template_document.dart';

/// Yeni bloklar için makul başlangıç içerikleri üretir.
abstract final class BlockDefaults {
  static TemplateBlock create(TemplateBlockType type) {
    final String id = IdGenerator.newId(prefix: 'blk');
    return switch (type) {
      TemplateBlockType.heading => TemplateBlock(
        id: id,
        type: type,
        text: 'Bölüm başlığı',
        style: const BlockStyle(
          fontSizePt: 14,
          bold: true,
          spaceBeforeMm: 3,
          spaceAfterMm: 2,
        ),
      ),
      TemplateBlockType.paragraph => TemplateBlock(
        id: id,
        type: type,
        text: 'Yeni paragraf metni yazın.',
        style: const BlockStyle(align: BlockAlignment.justify),
      ),
      TemplateBlockType.field => TemplateBlock(
        id: id,
        type: type,
        fieldKey: '',
      ),
      TemplateBlockType.table => TemplateBlock(
        id: id,
        type: type,
        tableRows: const <List<String>>[
          <String>['Başlık 1', 'Başlık 2'],
          <String>['', ''],
          <String>['', ''],
        ],
        style: const BlockStyle(fontSizePt: 10.5),
      ),
      TemplateBlockType.list => TemplateBlock(
        id: id,
        type: type,
        items: const <String>['Birinci madde', 'İkinci madde'],
      ),
      TemplateBlockType.decisions => TemplateBlock(
        id: id,
        type: type,
        items: const <String>['Karar metni'],
        numberingPrefix: 'Karar',
      ),
      TemplateBlockType.repeatable => TemplateBlock(
        id: id,
        type: type,
        itemTemplate: <TemplateBlock>[
          TemplateBlock(
            id: IdGenerator.newId(prefix: 'blk'),
            type: TemplateBlockType.paragraph,
            text: '{{item.name}}',
          ),
        ],
        emptyText: 'Kayıt bulunmuyor.',
      ),
      TemplateBlockType.conditional => TemplateBlock(
        id: id,
        type: type,
        condition: const TemplateCondition(
          left: 'fields.ORNEK',
          operator: 'isNotEmpty',
        ),
        thenBlocks: <TemplateBlock>[
          TemplateBlock(
            id: IdGenerator.newId(prefix: 'blk'),
            type: TemplateBlockType.paragraph,
            text: 'Koşul sağlandığında gösterilecek metin.',
          ),
        ],
      ),
      TemplateBlockType.pageBreak => TemplateBlock(id: id, type: type),
      TemplateBlockType.spacer => TemplateBlock(id: id, type: type),
      TemplateBlockType.divider => TemplateBlock(id: id, type: type),
      TemplateBlockType.unknown => TemplateBlock(
        id: id,
        type: type,
        originalType: 'unknown',
      ),
    };
  }
}
