import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/date_formatters.dart';
import '../domain/app_settings.dart';

/// `app_settings` tablosuna erişim.
class SettingsRepository {
  SettingsRepository(this._database);

  final AppDatabase _database;

  Future<AppSettings> load({required AppSettings defaults}) async {
    final List<Map<String, Object?>> rows = await _database.db.query(
      'app_settings',
      columns: <String>['key', 'value'],
    );
    final Map<String, String> values = <String, String>{
      for (final Map<String, Object?> row in rows)
        row['key']! as String: row['value']! as String,
    };
    return AppSettings.fromKeyValues(values, defaults: defaults);
  }

  Future<void> save(AppSettings settings) async {
    final String now = AppDateFormatters.nowForDatabase();
    final Batch batch = _database.db.batch();
    for (final MapEntry<String, String> entry
        in settings.toKeyValues().entries) {
      batch.insert('app_settings', <String, Object?>{
        'key': entry.key,
        'value': entry.value,
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }
}
