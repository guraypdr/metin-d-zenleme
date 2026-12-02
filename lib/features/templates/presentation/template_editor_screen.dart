import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../../shared/widgets/app_stat_card.dart';
import '../../navigation/presentation/navigation_controller.dart';
import '../../settings/presentation/settings_controller.dart';
import '../data/template_repository.dart';
import '../domain/template_document.dart';
import 'block_catalog.dart';
import 'template_editor_controller.dart';
import 'widgets/editor_canvas.dart';
import 'widgets/editor_properties_panel.dart';
import 'widgets/page_settings_dialog.dart';
import 'widgets/preview_dialog.dart';

/// Düzenleyici oturumunu ve bağımlılıklarını kurar.
class TemplateEditorPage extends StatelessWidget {
  const TemplateEditorPage({super.key, required this.templateId});

  final String? templateId;

  @override
  Widget build(BuildContext context) {
    final SettingsController settings = context.read<SettingsController>();
    final TemplatePageSettings page = TemplatePageSettings(
      size: settings.settings.pageSize,
      marginTopMm: settings.settings.marginTopMm,
      marginRightMm: settings.settings.marginRightMm,
      marginBottomMm: settings.settings.marginBottomMm,
      marginLeftMm: settings.settings.marginLeftMm,
      fontFamily: settings.settings.defaultFontFamily,
      fontSizePt: settings.settings.defaultFontSizePt,
      lineHeight: settings.settings.defaultLineHeight,
      showPageNumbers: settings.settings.showPageNumbers,
    );

    return ChangeNotifierProvider<TemplateEditorController>(
      create: (BuildContext context) => TemplateEditorController(
        repository: context.read<TemplateRepository>(),
        templateId: templateId,
        defaultPage: page,
        defaultCategory: 'Genel',
      )..load(),
      child: const TemplateEditorScreen(),
    );
  }
}

class TemplateEditorScreen extends StatefulWidget {
  const TemplateEditorScreen({super.key});

  @override
  State<TemplateEditorScreen> createState() => _TemplateEditorScreenState();
}

enum _LeaveAction { discard, save }

class _TemplateEditorScreenState extends State<TemplateEditorScreen> {
  bool _showLeftPanel = true;
  bool _showRightPanel = true;
  late final Future<bool> Function() _leaveGuard = _confirmLeave;
  NavigationController? _navigation;
  TemplateEditorController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller = context.read<TemplateEditorController>();
    final NavigationController navigation = context
        .read<NavigationController>();
    if (_navigation != navigation) {
      _navigation?.clearLeaveGuard(_leaveGuard);
      _navigation = navigation;
    }
    navigation.setLeaveGuard(_leaveGuard);
  }

  @override
  void dispose() {
    _navigation?.clearLeaveGuard(_leaveGuard);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TemplateEditorController controller = context
        .watch<TemplateEditorController>();

    if (controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.loadError != null) {
      return _LoadErrorView(
        message: controller.loadError!,
        onRetry: controller.load,
        onBack: () => _navigation?.goToTemplates(),
      );
    }

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): _save,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true):
            controller.undo,
        const SingleActivator(
          LogicalKeyboardKey.keyZ,
          control: true,
          shift: true,
        ): controller.redo,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true):
            controller.redo,
      },
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _EditorTopBar(
              controller: controller,
              showLeftPanel: _showLeftPanel,
              showRightPanel: _showRightPanel,
              onToggleLeft: () =>
                  setState(() => _showLeftPanel = !_showLeftPanel),
              onToggleRight: () =>
                  setState(() => _showRightPanel = !_showRightPanel),
              onBack: () => _navigation?.goToTemplates(),
              onSave: _save,
              onPreview: _preview,
              onPageSettings: _openPageSettings,
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (_showLeftPanel) _EditorLeftPanel(controller: controller),
                  if (_showLeftPanel) const VerticalDivider(width: 1),
                  const Expanded(child: EditorCanvas()),
                  if (_showRightPanel) const VerticalDivider(width: 1),
                  if (_showRightPanel)
                    EditorPropertiesPanel(
                      onOpenPageSettings: _openPageSettings,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final TemplateEditorController? controller = _controller;
    if (controller == null || controller.isSaving) return;
    final bool saved = await controller.save();
    if (!mounted) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (saved) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Şablon kaydedildi · sürüm ${controller.version}'),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(controller.saveError ?? 'Şablon kaydedilemedi.'),
        ),
      );
    }
  }

  Future<void> _preview() async {
    final TemplateEditorController? controller = _controller;
    if (controller == null) return;
    await showTemplatePreviewDialog(
      context,
      document: controller.document,
      templateName: controller.name,
    );
  }

  Future<void> _openPageSettings() async {
    final TemplateEditorController? controller = _controller;
    if (controller == null) return;
    final TemplatePageSettings? next = await showPageSettingsDialog(
      context,
      current: controller.page,
    );
    if (next != null) controller.setPage(next);
  }

  Future<bool> _confirmLeave() async {
    final TemplateEditorController? controller = _controller;
    if (controller == null || !controller.isDirty || controller.isSaving) {
      return true;
    }
    final _LeaveAction? action = await showDialog<_LeaveAction>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Kaydedilmemiş değişiklikler'),
          content: const Text(
            'Bu şablonda kaydedilmemiş değişiklikler var. Ayrılmadan önce '
            'kaydetmek ister misiniz?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(_LeaveAction.discard),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('Kaydetmeden çık'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_LeaveAction.save),
              child: const Text('Kaydet ve çık'),
            ),
          ],
        );
      },
    );

    switch (action) {
      case null:
        return false;
      case _LeaveAction.discard:
        return true;
      case _LeaveAction.save:
        final bool saved = await controller.save();
        if (!saved && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(controller.saveError ?? 'Şablon kaydedilemedi.'),
            ),
          );
        }
        return saved;
    }
  }
}

class _LoadErrorView extends StatelessWidget {
  const _LoadErrorView({
    required this.message,
    required this.onRetry,
    required this.onBack,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppErrorState(message: message, onRetry: onRetry),
              const SizedBox(height: AppSpacing.lg),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: const Text('Şablonlara dön'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorTopBar extends StatelessWidget {
  const _EditorTopBar({
    required this.controller,
    required this.showLeftPanel,
    required this.showRightPanel,
    required this.onToggleLeft,
    required this.onToggleRight,
    required this.onBack,
    required this.onSave,
    required this.onPreview,
    required this.onPageSettings,
  });

  final TemplateEditorController controller;
  final bool showLeftPanel;
  final bool showRightPanel;
  final VoidCallback onToggleLeft;
  final VoidCallback onToggleRight;
  final VoidCallback onBack;
  final VoidCallback onSave;
  final VoidCallback onPreview;
  final VoidCallback onPageSettings;

  @override
  Widget build(BuildContext context) {
    final String title = controller.name.trim().isEmpty
        ? 'Yeni Şablon'
        : controller.name.trim();
    final AppTone statusTone = controller.isDirty
        ? AppTone.warning
        : controller.isNew
        ? AppTone.accent
        : AppTone.success;

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      height: 66,
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: 'Şablonlara dön',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 19),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: <Widget>[
                    AppStatusBadge(
                      label: controller.statusLabel,
                      tone: statusTone,
                      showDot: true,
                    ),
                    if (!controller.isNew) ...<Widget>[
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'v${controller.version}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        controller.category.trim().isEmpty
                            ? 'Genel'
                            : controller.category.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    if (controller.updatedAt != null) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '· ${AppDateFormatters.shortDate(controller.updatedAt!)}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _TopBarIcon(
            icon: Icons.view_sidebar_outlined,
            tooltip: showLeftPanel ? 'Sol paneli gizle' : 'Sol paneli göster',
            selected: showLeftPanel,
            onPressed: onToggleLeft,
          ),
          _TopBarIcon(
            icon: Icons.tune_rounded,
            tooltip: showRightPanel
                ? 'Özellik panelini gizle'
                : 'Özellik panelini göster',
            selected: showRightPanel,
            onPressed: onToggleRight,
          ),
          const SizedBox(width: AppSpacing.xs),
          const SizedBox(
            height: 24,
            child: VerticalDivider(width: 1, thickness: 1),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: 'Geri al (Ctrl+Z)',
            onPressed: controller.canUndo ? controller.undo : null,
            icon: const Icon(Icons.undo_rounded, size: 18),
          ),
          IconButton(
            tooltip: 'Yinele (Ctrl+Shift+Z)',
            onPressed: controller.canRedo ? controller.redo : null,
            icon: const Icon(Icons.redo_rounded, size: 18),
          ),
          const SizedBox(width: AppSpacing.xs),
          OutlinedButton.icon(
            onPressed: onPreview,
            icon: const Icon(Icons.visibility_outlined, size: 16),
            label: const Text('Önizleme'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: 'Sayfa ayarları',
            onPressed: onPageSettings,
            icon: const Icon(Icons.aspect_ratio_outlined, size: 18),
          ),
          const SizedBox(width: AppSpacing.xs),
          FilledButton.icon(
            onPressed: controller.canSave ? onSave : null,
            icon: controller.isSaving
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save_outlined, size: 16),
            label: Text(
              controller.isSaving ? 'Kaydediliyor' : 'Kaydet',
              style: const TextStyle(fontSize: 12.5),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            ),
          ),
          const SizedBox(width: 2),
        ],
      ),
    );
  }
}

class _TopBarIcon extends StatelessWidget {
  const _TopBarIcon({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      color: selected ? AppColors.primary : AppColors.textMuted,
      style: IconButton.styleFrom(
        backgroundColor: selected ? AppColors.primarySoft : Colors.transparent,
      ),
    );
  }
}

class _EditorLeftPanel extends StatelessWidget {
  const _EditorLeftPanel({required this.controller});

  final TemplateEditorController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 244,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              key: ValueKey<String>(
                'name-${controller.templateId}-${controller.revision}',
              ),
              initialValue: controller.name,
              style: const TextStyle(fontSize: 12.5, height: 1.4),
              decoration: const InputDecoration(
                labelText: 'Şablon adı',
                hintText: 'Örn. BEP Geliştirme Birimi',
                isDense: true,
              ),
              onChanged: controller.setName,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: ValueKey<String>(
                'category-${controller.templateId}-${controller.revision}',
              ),
              initialValue: controller.category,
              style: const TextStyle(fontSize: 12.5, height: 1.4),
              decoration: InputDecoration(
                labelText: 'Kategori',
                hintText: 'Genel',
                isDense: true,
                suffixIcon: PopupMenuButton<String>(
                  tooltip: 'Önerilen kategoriler',
                  icon: const Icon(Icons.expand_more_rounded, size: 18),
                  onSelected: controller.setCategory,
                  itemBuilder: (BuildContext context) {
                    return AppConstants.templateCategories
                        .map(
                          (String value) => PopupMenuItem<String>(
                            value: value,
                            child: Text(
                              value,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                        )
                        .toList(growable: false);
                  },
                ),
              ),
              onChanged: controller.setCategory,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              key: ValueKey<String>(
                'description-${controller.templateId}-${controller.revision}',
              ),
              initialValue: controller.description,
              minLines: 2,
              maxLines: 4,
              style: const TextStyle(fontSize: 12, height: 1.4),
              decoration: const InputDecoration(
                labelText: 'Açıklama',
                hintText: 'Kısa bir açıklama (isteğe bağlı)',
                alignLabelWithHint: true,
                isDense: true,
              ),
              onChanged: controller.setDescription,
            ),
            const SizedBox(height: AppSpacing.xs),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Aktif şablon', style: TextStyle(fontSize: 12)),
              subtitle: const Text(
                'Yeni toplantılarda listelenir',
                style: TextStyle(fontSize: 10, color: AppColors.textMuted),
              ),
              value: controller.isActive,
              onChanged: controller.setActive,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Divider(),
            ),
            const Text(
              'BLOKLAR',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Sayfaya eklemek için bir blok seçin.',
              style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final BlockCatalogEntry entry in BlockCatalog.entries)
                  _PaletteTile(
                    entry: entry,
                    onTap: () => _addBlock(context, entry),
                  ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Divider(),
            ),
            _FieldManager(controller: controller),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Divider(),
            ),
            _PageSummaryCard(controller: controller),
          ],
        ),
      ),
    );
  }

  void _addBlock(BuildContext context, BlockCatalogEntry entry) {
    if (!entry.available) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('“${entry.label}” bloğu Aşama 4’te etkinleşecek.'),
        ),
      );
      return;
    }
    controller.addBlock(entry.type);
  }
}

class _FieldManager extends StatelessWidget {
  const _FieldManager({required this.controller});

  final TemplateEditorController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'DİNAMİK ALANLAR',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Alan ekle',
              onPressed: controller.addField,
              icon: const Icon(Icons.add_rounded, size: 16),
              style: IconButton.styleFrom(
                minimumSize: const Size(28, 28),
                maximumSize: const Size(28, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        if (controller.fields.isEmpty)
          const Text(
            'Henüz dinamik alan tanımlanmamış.',
            style: TextStyle(fontSize: 10.5, color: AppColors.textMuted),
          )
        else
          for (final TemplateField field in controller.fields)
            _FieldTile(field: field, controller: controller),
      ],
    );
  }
}

class _FieldTile extends StatefulWidget {
  const _FieldTile({required this.field, required this.controller});

  final TemplateField field;
  final TemplateEditorController controller;

  @override
  State<_FieldTile> createState() => _FieldTileState();
}

class _FieldTileState extends State<_FieldTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final TemplateField field = widget.field;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.data_object_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          field.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          field.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextFormField(
                    key: ValueKey<String>('field-label-${field.key}'),
                    initialValue: field.label,
                    decoration: const InputDecoration(
                      labelText: 'Görünen ad',
                      isDense: true,
                    ),
                    onChanged: (String value) {
                      widget.controller.updateField(
                        field.copyWith(label: value),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: ValueKey<String>('field-key-${field.key}'),
                    initialValue: field.key,
                    decoration: const InputDecoration(
                      labelText: 'Teknik anahtar',
                      isDense: true,
                    ),
                    onFieldSubmitted: (String value) {
                      final String? error = widget.controller.setFieldKey(
                        field.key,
                        value,
                      );
                      if (error != null && context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(error)));
                      }
                    },
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<TemplateFieldType>(
                    initialValue: field.type,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Alan türü',
                      isDense: true,
                    ),
                    items: <DropdownMenuItem<TemplateFieldType>>[
                      for (final TemplateFieldType type
                          in TemplateFieldType.values)
                        DropdownMenuItem<TemplateFieldType>(
                          value: type,
                          child: Text(_fieldTypeLabel(type)),
                        ),
                    ],
                    onChanged: (TemplateFieldType? value) {
                      if (value != null) {
                        widget.controller.updateField(
                          field.copyWith(type: value),
                        );
                      }
                    },
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text(
                      'Zorunlu',
                      style: TextStyle(fontSize: 10.5),
                    ),
                    value: field.required,
                    onChanged: (bool value) {
                      widget.controller.updateField(
                        field.copyWith(required: value),
                      );
                    },
                  ),
                  TextFormField(
                    key: ValueKey<String>('field-default-${field.key}'),
                    initialValue: field.defaultValue ?? '',
                    decoration: const InputDecoration(
                      labelText: 'Varsayılan değer',
                      isDense: true,
                    ),
                    onChanged: (String value) {
                      widget.controller.updateField(
                        field.copyWith(
                          defaultValue: value,
                          clearDefault: value.trim().isEmpty,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    key: ValueKey<String>('field-description-${field.key}'),
                    initialValue: field.description,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Yardımcı açıklama',
                      isDense: true,
                    ),
                    onChanged: (String value) {
                      widget.controller.updateField(
                        field.copyWith(description: value),
                      );
                    },
                  ),
                  if (field.type == TemplateFieldType.select ||
                      field.type == TemplateFieldType.multiSelect)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: TextFormField(
                        key: ValueKey<String>('field-options-${field.key}'),
                        initialValue: field.options.join(', '),
                        decoration: const InputDecoration(
                          labelText: 'Seçenekler (virgülle ayırın)',
                          isDense: true,
                        ),
                        onChanged: (String value) {
                          widget.controller.updateField(
                            field.copyWith(
                              options: value
                                  .split(',')
                                  .map((String item) => item.trim())
                                  .where((String item) => item.isNotEmpty)
                                  .toList(growable: false),
                            ),
                          );
                        },
                      ),
                    ),
                  TextButton.icon(
                    onPressed: () => widget.controller.deleteField(field.key),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 14,
                      color: AppColors.danger,
                    ),
                    label: const Text(
                      'Alanı sil',
                      style: TextStyle(fontSize: 10.5, color: AppColors.danger),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _fieldTypeLabel(TemplateFieldType type) {
    return switch (type) {
      TemplateFieldType.shortText => 'Kısa metin',
      TemplateFieldType.longText => 'Uzun metin',
      TemplateFieldType.date => 'Tarih',
      TemplateFieldType.time => 'Saat',
      TemplateFieldType.number => 'Sayı',
      TemplateFieldType.select => 'Tekli seçim',
      TemplateFieldType.multiSelect => 'Çoklu seçim',
      TemplateFieldType.boolean => 'Evet / Hayır',
      TemplateFieldType.person => 'Kişi',
      TemplateFieldType.student => 'Öğrenci',
      TemplateFieldType.autoText => 'Otomatik metin',
    };
  }
}

class _PaletteTile extends StatelessWidget {
  const _PaletteTile({required this.entry, required this.onTap});

  final BlockCatalogEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool enabled = entry.available;
    return Tooltip(
      message: entry.description,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Container(
            width: 102,
            height: 58,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: enabled ? AppColors.surface : AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(
                color: enabled ? AppColors.border : AppColors.border,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  enabled ? entry.icon : Icons.lock_outline_rounded,
                  size: 17,
                  color: enabled ? AppColors.primary : AppColors.textMuted,
                ),
                const SizedBox(height: 4),
                Text(
                  entry.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: enabled
                        ? AppColors.textSecondary
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PageSummaryCard extends StatelessWidget {
  const _PageSummaryCard({required this.controller});

  final TemplateEditorController controller;

  @override
  Widget build(BuildContext context) {
    final TemplatePageSettings page = controller.page;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.description_outlined,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${page.size} · ${page.landscape ? 'Yatay' : 'Dikey'}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Kenar: ${_mm(page.marginTopMm)} / ${_mm(page.marginRightMm)} / '
            '${_mm(page.marginBottomMm)} / ${_mm(page.marginLeftMm)} mm',
            style: const TextStyle(
              fontSize: 10,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            '${page.fontFamily} · ${_pt(page.fontSizePt)} pt · '
            '${page.lineHeight.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 10,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            '${controller.blocks.length} blok · '
            '${controller.fields.length} alan',
            style: const TextStyle(
              fontSize: 10,
              height: 1.45,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  String _mm(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(1);

  String _pt(double value) => value == value.roundToDouble()
      ? value.round().toString()
      : value.toStringAsFixed(1);
}
