import 'package:flutter_test/flutter_test.dart';
import 'package:tutanak_studyosu/core/database/app_database.dart';
import 'package:tutanak_studyosu/features/dashboard/data/dashboard_repository.dart';
import 'package:tutanak_studyosu/shared/models/document_status.dart';

void main() {
  setUpAll(AppDatabase.ensureInitialized);

  late AppDatabase database;

  setUp(() async {
    database = await AppDatabase.openInMemory();
  });

  tearDown(() async {
    await database.close();
  });

  test('sayaçlar ve son belgeler doğru sıralanır', () async {
    final String now = DateTime.now().toUtc().toIso8601String();
    await database.db.insert('templates', <String, Object?>{
      'id': 'tpl_active',
      'name': 'Aktif Şablon',
      'category': 'Genel',
      'content_json': '{}',
      'is_active': 1,
      'created_at': now,
      'updated_at': now,
    });
    await database.db.insert('templates', <String, Object?>{
      'id': 'tpl_passive',
      'name': 'Pasif Şablon',
      'category': 'Genel',
      'content_json': '{}',
      'is_active': 0,
      'created_at': now,
      'updated_at': now,
    });
    await database.db.insert('meetings', <String, Object?>{
      'id': 'meet_1',
      'title': 'Toplantı',
      'meeting_type': 'Genel',
      'status': 'draft',
      'created_at': now,
      'updated_at': now,
    });

    await _insertDocument(
      database,
      id: 'doc_old',
      title: 'Eski Belge',
      status: 'completed',
      updatedAt: DateTime.utc(2026, 1, 1),
    );
    await _insertDocument(
      database,
      id: 'doc_new',
      title: 'Yeni Belge',
      status: 'draft',
      updatedAt: DateTime.utc(2026, 2, 1),
    );

    final DashboardRepository repository = DashboardRepository(database);
    final snapshot = await repository.load();

    expect(snapshot.templateCount, 2);
    expect(snapshot.activeTemplateCount, 1);
    expect(snapshot.meetingCount, 1);
    expect(snapshot.documentCount, 2);
    expect(snapshot.draftDocumentCount, 1);
    expect(snapshot.recentDocuments, hasLength(2));
    expect(snapshot.recentDocuments.first.title, 'Yeni Belge');
    expect(snapshot.recentDocuments.first.status, DocumentStatus.draft);
    expect(snapshot.recentDocuments.last.title, 'Eski Belge');
    expect(snapshot.recentDocuments.last.status, DocumentStatus.completed);
  });
}

Future<void> _insertDocument(
  AppDatabase database, {
  required String id,
  required String title,
  required String status,
  required DateTime updatedAt,
}) {
  final String updated = updatedAt.toIso8601String();
  return database.db.insert('documents', <String, Object?>{
    'id': id,
    'title': title,
    'category': 'Genel',
    'content_snapshot': '{}',
    'status': status,
    'created_at': updated,
    'updated_at': updated,
  });
}
