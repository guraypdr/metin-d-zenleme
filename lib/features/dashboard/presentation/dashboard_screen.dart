import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_stat_card.dart';
import '../../../shared/widgets/coming_soon_dialog.dart';
import '../../navigation/presentation/navigation_controller.dart';
import '../domain/dashboard_snapshot.dart';
import 'dashboard_controller.dart';
import 'widgets/getting_started_card.dart';
import 'widgets/recent_documents_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final DashboardController controller = context.watch<DashboardController>();
    final NavigationController navigation = context
        .read<NavigationController>();
    final DashboardSnapshot snapshot =
        controller.snapshot ?? DashboardSnapshot.empty;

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
                title: 'Genel Bakış',
                subtitle:
                    '${AppDateFormatters.greeting(DateTime.now())}. '
                    'Toplantı ve belgelerinize tek yerden ulaşın.',
                actions: <Widget>[
                  const _DateChip(),
                  OutlinedButton.icon(
                    onPressed: navigation.goToTemplates,
                    icon: const Icon(
                      Icons.dashboard_customize_outlined,
                      size: 18,
                    ),
                    label: const Text('Şablonlar'),
                  ),
                  FilledButton.icon(
                    onPressed: () => _showMeetingComingSoon(context),
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: const Text('Yeni Toplantı'),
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
              _StatGrid(
                snapshot: snapshot,
                isLoading: controller.isLoading,
                onTemplatesTap: navigation.goToTemplates,
                onMeetingsTap: navigation.goToMeetings,
                onDocumentsTap: navigation.goToDocuments,
              ),
              const SizedBox(height: AppSpacing.xxl),
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final Widget recent = RecentDocumentsCard(
                    documents: snapshot.recentDocuments,
                    onCreateMeeting: () => _showMeetingComingSoon(context),
                  );

                  if (constraints.maxWidth >= 1040) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(flex: 7, child: recent),
                        const SizedBox(width: AppSpacing.xxl),
                        const SizedBox(width: 330, child: GettingStartedCard()),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      recent,
                      const SizedBox(height: AppSpacing.xxl),
                      const GettingStartedCard(),
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }

  void _showMeetingComingSoon(BuildContext context) {
    showComingSoonDialog(
      context,
      title: 'Toplantı oluşturma',
      message:
          'Şablon seçimi, dinamik veri girişi, katılımcı ve karar yönetimi '
          'Aşama 5\'te etkinleştirilecek. Şablon motoru bu akışı destekleyecek '
          'şekilde tasarlanıyor.',
      phase: 'Plan: Aşama 5 · Toplantı Oluşturma',
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.calendar_today_outlined,
            size: 16,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            AppDateFormatters.fullDate(DateTime.now()),
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({
    required this.snapshot,
    required this.isLoading,
    required this.onTemplatesTap,
    required this.onMeetingsTap,
    required this.onDocumentsTap,
  });

  final DashboardSnapshot snapshot;
  final bool isLoading;
  final VoidCallback onTemplatesTap;
  final VoidCallback onMeetingsTap;
  final VoidCallback onDocumentsTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 720 ? 4 : 2;
        const double gap = AppSpacing.lg;
        final double cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;

        final List<Widget> cards = <Widget>[
          AppStatCard(
            label: 'Aktif Şablon',
            value: snapshot.activeTemplateCount.toString(),
            caption: '${snapshot.templateCount} şablon kayıtlı',
            icon: Icons.dashboard_customize_outlined,
            tone: AppTone.primary,
            isLoading: isLoading,
            onTap: onTemplatesTap,
          ),
          AppStatCard(
            label: 'Toplantı',
            value: snapshot.meetingCount.toString(),
            caption: 'Kayıtlı toplantı',
            icon: Icons.groups_outlined,
            tone: AppTone.info,
            isLoading: isLoading,
            onTap: onMeetingsTap,
          ),
          AppStatCard(
            label: 'Belge',
            value: snapshot.documentCount.toString(),
            caption: 'Oluşturulan belge',
            icon: Icons.description_outlined,
            tone: AppTone.accent,
            isLoading: isLoading,
            onTap: onDocumentsTap,
          ),
          AppStatCard(
            label: 'Taslak',
            value: snapshot.draftDocumentCount.toString(),
            caption: 'Tamamlanmayı bekliyor',
            icon: Icons.edit_note_outlined,
            tone: AppTone.warning,
            isLoading: isLoading,
            onTap: onDocumentsTap,
          ),
        ];

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final Widget card in cards)
              SizedBox(width: cardWidth, child: card),
          ],
        );
      },
    );
  }
}
