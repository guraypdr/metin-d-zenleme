import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'package:tutanak_studyosu/core/database/app_database.dart';
import 'package:tutanak_studyosu/core/database/database_migrations.dart';
import 'package:tutanak_studyosu/features/settings/data/settings_repository.dart';
import 'package:tutanak_studyosu/features/settings/domain/app_settings.dart';

void main() {
  setUpAll(AppDatabase.ensureInitialized);

  late AppDatabase database;

  setUp(() async {
    database = await AppDatabase.openInMemory();
  });

  tearDown(() async {
    await database.close();
  });

  test('initial schema bütün tabloları ve sürümü oluşturur', () async {
    final List<Map<String, Object?>> tables = await database.db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name",
    );
    final Set<String> names = tables
        .map((Map<String, Object?> row) => row['name']! as String)
        .toSet();

    expect(
      names,
      containsAll(<String>[
        'templates',
        'template_fields',
        'meetings',
        'meeting_field_values',
        'meeting_participants',
        'agenda_items',
        'participant_opinions',
        'decisions',
        'documents',
        'app_settings',
      ]),
    );
    expect(await database.db.getVersion(), DatabaseMigrations.latestVersion);
  });

  test('foreign key ayarları etkindir', () async {
    final List<Map<String, Object?>> result = await database.db.rawQuery(
      'PRAGMA foreign_keys',
    );
    expect(result.first.values.first, 1);
  });

  test(
    'şablon silindiğinde alanlar silinir, belge ve toplantı korunur',
    () async {
      final String now = DateTime.now().toUtc().toIso8601String();
      await _insertTemplate(database, id: 'tpl_1', now: now);
      await database.db.insert('template_fields', <String, Object?>{
        'id': 'field_1',
        'template_id': 'tpl_1',
        'field_key': 'TARIH',
        'label': 'Tarih',
        'field_type': 'date',
        'created_at': now,
        'updated_at': now,
      });
      await _insertMeeting(
        database,
        id: 'meet_1',
        templateId: 'tpl_1',
        now: now,
      );
      await database.db.insert('documents', <String, Object?>{
        'id': 'doc_1',
        'meeting_id': 'meet_1',
        'template_id': 'tpl_1',
        'title': 'Deneme Tutanağı',
        'content_snapshot': '{}',
        'created_at': now,
        'updated_at': now,
      });

      await database.db.delete(
        'templates',
        where: 'id = ?',
        whereArgs: <Object?>['tpl_1'],
      );

      expect(await _count(database, 'template_fields'), 0);
      expect(await _count(database, 'meetings'), 1);
      expect(await _count(database, 'documents'), 1);

      final Map<String, Object?>? meeting = await _findById(
        database,
        'meetings',
        'meet_1',
      );
      final Map<String, Object?>? document = await _findById(
        database,
        'documents',
        'doc_1',
      );
      expect(meeting?['template_id'], isNull);
      expect(document?['template_id'], isNull);
    },
  );

  test(
    'toplantı silindiğinde ilişkili kayıtlar silinir, belge korunur',
    () async {
      final String now = DateTime.now().toUtc().toIso8601String();
      await _insertMeeting(database, id: 'meet_1', templateId: null, now: now);
      await database.db.insert('meeting_participants', <String, Object?>{
        'id': 'part_1',
        'meeting_id': 'meet_1',
        'name': 'Ayşe Yılmaz',
        'created_at': now,
      });
      await database.db.insert('agenda_items', <String, Object?>{
        'id': 'agenda_1',
        'meeting_id': 'meet_1',
        'title': 'Açılış',
        'created_at': now,
        'updated_at': now,
      });
      await database.db.insert('participant_opinions', <String, Object?>{
        'id': 'op_1',
        'agenda_item_id': 'agenda_1',
        'participant_id': 'part_1',
        'opinion_text': 'Görüş',
        'created_at': now,
      });
      await database.db.insert('decisions', <String, Object?>{
        'id': 'dec_1',
        'agenda_item_id': 'agenda_1',
        'decision_text': 'Karar',
        'created_at': now,
        'updated_at': now,
      });
      await database.db.insert('documents', <String, Object?>{
        'id': 'doc_1',
        'meeting_id': 'meet_1',
        'title': 'Korunacak Belge',
        'content_snapshot': '{}',
        'created_at': now,
        'updated_at': now,
      });

      await database.db.delete(
        'meetings',
        where: 'id = ?',
        whereArgs: <Object?>['meet_1'],
      );

      expect(await _count(database, 'meeting_participants'), 0);
      expect(await _count(database, 'agenda_items'), 0);
      expect(await _count(database, 'participant_opinions'), 0);
      expect(await _count(database, 'decisions'), 0);
      expect(await _count(database, 'documents'), 1);

      final Map<String, Object?>? document = await _findById(
        database,
        'documents',
        'doc_1',
      );
      expect(document?['meeting_id'], isNull);
    },
  );

  test(
    'ayarlar varsayılanlarla yüklenir ve kalıcı olarak kaydedilir',
    () async {
      final SettingsRepository repository = SettingsRepository(database);
      final AppSettings defaults = AppSettings.defaults(
        exportDirectory: 'C:/Belgeler/Tutanak',
      );

      final AppSettings initial = await repository.load(defaults: defaults);
      expect(initial, defaults);

      await repository.save(
        defaults.copyWith(
          pageSize: 'Letter',
          marginTopMm: 25,
          defaultFontFamily: 'Arial',
          showPageNumbers: false,
        ),
      );

      final AppSettings loaded = await repository.load(defaults: defaults);
      expect(loaded.pageSize, 'Letter');
      expect(loaded.marginTopMm, 25);
      expect(loaded.defaultFontFamily, 'Arial');
      expect(loaded.showPageNumbers, isFalse);
      expect(loaded.defaultExportDirectory, defaults.defaultExportDirectory);
    },
  );
}

Future<void> _insertTemplate(
  AppDatabase database, {
  required String id,
  required String now,
}) {
  return database.db.insert('templates', <String, Object?>{
    'id': id,
    'name': 'Test Şablonu',
    'description': '',
    'category': 'Genel',
    'content_json': '{}',
    'version': 1,
    'is_active': 1,
    'created_at': now,
    'updated_at': now,
  });
}

Future<void> _insertMeeting(
  AppDatabase database, {
  required String id,
  required String? templateId,
  required String now,
}) {
  return database.db.insert('meetings', <String, Object?>{
    'id': id,
    'template_id': templateId,
    'title': 'Test Toplantısı',
    'meeting_type': 'Genel',
    'status': 'draft',
    'created_at': now,
    'updated_at': now,
  });
}

Future<int> _count(AppDatabase database, String table) async {
  final List<Map<String, Object?>> rows = await database.db.rawQuery(
    'SELECT COUNT(*) AS total FROM $table',
  );
  return (rows.first['total']! as num).toInt();
}

Future<Map<String, Object?>?> _findById(
  AppDatabase database,
  String table,
  String id,
) async {
  final List<Map<String, Object?>> rows = await database.db.query(
    table,
    where: 'id = ?',
    whereArgs: <Object?>[id],
    limit: 1,
  );
  return rows.isEmpty ? null : rows.first;
}
