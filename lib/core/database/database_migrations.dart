import 'package:sqflite_common/sqlite_api.dart';

import 'database_schema.dart';

/// Tek bir şema sürümünü uygulayan migration.
class DatabaseMigration {
  const DatabaseMigration({
    required this.version,
    required this.name,
    required this.up,
  });

  final int version;
  final String name;
  final Future<void> Function(DatabaseExecutor db) up;
}

/// Sıralı migration kayıtları.
///
/// Yeni bir sürüm eklerken mevcut migration'ları değiştirmeyin; listenin
/// sonuna yeni bir kayıt ekleyin ve `latestVersion` değerini artırın.
abstract final class DatabaseMigrations {
  static const int latestVersion = DatabaseSchema.initialVersion;

  static const List<DatabaseMigration> all = <DatabaseMigration>[
    DatabaseMigration(
      version: 1,
      name: 'initial_schema',
      up: DatabaseSchema.createInitial,
    ),
  ];

  static Future<void> run({
    required DatabaseExecutor db,
    required int fromVersion,
    required int toVersion,
  }) async {
    if (fromVersion >= toVersion) return;

    for (final DatabaseMigration migration in all) {
      final bool shouldRun =
          migration.version > fromVersion && migration.version <= toVersion;
      if (!shouldRun) continue;

      await migration.up(db);
      await db.execute('PRAGMA user_version = ${migration.version}');
    }
  }
}
