import '../../../core/database/app_database.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../shared/models/document_status.dart';
import '../domain/dashboard_snapshot.dart';

/// Ana ekran sayaçlarını ve son belgeleri getirir.
class DashboardRepository {
  DashboardRepository(this._database);

  final AppDatabase _database;

  Future<DashboardSnapshot> load({int recentLimit = 6}) async {
    final List<Map<String, Object?>> countRows = await _database.db.rawQuery('''
          SELECT
            (SELECT COUNT(*) FROM templates) AS template_count,
            (SELECT COUNT(*) FROM templates WHERE is_active = 1)
              AS active_template_count,
            (SELECT COUNT(*) FROM meetings) AS meeting_count,
            (SELECT COUNT(*) FROM documents) AS document_count,
            (SELECT COUNT(*) FROM documents WHERE status = 'draft')
              AS draft_document_count
        ''');

    final Map<String, Object?> counts = countRows.isEmpty
        ? const <String, Object?>{}
        : countRows.first;

    final List<Map<String, Object?>> documentRows = await _database.db.rawQuery(
      '''
      SELECT id, title, category, status, created_at, updated_at
      FROM documents
      ORDER BY updated_at DESC
      LIMIT ?
      ''',
      <Object?>[recentLimit],
    );

    final List<RecentDocument> recentDocuments = documentRows
        .map(_mapRecentDocument)
        .whereType<RecentDocument>()
        .toList(growable: false);

    return DashboardSnapshot(
      templateCount: _intValue(counts['template_count']),
      activeTemplateCount: _intValue(counts['active_template_count']),
      meetingCount: _intValue(counts['meeting_count']),
      documentCount: _intValue(counts['document_count']),
      draftDocumentCount: _intValue(counts['draft_document_count']),
      recentDocuments: recentDocuments,
    );
  }

  RecentDocument? _mapRecentDocument(Map<String, Object?> row) {
    final String? id = row['id'] as String?;
    if (id == null) return null;

    final DateTime? createdAt = AppDateFormatters.tryParse(row['created_at']);
    final DateTime? updatedAt = AppDateFormatters.tryParse(row['updated_at']);
    if (createdAt == null || updatedAt == null) return null;

    return RecentDocument(
      id: id,
      title: (row['title'] as String?) ?? 'Adsız belge',
      category: (row['category'] as String?) ?? '',
      status: DocumentStatus.fromDatabase(row['status']),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  int _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
