import 'package:flutter_test/flutter_test.dart';
import 'package:tutanak_studyosu/core/database/app_database.dart';
import 'package:tutanak_studyosu/features/documents/data/document_composer.dart';
import 'package:tutanak_studyosu/features/documents/data/document_repository.dart';
import 'package:tutanak_studyosu/features/meetings/domain/meeting_record.dart';
import 'package:tutanak_studyosu/features/templates/domain/template_document.dart';
import 'package:tutanak_studyosu/shared/models/document_status.dart';

void main() {
  setUpAll(AppDatabase.ensureInitialized);

  late AppDatabase database;
  late DocumentRepository repository;

  setUp(() async {
    database = await AppDatabase.openInMemory();
    repository = DocumentRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('şablon tokenları toplantı verileriyle çözülür', () {
    final template = TemplateDocument.empty(page: const TemplatePageSettings())
        .copyWith(
          blocks: const <TemplateBlock>[
            TemplateBlock(
              id: 'heading',
              type: TemplateBlockType.heading,
              text: '{{TOPLANTI_ADI}}',
            ),
            TemplateBlock(
              id: 'paragraph',
              type: TemplateBlockType.paragraph,
              text:
                  '{{BASKAN_ADI}} başkanlığında {{TOPLANTI_TARIHI}} tarihinde.',
            ),
          ],
        );
    final meeting = const MeetingRecord(
      id: 'meet_1',
      title: 'Öğretmenler Kurulu',
      templateId: null,
      templateVersion: 1,
      meetingType: 'Kurul',
      meetingDate: '02.12.2026',
      meetingTime: '10:30',
      location: 'Toplantı Salonu',
      chairperson: 'Ayşe Yılmaz',
      secretary: 'Mehmet Demir',
      status: DocumentStatus.draft,
      notes: '',
      fieldValues: <String, String>{},
      participants: <MeetingParticipant>[],
      agendaItems: <AgendaItem>[],
    );

    final resolved = DocumentComposer().compose(
      template: template,
      meeting: meeting,
    );

    expect(resolved.blocks.first.text, 'Öğretmenler Kurulu');
    expect(
      resolved.blocks.last.text,
      'Ayşe Yılmaz başkanlığında 02.12.2026 tarihinde.',
    );
  });

  test('ayrı dinamik alan bloğu gerçek değerle çözülür', () {
    final template = TemplateDocument.empty(page: const TemplatePageSettings())
        .copyWith(
          blocks: const <TemplateBlock>[
            TemplateBlock(
              id: 'field',
              type: TemplateBlockType.field,
              fieldKey: 'TOPLANTI_YERI',
            ),
          ],
        );
    final meeting = const MeetingRecord(
      id: 'meet_field',
      title: 'Alanlı toplantı',
      templateId: null,
      templateVersion: 1,
      meetingType: 'Genel',
      meetingDate: '',
      meetingTime: '',
      location: 'Konferans Salonu',
      chairperson: '',
      secretary: '',
      status: DocumentStatus.draft,
      notes: '',
      fieldValues: <String, String>{},
      participants: <MeetingParticipant>[],
      agendaItems: <AgendaItem>[],
    );

    final resolved = DocumentComposer().compose(
      template: template,
      meeting: meeting,
    );

    expect(resolved.blocks.single.fieldKey, isEmpty);
    expect(resolved.blocks.single.text, 'Konferans Salonu');
  });

  test('belge snapshot kaydedilir ve bağımsız okunur', () async {
    final resolved = TemplateDocument.empty(page: const TemplatePageSettings())
        .copyWith(
          blocks: const <TemplateBlock>[
            TemplateBlock(
              id: 'paragraph',
              type: TemplateBlockType.paragraph,
              text: 'Bağımsız belge içeriği',
            ),
          ],
        );

    final id = await repository.create(
      meetingId: '',
      templateId: '',
      templateVersion: 1,
      templateName: 'Test',
      category: 'Genel',
      title: 'Test Belgesi',
      resolvedDocument: resolved,
      dataSnapshot: <String, Object?>{'meeting': 'test'},
    );

    final loaded = await repository.getResolvedDocument(id);
    expect(loaded, isNotNull);
    expect(loaded!.blocks.single.text, 'Bağımsız belge içeriği');
  });
}
