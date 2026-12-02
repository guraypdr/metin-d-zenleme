import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../shared/models/document_status.dart';
import '../../../../shared/widgets/app_empty_state.dart';
import '../../../../shared/widgets/app_stat_card.dart';
import '../../../../shared/widgets/app_status_badge.dart';
import '../../../../shared/widgets/app_surface.dart';
import '../../../navigation/presentation/navigation_controller.dart';
import '../../domain/dashboard_snapshot.dart';

class RecentDocumentsCard extends StatelessWidget {
  const RecentDocumentsCard({
    super.key,
    required this.documents,
    required this.onCreateMeeting,
  });

  final List<RecentDocument> documents;
  final VoidCallback onCreateMeeting;

  @override
  Widget build(BuildContext context) {
    final NavigationController navigation = context
        .read<NavigationController>();

    return AppSurface(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xxl,
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Row(
              children: <Widget>[
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Son Belgeler',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'En son oluşturduğunuz veya düzenlediğiniz belgeler',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: navigation.goToDocuments,
                  child: const Text('Tümünü gör'),
                ),
              ],
            ),
          ),
          const Divider(),
          if (documents.isEmpty)
            AppEmptyState(
              compact: true,
              icon: Icons.description_outlined,
              title: 'Henüz belge oluşturulmadı',
              message:
                  'Bir şablon seçip toplantı bilgilerini girdikten sonra '
                  'belgeniz burada görünecek.',
              action: FilledButton.icon(
                onPressed: onCreateMeeting,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Yeni Toplantı'),
              ),
            )
          else
            _DocumentTable(
              documents: documents,
              onOpen: navigation.goToDocuments,
            ),
        ],
      ),
    );
  }
}

class _DocumentTable extends StatelessWidget {
  const _DocumentTable({required this.documents, required this.onOpen});

  final List<RecentDocument> documents;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool showCategory = constraints.maxWidth >= 620;
        final bool showUpdated = constraints.maxWidth >= 540;

        return Column(
          children: <Widget>[
            Container(
              color: AppColors.surfaceMuted,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xxl,
                vertical: AppSpacing.sm + 2,
              ),
              child: Row(
                children: <Widget>[
                  const Expanded(flex: 3, child: _TableHeading('BELGE')),
                  if (showCategory)
                    const SizedBox(width: 150, child: _TableHeading('TÜR')),
                  if (showUpdated)
                    const SizedBox(
                      width: 128,
                      child: _TableHeading('SON DÜZENLEME'),
                    ),
                  const SizedBox(width: 96, child: _TableHeading('DURUM')),
                  const SizedBox(width: 28),
                ],
              ),
            ),
            for (int i = 0; i < documents.length; i++) ...<Widget>[
              _DocumentRow(
                document: documents[i],
                showCategory: showCategory,
                showUpdated: showUpdated,
                onTap: onOpen,
              ),
              if (i != documents.length - 1)
                const Divider(height: 1, indent: AppSpacing.xxl),
            ],
            const SizedBox(height: AppSpacing.xs),
          ],
        );
      },
    );
  }
}

class _TableHeading extends StatelessWidget {
  const _TableHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _DocumentRow extends StatefulWidget {
  const _DocumentRow({
    required this.document,
    required this.showCategory,
    required this.showUpdated,
    required this.onTap,
  });

  final RecentDocument document;
  final bool showCategory;
  final bool showUpdated;
  final VoidCallback onTap;

  @override
  State<_DocumentRow> createState() => _DocumentRowState();
}

class _DocumentRowState extends State<_DocumentRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final RecentDocument document = widget.document;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: _hovered ? AppColors.surfaceMuted : Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md + 2,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                flex: 3,
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const Icon(
                        Icons.article_outlined,
                        size: 17,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            document.title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Oluşturulma: ${AppDateFormatters.shortDate(document.createdAt)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.showCategory)
                SizedBox(
                  width: 150,
                  child: Text(
                    document.category.isEmpty ? 'Genel' : document.category,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (widget.showUpdated)
                SizedBox(
                  width: 128,
                  child: Text(
                    AppDateFormatters.shortDate(document.updatedAt),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              SizedBox(
                width: 96,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppStatusBadge(
                    label: document.status.label,
                    tone: _statusTone(document.status),
                  ),
                ),
              ),
              const SizedBox(
                width: 28,
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  AppTone _statusTone(DocumentStatus status) {
    switch (status) {
      case DocumentStatus.draft:
        return AppTone.warning;
      case DocumentStatus.completed:
        return AppTone.success;
      case DocumentStatus.archived:
        return AppTone.neutral;
    }
  }
}
