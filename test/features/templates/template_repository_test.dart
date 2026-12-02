import 'package:flutter_test/flutter_test.dart';
import 'package:tutanak_studyosu/core/database/app_database.dart';
import 'package:tutanak_studyosu/features/templates/data/template_repository.dart';
import 'package:tutanak_studyosu/features/templates/domain/template_document.dart';
import 'package:tutanak_studyosu/features/templates/domain/template_summary.dart';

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

  test('şablon oluşturma, güncelleme ve listeleme', () async {
    final TemplateRecord created = await repository.create(
      name: 'Öğretmenler Kurulu',
      description: 'Genel şablon',
      category: 'Kurul',
      document: TemplateDocument.empty(page: TemplatePageSettings()).copyWith(
        blocks: <TemplateBlock>[
          const TemplateBlock(
            id: 'heading_1',
            type: TemplateBlockType.heading,
            text: 'Öğretmenler Kurulu',
          ),
        ],
      ),
    );

    expect(created.summary.name, 'Öğretmenler Kurulu');
    expect(created.summary.version, 1);
    expect(await repository.countReferences(created.summary.id), 0);

    final TemplateRecord updated = await repository.update(
      id: created.summary.id,
      name: 'Öğretmenler Kurulu - Güncel',
      description: 'Güncellenmiş açıklama',
      category: 'Kurul',
      document: created.document.copyWith(
        blocks: <TemplateBlock>[
          const TemplateBlock(
            id: 'heading_2',
            type: TemplateBlockType.heading,
            text: 'Güncel Başlık',
          ),
        ],
      ),
      isActive: false,
    );

    expect(updated.summary.version, 2);
    expect(updated.summary.isActive, isFalse);

    final List<TemplateSummary> items = await repository.list(
      search: 'öğretmenler',
    );
    expect(items, hasLength(1));
  });

  test('şablon kopyalanır ve benzersiz kopya adı üretilir', () async {
    final TemplateRecord source = await repository.create(
      name: 'BEP Toplantısı',
      document: TemplateDocument.empty(page: TemplatePageSettings()),
    );

    final TemplateRecord firstCopy = await repository.duplicate(
      source.summary.id,
    );
    final TemplateRecord secondCopy = await repository.duplicate(
      source.summary.id,
    );

    expect(firstCopy.summary.name, 'BEP Toplantısı (Kopya)');
    expect(secondCopy.summary.name, 'BEP Toplantısı (Kopya 2)');
    expect(firstCopy.summary.id, isNot(source.summary.id));
  });

  test(
    'aynı isim kabul edilmez ve benzersiz kopya adını bulanıklaştırmaz',
    () async {
      await repository.create(
        name: 'Zümre Toplantısı',
        document: TemplateDocument.empty(page: TemplatePageSettings()),
      );

      expect(repository.isNameTaken('zümre toplantısı'), completion(isTrue));
      expect(
        repository.create(
          name: 'Zümre Toplantısı',
          document: TemplateDocument.empty(page: TemplatePageSettings()),
        ),
        throwsA(isA<TemplateException>()),
      );
    },
  );

  test('şablon alanları transaction içinde senkronlanır', () async {
    final TemplateDocument document =
        TemplateDocument.empty(page: TemplatePageSettings()).copyWith(
          fields: <TemplateField>[
            const TemplateField(
              key: 'TOPLANTI_TARIHI',
              label: 'Toplantı Tarihi',
              type: TemplateFieldType.date,
              required: true,
            ),
          ],
        );

    final TemplateRecord created = await repository.create(
      name: 'Alanlı Şablon',
      document: document,
    );
    final List<Map<String, Object?>> fields = await database.db.query(
      'template_fields',
      where: 'template_id = ?',
      whereArgs: <Object?>[created.summary.id],
    );

    expect(fields, hasLength(1));
    expect(fields.first['field_key'], 'TOPLANTI_TARIHI');
  });

  test('aktiflik değiştirilir ve şablon silinir', () async {
    final TemplateRecord created = await repository.create(
      name: 'Silinecek Şablon',
      document: TemplateDocument.empty(page: TemplatePageSettings()),
    );

    await repository.setActive(created.summary.id, false);
    TemplateRecord? stored = await repository.getById(created.summary.id);
    expect(stored?.summary.isActive, isFalse);

    await repository.delete(created.summary.id);
    stored = await repository.getById(created.summary.id);
    expect(stored, isNull);
  });
}
