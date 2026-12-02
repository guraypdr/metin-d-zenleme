import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'app_surface.dart';

enum AppTone { primary, accent, info, warning, success, danger, neutral }

class AppToneColors {
  const AppToneColors({required this.foreground, required this.background});

  final Color foreground;
  final Color background;

  static AppToneColors of(AppTone tone) {
    switch (tone) {
      case AppTone.primary:
        return const AppToneColors(
          foreground: AppColors.primary,
          background: AppColors.primarySoft,
        );
      case AppTone.accent:
        return const AppToneColors(
          foreground: AppColors.accent,
          background: AppColors.accentSoft,
        );
      case AppTone.info:
        return const AppToneColors(
          foreground: AppColors.info,
          background: AppColors.infoSoft,
        );
      case AppTone.warning:
        return const AppToneColors(
          foreground: AppColors.warning,
          background: AppColors.warningSoft,
        );
      case AppTone.success:
        return const AppToneColors(
          foreground: AppColors.success,
          background: AppColors.successSoft,
        );
      case AppTone.danger:
        return const AppToneColors(
          foreground: AppColors.danger,
          background: AppColors.dangerSoft,
        );
      case AppTone.neutral:
        return const AppToneColors(
          foreground: AppColors.textSecondary,
          background: AppColors.surfaceMuted,
        );
    }
  }
}

/// Ana ekrandaki sayaç kartı.
class AppStatCard extends StatelessWidget {
  const AppStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
    this.caption,
    this.isLoading = false,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final AppTone tone;
  final String? caption;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppToneColors colors = AppToneColors.of(tone);
    final TextTheme text = Theme.of(context).textTheme;

    return AppSurface(
      padding: const EdgeInsets.all(AppSpacing.xl),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: text.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.background,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, size: 19, color: colors.foreground),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: isLoading
                ? Container(
                    key: const ValueKey<String>('loading'),
                    width: 48,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.backgroundAccent,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  )
                : Text(
                    value,
                    key: const ValueKey<String>('value'),
                    style: text.displaySmall?.copyWith(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
          ),
          if (caption != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              caption!,
              style: text.bodySmall?.copyWith(color: AppColors.textMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
