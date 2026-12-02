import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tutanak_studyosu/app.dart';
import 'package:tutanak_studyosu/core/database/app_database.dart';
import 'package:tutanak_studyosu/core/services/app_paths.dart';
import 'package:tutanak_studyosu/core/services/backup_service.dart';
import 'package:tutanak_studyosu/features/navigation/presentation/app_sidebar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    AppDatabase.ensureInitialized();
    await initializeDateFormatting('tr_TR');
  });

  testWidgets('ana kabuk modüller arasında gezinir', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    late Directory temp;
    late AppDatabase database;
    await tester.runAsync(() async {
      temp = await Directory.systemTemp.createTemp('tutanak_widget_test_');
      database = await AppDatabase.openInMemory();
    });
    addTearDown(() async {
      await tester.runAsync(() async {
        await database.close();
        if (await temp.exists()) await temp.delete(recursive: true);
      });
    });

    final AppPaths paths = AppPaths(
      dataDirectory: temp.path,
      databaseFile: '${temp.path}/tutanak.db',
      backupDirectory: '${temp.path}/backups',
      defaultExportDirectory: temp.path,
    );
    final BackupService backupService = BackupService(
      database: database,
      backupDirectory: paths.backupDirectory,
    );

    await tester.pumpWidget(
      TutanakApp(
        database: database,
        paths: paths,
        backupService: backupService,
      ),
    );
    await _waitForAsyncWork(tester);

    expect(find.text('Genel Bakış'), findsOneWidget);
    expect(find.text('Aktif Şablon'), findsOneWidget);

    final Finder sidebar = find.byType(AppSidebar);
    await tester.tap(
      find.descendant(of: sidebar, matching: find.text('Şablonlar')),
    );
    await _waitForAsyncWork(tester);
    expect(find.text('Şablonlar'), findsWidgets);

    await tester.tap(
      find.descendant(of: sidebar, matching: find.text('Ayarlar')),
    );
    await _waitForAsyncWork(tester);
    expect(find.text('Sayfa düzeni'), findsOneWidget);
    expect(find.text('Tipografi'), findsOneWidget);
  });
}

/// Gerçek SQLite işlemlerinin test ortamında tamamlanmasına izin verir.
Future<void> _waitForAsyncWork(WidgetTester tester) async {
  for (int i = 0; i < 25; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump(const Duration(milliseconds: 50));
  }
}
