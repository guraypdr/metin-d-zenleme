import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/database/app_database.dart';
import 'core/services/app_paths.dart';
import 'core/services/backup_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'features/dashboard/data/dashboard_repository.dart';
import 'features/dashboard/presentation/dashboard_controller.dart';
import 'features/navigation/presentation/app_shell.dart';
import 'features/navigation/presentation/navigation_controller.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/settings/domain/app_settings.dart';
import 'features/settings/presentation/settings_controller.dart';
import 'features/meetings/data/meeting_repository.dart';
import 'features/meetings/presentation/meetings_controller.dart';
import 'features/documents/data/document_repository.dart';
import 'features/templates/data/template_repository.dart';
import 'features/templates/presentation/templates_controller.dart';

/// Uygulamanın kök widget'ı ve bağımlılık kapsamı.
class TutanakApp extends StatelessWidget {
  const TutanakApp({
    super.key,
    required this.database,
    required this.paths,
    required this.backupService,
  });

  final AppDatabase database;
  final AppPaths paths;
  final BackupService backupService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppDatabase>.value(value: database),
        Provider<AppPaths>.value(value: paths),
        Provider<BackupService>.value(value: backupService),
        Provider<DashboardRepository>(
          create: (_) => DashboardRepository(database),
        ),
        Provider<SettingsRepository>(
          create: (_) => SettingsRepository(database),
        ),
        Provider<TemplateRepository>(
          create: (_) => TemplateRepository(database),
        ),
        Provider<MeetingRepository>(create: (_) => MeetingRepository(database)),
        Provider<DocumentRepository>(
          create: (_) => DocumentRepository(database),
        ),
        ChangeNotifierProvider<DashboardController>(
          create: (BuildContext context) =>
              DashboardController(context.read<DashboardRepository>())..load(),
        ),
        ChangeNotifierProvider<SettingsController>(
          create: (BuildContext context) => SettingsController(
            repository: context.read<SettingsRepository>(),
            defaults: AppSettings.defaults(
              exportDirectory: paths.defaultExportDirectory,
            ),
          )..load(),
        ),
        ChangeNotifierProvider<TemplatesController>(
          create: (BuildContext context) =>
              TemplatesController(context.read<TemplateRepository>())..load(),
        ),
        ChangeNotifierProvider<MeetingsController>(
          create: (BuildContext context) =>
              MeetingsController(context.read<MeetingRepository>())..load(),
        ),
        ChangeNotifierProvider<NavigationController>(
          create: (_) => NavigationController(),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        locale: const Locale('tr', 'TR'),
        supportedLocales: const <Locale>[Locale('tr', 'TR')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const AppShell(),
      ),
    );
  }
}

/// Veritabanı veya başlangıç yapılandırması başarısız olduğunda gösterilir.
class BootstrapFailureApp extends StatelessWidget {
  const BootstrapFailureApp({super.key, required this.error, this.stackTrace});

  final Object error;
  final StackTrace? stackTrace;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: const Locale('tr', 'TR'),
      supportedLocales: const <Locale>[Locale('tr', 'TR')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xxxl),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.xl),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                    ),
                    child: const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.danger,
                      size: 26,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const Text(
                    'Uygulama başlatılamadı',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Yerel veritabanı açılırken beklenmeyen bir sorun oluştu. '
                    'Verilerinizi korumak için uygulama güvenli biçimde '
                    'durduruldu. Lütfen uygulamayı kapatıp yeniden açın.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: SelectableText(
                      error.toString(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.45,
                        fontFamily: 'Consolas',
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (stackTrace != null)
                    Theme(
                      data: Theme.of(
                        context,
                      ).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: EdgeInsets.zero,
                        title: const Text(
                          'Teknik ayrıntılar',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        children: <Widget>[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: SelectableText(
                              stackTrace.toString(),
                              style: const TextStyle(
                                fontSize: 10.5,
                                height: 1.45,
                                fontFamily: 'Consolas',
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: <Widget>[
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: error.toString()),
                          );
                        },
                        icon: const Icon(Icons.copy_rounded, size: 17),
                        label: const Text('Hatayı kopyala'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilledButton(
                        onPressed: () => exit(0),
                        child: const Text('Uygulamayı kapat'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
