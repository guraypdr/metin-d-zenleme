import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:tutanak_studyosu/core/database/app_database.dart';
import 'package:tutanak_studyosu/core/services/backup_service.dart';

void main() {
  setUpAll(AppDatabase.ensureInitialized);

  test('VACUUM INTO ile tutarlı ve açılabilir yedek üretir', () async {
    final Directory temp = await Directory.systemTemp.createTemp(
      'tutanak_backup_test_',
    );
    final AppDatabase database = await AppDatabase.open(
      p.join(temp.path, 'test.db'),
    );
    final BackupService service = BackupService(
      database: database,
      backupDirectory: p.join(temp.path, 'backups'),
    );

    final String now = DateTime.now().toUtc().toIso8601String();
    await database.db.insert('app_settings', <String, Object?>{
      'key': 'page_size',
      'value': 'A4',
      'updated_at': now,
    });

    final String backupPath = await service.createBackup(reason: 'test');
    final File backupFile = File(backupPath);
    expect(await backupFile.exists(), isTrue);
    expect(await backupFile.length(), greaterThan(0));

    final AppDatabase backupDatabase = await AppDatabase.open(backupPath);
    final List<Map<String, Object?>> rows = await backupDatabase.db.query(
      'app_settings',
    );
    expect(rows, hasLength(1));
    expect(rows.first['value'], 'A4');
    await backupDatabase.close();

    final List<File> backups = await service.listBackups();
    expect(backups, hasLength(1));

    await database.close();
    await temp.delete(recursive: true);
  });
}
