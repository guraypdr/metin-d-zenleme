import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import 'app_stat_card.dart';

/// Küçük durum etiketi (Taslak, Tamamlandı, Aktif...).
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    this.tone = AppTone.neutral,
    this.showDot = true,
  });

  final String label;
  final AppTone tone;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final AppToneColors colors = AppToneColors.of(tone);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showDot) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: colors.foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: colors.foreground,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
