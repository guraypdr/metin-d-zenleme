import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/template_document.dart';
import '../domain/template_summary.dart';

/// Şablonların SQLite üzerindeki tüm okuma/yazma işlemleri.
///
/// `content_json` tek doğruluk kaynağıdır; `template_fields` tablosu
/// sorgulanabilir bir kopya olarak aynı transaction içinde senkronlanır.
class TemplateRepository {
  TemplateRepository(this._database);

  final AppDatabase _database;

  // --- Okuma ---------------------------------------------------------------

  Future<List<TemplateSummary>> list({
    String search = '',
    String? category,
    TemplateSort sort = TemplateSort.updatedDesc,
  }) async {
    final List<Map<String, Object?>> rows = await _database.db.query(
      'templates',
      orderBy: 'updated_at DESC',
    );

    final String foldedSearch = _fold(search.trim());
    final String? foldedCategory = category == null || category.trim().isEmpty
        ? null
        : _fold(category.trim());

    final List<TemplateSummary> summaries = <TemplateSummary>[];
    for (final Map<String, Object?> row in rows) {
      final TemplateSummary? summary = _mapSummary(row);
      if (summary == null) continue;
      if (foldedCategory != null &&
          _fold(summary.displayCategory) != foldedCategory) {
        continue;
      }
      if (foldedSearch.isNotEmpty) {
        final String haystack = _fold(
          '${summary.name} ${summary.description} ${summary.displayCategory}',
        );
        if (!haystack.contains(foldedSearch)) continue;
      }
      summaries.add(summary);
    }

    summaries.sort((TemplateSummary a, TemplateSummary b) {
      switch (sort) {
        case TemplateSort.updatedDesc:
          return b.updatedAt.compareTo(a.updatedAt);
        case TemplateSort.createdDesc:
          return b.createdAt.compareTo(a.createdAt);
        case TemplateSort.nameAsc:
          return _fold(a.name).compareTo(_fold(b.name));
      }
    });
    return summaries;
  }

  Future<List<String>> categories() async {
    final List<Map<String, Object?>> rows = await _database.db.rawQuery(
      'SELECT DISTINCT category FROM templates',
    );
    final Set<String> values = <String>{};
    for (final Map<String, Object?> row in rows) {
      final String category = (row['category'] as String? ?? '').trim();
      values.add(category.isEmpty ? 'Genel' : category);
    }
    final List<String> sorted = values.toList()
      ..sort((String a, String b) => _fold(a).compareTo(_fold(b)));
    return sorted;
  }

  Future<TemplateRecord?> getById(String id) async {
    final List<Map<String, Object?>> rows = await _database.db.query(
      'templates',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final Map<String, Object?> row = rows.first;
    final TemplateSummary? summary = _mapSummary(row);
    if (summary == null) return null;

    final String raw = row['content_json'] as String? ?? '';
    final TemplateDocument? document = TemplateDocument.tryParse(raw);
    if (document == null) {
      throw const TemplateException(
        'Şablon içeriği okunamadı. Kayıt bozulmuş olabilir; lütfen yedekten '
        'geri yükleyin.',
      );
    }
    return TemplateRecord(summary: summary, document: document);
  }

  Future<int> countReferences(String templateId) async {
    final List<Map<String, Object?>> rows = await _database.db.rawQuery(
      '''
      SELECT
        (SELECT COUNT(*) FROM meetings WHERE template_id = ?) AS meetings,
        (SELECT COUNT(*) FROM documents WHERE template_id = ?) AS documents
      ''',
      <Object?>[templateId, templateId],
    );
    if (rows.isEmpty) return 0;
    final int meetings = _intValue(rows.first['meetings']);
    final int documents = _intValue(rows.first['documents']);
    return meetings + documents;
  }

  Future<bool> isNameTaken(String name, {String? excludeId}) async {
    final String candidate = _fold(name.trim());
    if (candidate.isEmpty) return false;
    final List<Map<String, Object?>> rows = await _database.db.query(
      'templates',
      columns: <String>['id', 'name'],
    );
    for (final Map<String, Object?> row in rows) {
      if (excludeId != null && row['id'] == excludeId) continue;
      if (_fold((row['name'] as String? ?? '').trim()) == candidate) {
        return true;
      }
    }
    return false;
  }

  // --- Yazma ---------------------------------------------------------------

  Future<TemplateRecord> create({
    required String name,
    String description = '',
    String category = 'Genel',
    required TemplateDocument document,
    bool isActive = true,
  }) async {
    final String cleanName = _validateName(name);
    if (await isNameTaken(cleanName)) {
      throw const TemplateException('Bu ada sahip bir şablon zaten var.');
    }
    final String id = IdGenerator.newId(prefix: 'tpl');
    final String now = AppDateFormatters.nowForDatabase();
    final String contentJson = document.toJsonString();

    await _database.transaction((Transaction txn) async {
      await txn.insert('templates', <String, Object?>{
        'id': id,
        'name': cleanName,
        'description': description.trim(),
        'category': _cleanCategory(category),
        'content_json': contentJson,
        'version': 1,
        'is_active': isActive ? 1 : 0,
        'created_at': now,
        'updated_at': now,
      });
      await _syncFields(txn, id, document.fields, now);
    });

    return TemplateRecord(
      summary: TemplateSummary(
        id: id,
        name: cleanName,
        description: description.trim(),
        category: _cleanCategory(category),
        version: 1,
        isActive: isActive,
        blockCount: document.blocks.length,
        fieldCount: document.fields.length,
        createdAt: DateTime.parse(now),
        updatedAt: DateTime.parse(now),
      ),
      document: document,
    );
  }

  Future<TemplateRecord> update({
    required String id,
    required String name,
    String description = '',
    String category = 'Genel',
    required TemplateDocument document,
    bool isActive = true,
  }) async {
    final String cleanName = _validateName(name);
    if (await isNameTaken(cleanName, excludeId: id)) {
      throw const TemplateException('Bu ada sahip bir şablon zaten var.');
    }
    final List<Map<String, Object?>> rows = await _database.db.query(
      'templates',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw const TemplateException('Şablon bulunamadı; silinmiş olabilir.');
    }

    final Map<String, Object?> existing = rows.first;
    final String previousJson = existing['content_json'] as String? ?? '';
    final int previousVersion = _intValue(existing['version'], fallback: 1);
    final String contentJson = document.toJsonString();
    final bool contentChanged = previousJson != contentJson;
    final int version = contentChanged ? previousVersion + 1 : previousVersion;
    final String createdAt =
        existing['created_at'] as String? ?? AppDateFormatters.nowForDatabase();
    final String now = AppDateFormatters.nowForDatabase();

    await _database.transaction((Transaction txn) async {
      await txn.update(
        'templates',
        <String, Object?>{
          'name': cleanName,
          'description': description.trim(),
          'category': _cleanCategory(category),
          'content_json': contentJson,
          'version': version,
          'is_active': isActive ? 1 : 0,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      if (contentChanged) {
        await _syncFields(txn, id, document.fields, now);
      }
    });

    return TemplateRecord(
      summary: TemplateSummary(
        id: id,
        name: cleanName,
        description: description.trim(),
        category: _cleanCategory(category),
        version: version,
        isActive: isActive,
        blockCount: document.blocks.length,
        fieldCount: document.fields.length,
        createdAt: DateTime.parse(createdAt),
        updatedAt: DateTime.parse(now),
      ),
      document: document,
    );
  }

  Future<TemplateRecord> duplicate(String id) async {
    final TemplateRecord? source = await getById(id);
    if (source == null) {
      throw const TemplateException('Kopyalanacak şablon bulunamadı.');
    }
    final String name = await uniqueCopyName(source.summary.name);
    return create(
      name: name,
      description: source.summary.description,
      category: source.summary.displayCategory,
      document: source.document.deepCopyWithFreshIds(),
      isActive: false,
    );
  }

  Future<void> delete(String id) async {
    await _database.db.delete(
      'templates',
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<void> setActive(String id, bool isActive) async {
    await _database.db.update(
      'templates',
      <String, Object?>{
        'is_active': isActive ? 1 : 0,
        'updated_at': AppDateFormatters.nowForDatabase(),
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  Future<String> uniqueCopyName(String base) async {
    final String trimmed = base.trim().isEmpty ? 'Adsız Şablon' : base.trim();
    String candidate = '$trimmed (Kopya)';
    int counter = 2;
    while (await isNameTaken(candidate)) {
      candidate = '$trimmed (Kopya $counter)';
      counter++;
      if (counter > 999) break;
    }
    return candidate;
  }

  // --- Yardımcılar ---------------------------------------------------------

  Future<void> _syncFields(
    DatabaseExecutor txn,
    String templateId,
    List<TemplateField> fields,
    String now,
  ) async {
    await txn.delete(
      'template_fields',
      where: 'template_id = ?',
      whereArgs: <Object?>[templateId],
    );
    final Set<String> seen = <String>{};
    final Batch batch = txn.batch();
    int order = 0;
    for (final TemplateField field in fields) {
      final String key = field.key.trim();
      if (key.isEmpty || !seen.add(key)) continue;
      batch.insert('template_fields', <String, Object?>{
        'id': IdGenerator.newId(prefix: 'fld'),
        'template_id': templateId,
        'field_key': key,
        'label': field.label.trim().isEmpty ? key : field.label.trim(),
        'field_type': field.type.id,
        'is_required': field.required ? 1 : 0,
        'default_value': field.defaultValue,
        'description': field.description,
        'options_json': jsonEncode(field.options),
        'sort_order': order,
        'created_at': now,
        'updated_at': now,
      });
      order++;
    }
    await batch.commit(noResult: true);
  }

  TemplateSummary? _mapSummary(Map<String, Object?> row) {
    final String? id = row['id'] as String?;
    if (id == null) return null;
    final DateTime? createdAt = AppDateFormatters.tryParse(row['created_at']);
    final DateTime? updatedAt = AppDateFormatters.tryParse(row['updated_at']);
    final TemplateDocument? document = TemplateDocument.tryParse(
      row['content_json'] as String?,
    );
    return TemplateSummary(
      id: id,
      name: (row['name'] as String? ?? '').trim().isEmpty
          ? 'Adsız Şablon'
          : (row['name']! as String).trim(),
      description: row['description'] as String? ?? '',
      category: row['category'] as String? ?? 'Genel',
      version: _intValue(row['version'], fallback: 1),
      isActive: _intValue(row['is_active']) == 1,
      blockCount: document?.blocks.length ?? 0,
      fieldCount: document?.fields.length ?? 0,
      createdAt: createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  int _intValue(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  String _validateName(String name) {
    final String clean = name.trim();
    if (clean.isEmpty) {
      throw const TemplateException('Şablon adı boş olamaz.');
    }
    if (clean.length > 120) {
      throw const TemplateException(
        'Şablon adı en fazla 120 karakter olabilir.',
      );
    }
    return clean;
  }

  String _cleanCategory(String category) {
    final String clean = category.trim();
    return clean.isEmpty ? 'Genel' : clean;
  }

  /// Türkçe karakterleri ASCII karşılığına indirger; arama ve sıralamada
  /// `İ/ı` sorununu önler.
  static String _fold(String value) {
    const Map<String, String> replacements = <String, String>{
      'ı': 'i',
      'İ': 'i',
      'I': 'i',
      'ş': 's',
      'Ş': 's',
      'ğ': 'g',
      'Ğ': 'g',
      'ü': 'u',
      'Ü': 'u',
      'ö': 'o',
      'Ö': 'o',
      'ç': 'c',
      'Ç': 'c',
    };
    final StringBuffer buffer = StringBuffer();
    for (final int rune in value.runes) {
      final String char = String.fromCharCode(rune);
      buffer.write(replacements[char] ?? char);
    }
    return buffer.toString().toLowerCase();
  }
}
