import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';

/// Uygulamanın yerel dosya sistemi konumları.
///
/// Veritabanı, yedekler ve varsayılan dışa aktarma klasörü kullanıcı
/// profilinde tutulur; hiçbir veri uzak bir servise gönderilmez.
class AppPaths {
  const AppPaths({
    required this.dataDirectory,
    required this.databaseFile,
    required this.backupDirectory,
    required this.defaultExportDirectory,
  });

  final String dataDirectory;
  final String databaseFile;
  final String backupDirectory;
  final String defaultExportDirectory;

  static Future<AppPaths> resolve() async {
    final Directory supportDirectory = await getApplicationSupportDirectory();
    final Directory documentsDirectory =
        await getApplicationDocumentsDirectory();

    final Directory dataDirectory = Directory(
      p.join(supportDirectory.path, 'data'),
    );
    final Directory backupDirectory = Directory(
      p.join(supportDirectory.path, 'backups'),
    );
    final Directory exportDirectory = Directory(
      p.join(documentsDirectory.path, AppConstants.appName),
    );

    await _ensureDirectory(dataDirectory);
    await _ensureDirectory(backupDirectory);
    await _ensureDirectory(exportDirectory);

    return AppPaths(
      dataDirectory: dataDirectory.path,
      databaseFile: p.join(dataDirectory.path, AppConstants.databaseFileName),
      backupDirectory: backupDirectory.path,
      defaultExportDirectory: exportDirectory.path,
    );
  }

  static Future<void> _ensureDirectory(Directory directory) async {
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
  }
}
