import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/app_paths.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/services/desktop_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_info_banner.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/app_stat_card.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../../shared/widgets/app_surface.dart';
import '../domain/app_settings.dart';
import 'settings_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  AppSettings? _draft;

  @override
  Widget build(BuildContext context) {
    final SettingsController controller = context.watch<SettingsController>();
    final AppPaths paths = context.read<AppPaths>();

    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    _draft ??= controller.settings;
    final AppSettings draft = _draft!;
    final bool isDirty = draft != controller.settings;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                AppPageHeader(
                  title: 'Ayarlar',
                  subtitle:
                      'Belge görünümü, dışa aktarma ve veri güvenliği '
                      'tercihlerinizi yönetin.',
                  badge: isDirty
                      ? const AppStatusBadge(
                          label: 'Kaydedilmedi',
                          tone: AppTone.warning,
                        )
                      : null,
                  actions: <Widget>[
                    FilledButton.icon(
                      onPressed: controller.isSaving || !isDirty ? null : _save,
                      icon: controller.isSaving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: Text(
                        controller.isSaving ? 'Kaydediliyor' : 'Kaydet',
                      ),
                    ),
                  ],
                ),
                if (controller.errorMessage != null) ...<Widget>[
                  AppErrorState(
                    message: controller.errorMessage!,
                    onRetry: controller.load,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                ],
                _SettingsSection(
                  icon: Icons.aspect_ratio_outlined,
                  title: 'Sayfa düzeni',
                  description:
                      'Yeni şablonlarda kullanılacak varsayılan sayfa boyutu ve '
                      'kenar boşlukları.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SizedBox(
                        width: 320,
                        child: DropdownButtonFormField<String>(
                          initialValue: draft.pageSize,
                          decoration: const InputDecoration(
                            labelText: 'Sayfa boyutu',
                          ),
                          items: AppConstants.pageSizes
                              .map(
                                (String size) => DropdownMenuItem<String>(
                                  value: size,
                                  child: Text(_pageSizeLabel(size)),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: (String? value) {
                            if (value == null) return;
                            setState(() {
                              _draft = draft.copyWith(pageSize: value);
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        'Kenar boşlukları',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      LayoutBuilder(
                        builder:
                            (BuildContext context, BoxConstraints constraints) {
                              final bool wide = constraints.maxWidth >= 620;
                              final double width = wide
                                  ? (constraints.maxWidth - AppSpacing.lg) / 2
                                  : constraints.maxWidth;
                              return Wrap(
                                spacing: AppSpacing.lg,
                                runSpacing: AppSpacing.md,
                                children: <Widget>[
                                  SizedBox(
                                    width: width,
                                    child: _NumberField(
                                      label: 'Üst',
                                      initialValue: draft.marginTopMm,
                                      onChanged: (double value) => setState(() {
                                        _draft = draft.copyWith(
                                          marginTopMm: value,
                                        );
                                      }),
                                    ),
                                  ),
                                  SizedBox(
                                    width: width,
                                    child: _NumberField(
                                      label: 'Alt',
                                      initialValue: draft.marginBottomMm,
                                      onChanged: (double value) => setState(() {
                                        _draft = draft.copyWith(
                                          marginBottomMm: value,
                                        );
                                      }),
                                    ),
                                  ),
                                  SizedBox(
                                    width: width,
                                    child: _NumberField(
                                      label: 'Sol',
                                      initialValue: draft.marginLeftMm,
                                      onChanged: (double value) => setState(() {
                                        _draft = draft.copyWith(
                                          marginLeftMm: value,
                                        );
                                      }),
                                    ),
                                  ),
                                  SizedBox(
                                    width: width,
                                    child: _NumberField(
                                      label: 'Sağ',
                                      initialValue: draft.marginRightMm,
                                      onChanged: (double value) => setState(() {
                                        _draft = draft.copyWith(
                                          marginRightMm: value,
                                        );
                                      }),
                                    ),
                                  ),
                                ],
                              );
                            },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                _SettingsSection(
                  icon: Icons.text_fields_rounded,
                  title: 'Tipografi',
                  description:
                      'Belge metinlerinin varsayılan yazı tipi, boyutu ve satır '
                      'aralığı.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      LayoutBuilder(
                        builder:
                            (BuildContext context, BoxConstraints constraints) {
                              final bool wide = constraints.maxWidth >= 620;
                              final double width = wide
                                  ? (constraints.maxWidth - AppSpacing.lg) / 2
                                  : constraints.maxWidth;
                              return Wrap(
                                spacing: AppSpacing.lg,
                                runSpacing: AppSpacing.md,
                                children: <Widget>[
                                  SizedBox(
                                    width: width,
                                    child: DropdownButtonFormField<String>(
                                      initialValue: draft.defaultFontFamily,
                                      decoration: const InputDecoration(
                                        labelText: 'Yazı tipi',
                                      ),
                                      items: AppConstants.fontFamilies
                                          .map(
                                            (String font) =>
                                                DropdownMenuItem<String>(
                                                  value: font,
                                                  child: Text(font),
                                                ),
                                          )
                                          .toList(growable: false),
                                      onChanged: (String? value) {
                                        if (value == null) return;
                                        setState(() {
                                          _draft = draft.copyWith(
                                            defaultFontFamily: value,
                                          );
                                        });
                                      },
                                    ),
                                  ),
                                  SizedBox(
                                    width: width,
                                    child: DropdownButtonFormField<double>(
                                      initialValue: draft.defaultFontSizePt,
                                      decoration: const InputDecoration(
                                        labelText: 'Yazı boyutu',
                                      ),
                                      items:
                                          const <double>[
                                                9,
                                                10,
                                                10.5,
                                                11,
                                                12,
                                                14,
                                                16,
                                                18,
                                              ]
                                              .map(
                                                (
                                                  double size,
                                                ) => DropdownMenuItem<double>(
                                                  value: size,
                                                  child: Text(
                                                    '${_formatNumber(size)} pt',
                                                  ),
                                                ),
                                              )
                                              .toList(growable: false),
                                      onChanged: (double? value) {
                                        if (value == null) return;
                                        setState(() {
                                          _draft = draft.copyWith(
                                            defaultFontSizePt: value,
                                          );
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              );
                            },
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Row(
                        children: <Widget>[
                          const Expanded(
                            child: Text(
                              'Satır aralığı',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            _formatNumber(draft.defaultLineHeight),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        value: draft.defaultLineHeight.clamp(1, 2.5),
                        min: 1,
                        max: 2.5,
                        divisions: 30,
                        label: _formatNumber(draft.defaultLineHeight),
                        onChanged: (double value) {
                          setState(() {
                            _draft = draft.copyWith(
                              defaultLineHeight:
                                  (value * 10).roundToDouble() / 10,
                            );
                          });
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _TypographyPreview(settings: draft),
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Sayfa numaraları',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: const Text(
                            'Dışa aktarılan belgelerin alt bilgisine sayfa '
                            'numarası eklenir.',
                            style: TextStyle(fontSize: 11.5),
                          ),
                          value: draft.showPageNumbers,
                          onChanged: (bool value) {
                            setState(() {
                              _draft = draft.copyWith(showPageNumbers: value);
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                _SettingsSection(
                  icon: Icons.folder_outlined,
                  title: 'Dışa aktarma',
                  description:
                      'Word ve PDF dosyalarının varsayılan olarak kaydedileceği '
                      'klasör.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _PathBox(
                        path: draft.defaultExportDirectory,
                        icon: Icons.folder_open_outlined,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: <Widget>[
                          OutlinedButton.icon(
                            onPressed: _pickExportDirectory,
                            icon: const Icon(
                              Icons.drive_folder_upload_outlined,
                              size: 18,
                            ),
                            label: const Text('Klasör değiştir'),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _draft = draft.copyWith(
                                  defaultExportDirectory:
                                      paths.defaultExportDirectory,
                                );
                              });
                            },
                            icon: const Icon(
                              Icons.restart_alt_rounded,
                              size: 17,
                            ),
                            label: const Text('Varsayılana dön'),
                          ),
                          TextButton.icon(
                            onPressed: () => DesktopLauncher.openDirectory(
                              draft.defaultExportDirectory,
                            ),
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 16,
                            ),
                            label: const Text('Klasörü aç'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const AppInfoBanner(
                        message:
                            'Word ve PDF çıktıları A4 sayfa düzeninde, Türkçe '
                            'karakterleri koruyacak biçimde üretilecek. Dışa '
                            'aktarma motoru Aşama 7\'de etkinleştirilecek.',
                        icon: Icons.ios_share_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                _SettingsSection(
                  icon: Icons.storage_outlined,
                  title: 'Veri ve yedekleme',
                  description:
                      'Tüm şablonlar, toplantılar ve belgeler bu cihazdaki '
                      'SQLite veritabanında saklanır.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const AppSectionHeader(
                        title: 'Veritabanı konumu',
                        subtitle:
                            'Uygulama verileri bu dosyada tutulur. Yedekler '
                            'otomatik olarak ayrı bir klasöre alınır.',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _PathBox(
                        path: paths.databaseFile,
                        icon: Icons.storage_outlined,
                        selectable: true,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _BackupCard(backupDirectory: paths.backupDirectory),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final SettingsController controller = context.read<SettingsController>();
    final bool saved = await controller.save(_draft!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Ayarlar kaydedildi.'
              : 'Ayarlar kaydedilemedi. Ayrıntılar ekranda gösteriliyor.',
        ),
      ),
    );
  }

  Future<void> _pickExportDirectory() async {
    final String? selected = await getDirectoryPath(
      initialDirectory: _draft!.defaultExportDirectory,
      confirmButtonText: 'Bu klasörü seç',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _draft = _draft!.copyWith(defaultExportDirectory: selected);
    });
  }

  static String _pageSizeLabel(String size) {
    switch (size) {
      case 'A4':
        return 'A4 · 210 × 297 mm';
      case 'Letter':
        return 'Letter · 216 × 279 mm';
      default:
        return size;
    }
  }

  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(1).replaceAll('.', ',');
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.description,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, size: 19, color: AppColors.primary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.45,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const Divider(),
          const SizedBox(height: AppSpacing.xl),
          child,
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.initialValue,
    required this.onChanged,
  });

  final String label;
  final double initialValue;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: _formatNumber(initialValue),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, suffixText: 'mm'),
      validator: (String? value) {
        final double? parsed = _parse(value);
        if (parsed == null || parsed < 5 || parsed > 60) {
          return '5 ile 60 mm arasında bir değer girin.';
        }
        return null;
      },
      onChanged: (String value) {
        final double? parsed = _parse(value);
        if (parsed != null && parsed >= 5 && parsed <= 60) {
          onChanged(parsed);
        }
      },
    );
  }

  static double? _parse(String? value) {
    if (value == null) return null;
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(1).replaceAll('.', ',');
  }
}

class _TypographyPreview extends StatelessWidget {
  const _TypographyPreview({required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'ÖRNEK BELGE METNİ',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: AppColors.textMuted,
              fontFamily: settings.defaultFontFamily,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Toplantı, belirlenen gündem maddeleri doğrultusunda '
            'gerçekleştirilmiş ve alınan kararlar tutanağa geçirilmiştir.',
            style: TextStyle(
              fontSize: settings.defaultFontSizePt,
              height: settings.defaultLineHeight,
              fontFamily: settings.defaultFontFamily,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${_SettingsScreenState._formatNumber(settings.defaultFontSizePt)} pt · '
            '${_SettingsScreenState._formatNumber(settings.defaultLineHeight)} satır aralığı',
            style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _PathBox extends StatelessWidget {
  const _PathBox({
    required this.path,
    required this.icon,
    this.selectable = false,
  });

  final String path;
  final IconData icon;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final Widget text = selectable
        ? SelectableText(
            path,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          )
        : Text(
            path,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 17, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: text),
        ],
      ),
    );
  }
}

class _BackupCard extends StatefulWidget {
  const _BackupCard({required this.backupDirectory});

  final String backupDirectory;

  @override
  State<_BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<_BackupCard> {
  List<File>? _backups;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    final BackupService service = context.read<BackupService>();
    final List<File> backups = await service.listBackups();
    if (!mounted) return;
    setState(() => _backups = backups);
  }

  Future<void> _createBackup() async {
    if (_creating) return;
    setState(() => _creating = true);
    final BackupService service = context.read<BackupService>();
    try {
      final String path = await service.createBackup(reason: 'manual');
      await _loadBackups();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Yedek oluşturuldu: ${p.basename(path)}')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Yedek oluşturulamadı: $error')));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<File>? backups = _backups;
    String subtitle;
    if (backups == null) {
      subtitle = 'Yedekler kontrol ediliyor...';
    } else if (backups.isEmpty) {
      subtitle = 'Henüz yedek alınmadı.';
    } else {
      final File latest = backups.first;
      subtitle =
          '${backups.length} yedek · Son yedek: ${AppDateFormatters.dateTime(latest.lastModifiedSync())}';
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: <Widget>[
          SizedBox(
            width: 360,
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.cloud_done_outlined,
                    size: 19,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Yerel yedekler',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              OutlinedButton.icon(
                onPressed: () =>
                    DesktopLauncher.openDirectory(widget.backupDirectory),
                icon: const Icon(Icons.folder_open_outlined, size: 17),
                label: const Text('Klasörü aç'),
              ),
              FilledButton.icon(
                onPressed: _creating ? null : _createBackup,
                icon: _creating
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.backup_outlined, size: 17),
                label: Text(_creating ? 'Alınıyor' : 'Yedek al'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
