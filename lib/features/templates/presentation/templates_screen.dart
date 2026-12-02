import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_stat_card.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../navigation/presentation/navigation_controller.dart';
import '../data/template_repository.dart';
import '../domain/template_summary.dart';
import 'templates_controller.dart';
import 'widgets/preview_dialog.dart';

/// Şablon kütüphanesi: arama, filtreleme, kopyalama, silme ve aktiflik.
class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TemplatesController controller = context.watch<TemplatesController>();
    final NavigationController navigation = context
        .read<NavigationController>();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppConstants.contentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppPageHeader(
                title: 'Şablonlar',
                subtitle:
                    'Toplantı türleriniz için yeniden kullanılabilir belge '
                    'şablonları oluşturun ve yönetin.',
                actions: <Widget>[
                  FilledButton.icon(
                    onPressed: navigation.goToNewTemplate,
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: const Text('Yeni Şablon'),
                  ),
                ],
              ),
              _Toolbar(
                controller: controller,
                searchController: _search,
                onClear: _clearFilters,
              ),
              const SizedBox(height: AppSpacing.xxl),
              if (controller.errorMessage != null)
                AppErrorState(
                  message: controller.errorMessage!,
                  onRetry: controller.load,
                )
              else if (controller.isLoading && controller.items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 90),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (controller.items.isEmpty)
                AppSurface(
                  padding: EdgeInsets.zero,
                  child: AppEmptyState(
                    icon: controller.hasFilters
                        ? Icons.search_off_rounded
                        : Icons.dashboard_customize_outlined,
                    title: controller.hasFilters
                        ? 'Sonuç bulunamadı'
                        : 'Henüz şablon yok',
                    message: controller.hasFilters
                        ? 'Arama veya filtre ölçütlerinize uyan bir şablon '
                              'bulunmuyor. Filtreleri temizleyip yeniden deneyin.'
                        : 'İlk şablonunuzu oluşturun; A4 sayfa üzerinde bloklar '
                              'ekleyerek belgenizi tasarlayın.',
                    action: controller.hasFilters
                        ? OutlinedButton.icon(
                            onPressed: _clearFilters,
                            icon: const Icon(
                              Icons.filter_alt_off_rounded,
                              size: 17,
                            ),
                            label: const Text('Filtreleri temizle'),
                          )
                        : FilledButton.icon(
                            onPressed: navigation.goToNewTemplate,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('İlk şablonu oluştur'),
                          ),
                  ),
                )
              else
                _TemplateGrid(
                  items: controller.items,
                  controller: controller,
                  onOpen: (TemplateSummary item) =>
                      navigation.openTemplateEditor(templateId: item.id),
                  onAction: (TemplateSummary item, _CardAction action) =>
                      _handleAction(context, controller, item, action),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _clearFilters() {
    _search.clear();
    context.read<TemplatesController>().clearFilters();
  }

  Future<void> _handleAction(
    BuildContext context,
    TemplatesController controller,
    TemplateSummary item,
    _CardAction action,
  ) async {
    switch (action) {
      case _CardAction.open:
        context.read<NavigationController>().openTemplateEditor(
          templateId: item.id,
        );
      case _CardAction.preview:
        final TemplateRecord? record = await context
            .read<TemplateRepository>()
            .getById(item.id);
        if (!context.mounted) return;
        if (record == null) {
          _showMessage(context, 'Şablon bulunamadı.');
          return;
        }
        await showTemplatePreviewDialog(
          context,
          document: record.document,
          templateName: record.summary.name,
        );
      case _CardAction.duplicate:
        final String? message = await controller.duplicate(item.id);
        if (message != null && context.mounted) _showMessage(context, message);
      case _CardAction.toggle:
        final String? message = await controller.toggleActive(item);
        if (message != null && context.mounted) _showMessage(context, message);
      case _CardAction.delete:
        final int references = await context
            .read<TemplateRepository>()
            .countReferences(item.id);
        if (!context.mounted) return;
        final bool confirmed = await _confirmDelete(context, item, references);
        if (!confirmed) return;
        final String? message = await controller.delete(item.id);
        if (message != null && context.mounted) _showMessage(context, message);
    }
  }

  Future<bool> _confirmDelete(
    BuildContext context,
    TemplateSummary item,
    int references,
  ) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Şablonu sil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('“${item.name}” kalıcı olarak silinecek.'),
              if (references > 0) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.warningSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    'Bu şablona bağlı $references toplantı/belge var. Belgeler '
                    'silinmez; yalnızca şablon bağlantıları boşaltılır.',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: Color(0xFF93370D),
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              child: const Text('Sil'),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  void _showMessage(BuildContext context, String message) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

enum _CardAction { open, preview, duplicate, toggle, delete }

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.controller,
    required this.searchController,
    required this.onClear,
  });

  final TemplatesController controller;
  final TextEditingController searchController;
  final VoidCallback onClear;

  static const String _all = '__all__';

  @override
  Widget build(BuildContext context) {
    final List<String> categories = controller.categories;
    return AppSurface(
      padding: const EdgeInsets.all(AppSpacing.md),
      shadow: false,
      child: Row(
        children: <Widget>[
          Expanded(
            child: SizedBox(
              height: 40,
              child: TextField(
                controller: searchController,
                onChanged: controller.setSearch,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Şablon adı, açıklama veya kategori ara',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  suffixIcon: controller.search.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Aramayı temizle',
                          onPressed: onClear,
                          icon: const Icon(Icons.close_rounded, size: 16),
                        ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 10,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: 214,
            child: _DropdownShell(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: controller.category ?? _all,
                  isExpanded: true,
                  icon: const Icon(Icons.expand_more_rounded, size: 17),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                  items: <DropdownMenuItem<String>>[
                    const DropdownMenuItem<String>(
                      value: _all,
                      child: Text('Tüm kategoriler'),
                    ),
                    for (final String category in categories)
                      DropdownMenuItem<String>(
                        value: category,
                        child: Text(category),
                      ),
                  ],
                  onChanged: (String? value) {
                    controller.setCategory(value == _all ? null : value);
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          SizedBox(
            width: 178,
            child: _DropdownShell(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<TemplateSort>(
                  value: controller.sort,
                  isExpanded: true,
                  icon: const Icon(Icons.swap_vert_rounded, size: 17),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                  items: <DropdownMenuItem<TemplateSort>>[
                    for (final TemplateSort sort in TemplateSort.values)
                      DropdownMenuItem<TemplateSort>(
                        value: sort,
                        child: Text(sort.label),
                      ),
                  ],
                  onChanged: (TemplateSort? value) {
                    if (value != null) controller.setSort(value);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DropdownShell extends StatelessWidget {
  const _DropdownShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: child,
    );
  }
}

class _TemplateGrid extends StatelessWidget {
  const _TemplateGrid({
    required this.items,
    required this.controller,
    required this.onOpen,
    required this.onAction,
  });

  final List<TemplateSummary> items;
  final TemplatesController controller;
  final ValueChanged<TemplateSummary> onOpen;
  final void Function(TemplateSummary item, _CardAction action) onAction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = (constraints.maxWidth / 340).floor().clamp(1, 3);
        const double gap = AppSpacing.lg;
        final double width =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final TemplateSummary item in items)
              SizedBox(
                width: width,
                child: _TemplateCard(
                  item: item,
                  busy: controller.isBusy(item.id),
                  onOpen: () => onOpen(item),
                  onAction: (_CardAction action) => onAction(item, action),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.item,
    required this.busy,
    required this.onOpen,
    required this.onAction,
  });

  final TemplateSummary item;
  final bool busy;
  final VoidCallback onOpen;
  final ValueChanged<_CardAction> onAction;

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      padding: const EdgeInsets.all(AppSpacing.xl),
      onTap: busy ? null : onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(
                  Icons.dashboard_customize_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.displayCategory,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_CardAction>(
                enabled: !busy,
                tooltip: 'Şablon işlemleri',
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
                onSelected: onAction,
                itemBuilder: (BuildContext context) {
                  return <PopupMenuEntry<_CardAction>>[
                    const PopupMenuItem<_CardAction>(
                      value: _CardAction.open,
                      child: _MenuRow(icon: Icons.edit_outlined, label: 'Aç'),
                    ),
                    const PopupMenuItem<_CardAction>(
                      value: _CardAction.preview,
                      child: _MenuRow(
                        icon: Icons.visibility_outlined,
                        label: 'Önizle',
                      ),
                    ),
                    const PopupMenuItem<_CardAction>(
                      value: _CardAction.duplicate,
                      child: _MenuRow(
                        icon: Icons.copy_all_outlined,
                        label: 'Kopyala',
                      ),
                    ),
                    PopupMenuItem<_CardAction>(
                      value: _CardAction.toggle,
                      child: _MenuRow(
                        icon: item.isActive
                            ? Icons.toggle_off_outlined
                            : Icons.toggle_on_outlined,
                        label: item.isActive ? 'Pasifleştir' : 'Aktifleştir',
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem<_CardAction>(
                      value: _CardAction.delete,
                      child: _MenuRow(
                        icon: Icons.delete_outline_rounded,
                        label: 'Sil',
                        danger: true,
                      ),
                    ),
                  ];
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            item.description.trim().isEmpty
                ? 'Açıklama eklenmedi.'
                : item.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.5,
              color: item.description.trim().isEmpty
                  ? AppColors.textMuted
                  : AppColors.textSecondary,
              fontStyle: item.description.trim().isEmpty
                  ? FontStyle.italic
                  : FontStyle.normal,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              _MetaChip(
                icon: Icons.widgets_outlined,
                label: '${item.blockCount} blok',
              ),
              _MetaChip(
                icon: Icons.data_object_rounded,
                label: '${item.fieldCount} alan',
              ),
              _MetaChip(icon: Icons.commit_outlined, label: 'v${item.version}'),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              AppStatusBadge(
                label: item.isActive ? 'Aktif' : 'Pasif',
                tone: item.isActive ? AppTone.success : AppTone.neutral,
                showDot: true,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  AppDateFormatters.shortDate(item.updatedAt),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              if (busy)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                TextButton(
                  onPressed: onOpen,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
                  child: const Text('Aç'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 11, color: AppColors.textMuted),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final Color color = danger ? AppColors.danger : AppColors.textSecondary;
    return Row(
      children: <Widget>[
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.sm),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            color: danger ? AppColors.danger : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
