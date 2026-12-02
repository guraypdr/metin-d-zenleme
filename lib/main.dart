import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'core/services/app_paths.dart';
import 'core/services/backup_service.dart';
import 'core/services/desktop_window_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Yakalanmayan Flutter hatası: ${details.exception}');
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('Yakalanmayan platform hatası: $error\n$stack');
    return true;
  };

  await _bootstrap();
}

Future<void> _bootstrap() async {
  try {
    await initializeDateFormatting('tr_TR');
    await DesktopWindowService.configure();

    final AppPaths paths = await AppPaths.resolve();
    final AppDatabase database = await AppDatabase.open(paths.databaseFile);
    final BackupService backupService = BackupService(
      database: database,
      backupDirectory: paths.backupDirectory,
    );

    runApp(
      TutanakApp(
        database: database,
        paths: paths,
        backupService: backupService,
      ),
    );

    // Günlük yedek uygulamanın açılışını bekletmez.
    unawaited(backupService.createDailyBackupIfNeeded());
  } catch (error, stackTrace) {
    debugPrint('Uygulama başlatılamadı: $error\n$stackTrace');
    runApp(BootstrapFailureApp(error: error, stackTrace: stackTrace));
  }
}
