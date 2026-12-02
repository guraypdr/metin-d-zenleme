import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;

import '../constants/app_constants.dart';
import '../database/app_database.dart';

/// Tutarlı SQLite yedekleri üretir.
///
/// Açık bir veritabanı dosyasını kopyalamak yerine `VACUUM INTO` kullanılır;
/// böylece WAL içeriği de yedeğe dahil edilir ve yarım yazılmış sayfalar
/// kopyalanmaz.
class BackupService {
  BackupService({required AppDatabase database, required this.backupDirectory})
    : _database = database;

  final AppDatabase _database;
  final String backupDirectory;

  static final DateFormat _fileStamp = DateFormat(
    'yyyyMMdd_HHmmss_SSS',
    'en_US',
  );

  Future<String> createBackup({String reason = 'manual'}) async {
    final Directory directory = Directory(backupDirectory);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final String stamp = _fileStamp.format(DateTime.now());
    final String safeReason = reason.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final String fileName =
        '${AppConstants.backupFilePrefix}${stamp}_$safeReason.db';
    final String targetPath = p.join(directory.path, fileName);

    // Yol tek tırnak içeren bir kullanıcı adı içerebilir.
    final String escapedPath = targetPath.replaceAll("'", "''");
    await _database.db.execute("VACUUM INTO '$escapedPath'");
    await _pruneOldBackups(directory);
    return targetPath;
  }

  /// Günde en fazla bir otomatik yedek alır. Hata durumunda uygulamayı
  /// durdurmaz; yalnızca hata kaydı bırakır.
  Future<String?> createDailyBackupIfNeeded() async {
    try {
      final Directory directory = Directory(backupDirectory);
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final List<File> backups = await _backupFiles(directory);
      if (backups.isNotEmpty) {
        final DateTime lastModified = (await backups.first.stat()).modified;
        final DateTime now = DateTime.now();
        final bool createdToday =
            lastModified.year == now.year &&
            lastModified.month == now.month &&
            lastModified.day == now.day;
        if (createdToday) return null;
      }

      return await createBackup(reason: 'auto');
    } catch (error, stackTrace) {
      debugPrint('Otomatik yedek alınamadı: $error\n$stackTrace');
      return null;
    }
  }

  Future<List<File>> listBackups() async {
    final Directory directory = Directory(backupDirectory);
    if (!await directory.exists()) return const <File>[];
    return _backupFiles(directory);
  }

  Future<List<File>> _backupFiles(Directory directory) async {
    final List<FileSystemEntity> entities = await directory.list().toList();
    final List<File> files = entities
        .whereType<File>()
        .where(
          (File file) =>
              p.basename(file.path).startsWith(AppConstants.backupFilePrefix),
        )
        .toList();
    files.sort((File a, File b) => b.path.compareTo(a.path));
    return files;
  }

  Future<void> _pruneOldBackups(Directory directory) async {
    final List<File> backups = await _backupFiles(directory);
    if (backups.length <= AppConstants.maxAutomaticBackups) return;

    for (final File file in backups.skip(AppConstants.maxAutomaticBackups)) {
      try {
        await file.delete();
      } catch (error) {
        debugPrint('Eski yedek silinemedi (${file.path}): $error');
      }
    }
  }
}
