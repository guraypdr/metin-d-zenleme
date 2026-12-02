import 'package:flutter_test/flutter_test.dart';
import 'package:tutanak_studyosu/core/database/app_database.dart';
import 'package:tutanak_studyosu/features/templates/data/template_repository.dart';
import 'package:tutanak_studyosu/features/templates/domain/template_document.dart';
import 'package:tutanak_studyosu/features/templates/domain/template_summary.dart';
import 'package:tutanak_studyosu/features/templates/presentation/template_editor_controller.dart';

void main() {
  setUpAll(AppDatabase.ensureInitialized);

  late AppDatabase database;
  late TemplateRepository repository;

  setUp(() async {
    database = await AppDatabase.openInMemory();
    repository = TemplateRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('50 bloklu şablon kaydedilip yeniden açılır', () async {
    final TemplateEditorController editor = TemplateEditorController(
      repository: repository,
      templateId: null,
      defaultPage: const TemplatePageSettings(),
    );

    await editor.load();
    editor.setName('50 Bloklu Şablon');
    for (int i = 0; i < 50; i++) {
      editor.addBlock(
        i.isEven ? TemplateBlockType.paragraph : TemplateBlockType.heading,
      );
    }

    expect(editor.blocks, hasLength(50));
    expect(await editor.save(), isTrue);
    expect(editor.templateId, isNotNull);

    final TemplateEditorController reopened = TemplateEditorController(
      repository: repository,
      templateId: editor.templateId,
      defaultPage: const TemplatePageSettings(),
    );
    await reopened.load();

    expect(reopened.name, '50 Bloklu Şablon');
    expect(reopened.blocks, hasLength(50));
  });

  test(
    'ekleme, taşıma, kopyalama, silme ve geri alma tutarlı çalışır',
    () async {
      final TemplateEditorController editor = TemplateEditorController(
        repository: repository,
        templateId: null,
        defaultPage: const TemplatePageSettings(),
      );
      await editor.load();

      editor.addBlock(TemplateBlockType.heading);
      editor.addBlock(TemplateBlockType.paragraph);
      expect(editor.blocks, hasLength(2));

      final String headingId = editor.blocks.first.id;
      final String paragraphId = editor.blocks.last.id;
      editor.moveBlock(0, 2);
      expect(editor.blocks.first.id, paragraphId);
      expect(editor.blocks.last.id, headingId);

      editor.selectBlock(paragraphId);
      editor.duplicateBlock(paragraphId);
      expect(editor.blocks, hasLength(3));

      final String copyId = editor.selectedBlockId!;
      editor.deleteBlock(copyId);
      expect(editor.blocks, hasLength(2));

      editor.undo();
      expect(editor.blocks, hasLength(3));
      editor.redo();
      expect(editor.blocks, hasLength(2));
    },
  );

  test('tabloda satır ve sütun ekleme/silme JSON yapısını korur', () async {
    final TemplateEditorController editor = TemplateEditorController(
      repository: repository,
      templateId: null,
      defaultPage: const TemplatePageSettings(),
    );
    await editor.load();

    editor.addBlock(TemplateBlockType.table);
    final TemplateBlock table = editor.selectedBlock!;
    final List<List<String>> expanded =
        table.tableRows
            .map((List<String> row) => <String>[...row, 'Yeni sütun'])
            .toList()
          ..add(<String>['Yeni satır', '']);

    editor.updateBlock(table.copyWith(tableRows: expanded), structural: true);
    editor.setName('Tablo Şablonu');

    expect(await editor.save(), isTrue);
    final TemplateRecord? stored = await repository.getById(editor.templateId!);
    final TemplateBlock storedTable = stored!.document.blocks.single;

    expect(storedTable.tableRows, hasLength(4));
    expect(storedTable.tableRows.first, hasLength(3));
  });

  test('metin düzenlemeleri geri al ve yinele yığınında birleşir', () async {
    final TemplateEditorController editor = TemplateEditorController(
      repository: repository,
      templateId: null,
      defaultPage: const TemplatePageSettings(),
    );
    await editor.load();

    editor.addBlock(TemplateBlockType.paragraph);
    final String id = editor.selectedBlockId!;

    editor.updateBlockText(id, 'Birinci');
    editor.updateBlockText(id, 'Birinci metin');
    expect(editor.selectedBlock!.text, 'Birinci metin');

    editor.undo();
    expect(editor.selectedBlock!.text, 'Yeni paragraf metni yazın.');
    editor.redo();
    expect(editor.selectedBlock!.text, 'Birinci metin');
  });
}
