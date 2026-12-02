import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/id_generator.dart';
import '../../../shared/models/document_status.dart';
import '../../templates/domain/template_document.dart';
import '../domain/document_record.dart';

class DocumentRepository {
  DocumentRepository(this._database);
  final AppDatabase _database;

  Future<List<DocumentSummary>> list({String search = ''}) async {
    final rows = await _database.db.query(
      'documents',
      orderBy: 'updated_at DESC',
    );
    final query = search.trim().toLowerCase();
    final output = <DocumentSummary>[];
    for (final row in rows) {
      final id = row['id'] as String?;
      if (id == null) continue;
      final created = AppDateFormatters.tryParse(row['created_at']);
      final updated = AppDateFormatters.tryParse(row['updated_at']);
      if (created == null || updated == null) continue;
      final title = row['title'] as String? ?? 'Adsız belge';
      final category = row['category'] as String? ?? '';
      if (query.isNotEmpty &&
          !'$title $category'.toLowerCase().contains(query)) {
        continue;
      }
      output.add(
        DocumentSummary(
          id: id,
          title: title,
          category: category,
          status: DocumentStatus.fromDatabase(row['status']),
          createdAt: created,
          updatedAt: updated,
        ),
      );
    }
    return output;
  }

  Future<String> create({
    String? meetingId,
    String? templateId,
    required int templateVersion,
    required String templateName,
    required String category,
    required String title,
    required TemplateDocument resolvedDocument,
    required Map<String, Object?> dataSnapshot,
  }) async {
    final id = IdGenerator.newId(prefix: 'doc');
    final now = AppDateFormatters.nowForDatabase();
    await _database.transaction((Transaction txn) async {
      await txn.insert('documents', <String, Object?>{
        'id': id,
        'meeting_id': meetingId?.isEmpty == true ? null : meetingId,
        'template_id': templateId?.isEmpty == true ? null : templateId,
        'template_version': templateVersion,
        'template_name': templateName,
        'category': category,
        'title': title,
        'content_snapshot': jsonEncode(resolvedDocument.toJson()),
        'data_snapshot': jsonEncode(dataSnapshot),
        'template_snapshot': jsonEncode(resolvedDocument.toJson()),
        'status': 'draft',
        'created_at': now,
        'updated_at': now,
      });
    });
    return id;
  }

  Future<TemplateDocument?> getResolvedDocument(String id) async {
    final rows = await _database.db.query(
      'documents',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['content_snapshot'] as String?;
    if (raw == null || raw.isEmpty) return null;
    try {
      return TemplateDocument.parse(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> updateSnapshot({
    required String id,
    required TemplateDocument resolvedDocument,
  }) async {
    await _database.db.update(
      'documents',
      <String, Object?>{
        'content_snapshot': jsonEncode(resolvedDocument.toJson()),
        'updated_at': AppDateFormatters.nowForDatabase(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> delete(String id) async {
    await _database.db.delete(
      'documents',
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }
}
