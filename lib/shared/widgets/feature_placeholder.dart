import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_info_banner.dart';
import 'app_stat_card.dart';
import 'app_status_badge.dart';
import 'app_surface.dart';

class FeaturePreviewItem {
  const FeaturePreviewItem({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;
}

/// Henüz geliştirilmemiş bir modülün planlanan yeteneklerini gösterir.
class FeaturePlaceholder extends StatelessWidget {
  const FeaturePlaceholder({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.phase,
    required this.items,
    this.tone = AppTone.primary,
  });

  final IconData icon;
  final String title;
  final String description;
  final String phase;
  final List<FeaturePreviewItem> items;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final AppToneColors colors = AppToneColors.of(tone);
    final TextTheme text = Theme.of(context).textTheme;

    return AppSurface(
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Icon(icon, size: 25, color: colors.foreground),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(title, style: text.headlineSmall),
                        AppStatusBadge(
                          label: phase,
                          tone: AppTone.neutral,
                          showDot: false,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      description,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          const Divider(),
          const SizedBox(height: AppSpacing.xxl),
          Text('Planlanan yetenekler', style: text.titleSmall),
          const SizedBox(height: AppSpacing.lg),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool twoColumns = constraints.maxWidth >= 720;
              final double width = twoColumns
                  ? (constraints.maxWidth - AppSpacing.lg) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.md,
                children: <Widget>[
                  for (final FeaturePreviewItem item in items)
                    SizedBox(
                      width: width,
                      child: _FeatureItemTile(item: item, tone: tone),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppInfoBanner(
            title: 'Bu modül hazırlanıyor',
            message:
                'Temel mimari, veri modeli ve yerel veritabanı altyapısı hazır. '
                'Bu ekran, ilgili geliştirme aşaması tamamlandığında gerçek '
                'verilerle çalışacak.',
            icon: Icons.construction_rounded,
            tone: AppTone.warning,
          ),
        ],
      ),
    );
  }
}

class _FeatureItemTile extends StatelessWidget {
  const _FeatureItemTile({required this.item, required this.tone});

  final FeaturePreviewItem item;
  final AppTone tone;

  @override
  Widget build(BuildContext context) {
    final AppToneColors colors = AppToneColors.of(tone);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(item.icon, size: 18, color: colors.foreground),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
