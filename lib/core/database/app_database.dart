import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'database_migrations.dart';

/// Veritabanı açılışında oluşan yapılandırma hataları.
class AppDatabaseException implements Exception {
  const AppDatabaseException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() =>
      cause == null ? message : '$message (${cause.toString()})';
}

/// SQLite bağlantısını yönetir.
///
/// Tüm veri erişimi repository katmanı üzerinden yapılır; ekranlar
/// doğrudan SQL çalıştırmaz.
class AppDatabase {
  AppDatabase._(this._db, this.path);

  final Database _db;
  final String path;

  static bool _ffiInitialized = false;

  Database get db => _db;

  bool get isOpen => _db.isOpen;

  /// Masaüstünde FFI tabanlı SQLite motorunu hazırlar.
  static void ensureInitialized() {
    if (_ffiInitialized) return;
    sqfliteFfiInit();
    _ffiInitialized = true;
  }

  static Future<AppDatabase> open(String path) async {
    ensureInitialized();
    final Database db = await databaseFactoryFfi.openDatabase(
      path,
      options: _openOptions(),
    );
    return AppDatabase._(db, path);
  }

  /// Testler için bellek içi veritabanı açar.
  static Future<AppDatabase> openInMemory() async {
    ensureInitialized();
    final Database db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: _openOptions(),
    );
    return AppDatabase._(db, inMemoryDatabasePath);
  }

  static OpenDatabaseOptions _openOptions() {
    return OpenDatabaseOptions(
      version: DatabaseMigrations.latestVersion,
      onConfigure: (Database db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        try {
          await db.execute('PRAGMA journal_mode = WAL');
          await db.execute('PRAGMA synchronous = NORMAL');
        } on DatabaseException catch (error) {
          // WAL desteklenmeyen bir ortamda (ör. bazı ağ sürücüleri)
          // uygulama çalışmaya devam eder.
          debugPrint('SQLite WAL etkinleştirilemedi: $error');
        }
      },
      onCreate: (Database db, int version) async {
        await DatabaseMigrations.run(
          db: db,
          fromVersion: 0,
          toVersion: version,
        );
      },
      onUpgrade: (Database db, int oldVersion, int newVersion) async {
        await DatabaseMigrations.run(
          db: db,
          fromVersion: oldVersion,
          toVersion: newVersion,
        );
      },
      onDowngrade: (Database db, int oldVersion, int newVersion) async {
        throw AppDatabaseException(
          'Veritabanı sürümü uygulamadan daha yeni '
          '($oldVersion > $newVersion). Veri kaybını önlemek için '
          'uygulamanın güncel sürümünü kullanın.',
        );
      },
    );
  }

  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) {
    return _db.transaction<T>(action);
  }

  Future<void> close() => _db.close();
}
