import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/template_document.dart';
import 'template_page_view.dart';

/// Şablonu gerçek A4 ölçüsünde, düzenleme araçları olmadan gösterir.
Future<void> showTemplatePreviewDialog(
  BuildContext context, {
  required TemplateDocument document,
  required String templateName,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      final Size screen = MediaQuery.sizeOf(context);
      return Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.xxl),
        child: SizedBox(
          width: math.min(920, screen.width - 64),
          height: math.min(880, screen.height - 64),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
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
                        Icons.visibility_outlined,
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
                            templateName.trim().isEmpty
                                ? 'Şablon önizlemesi'
                                : templateName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Text(
                            'A4 önizleme · düzenleme araçları gizli',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Kapat',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ColoredBox(
                  color: AppColors.backgroundAccent,
                  child: LayoutBuilder(
                    builder:
                        (BuildContext context, BoxConstraints constraints) {
                          final double available = math.max(
                            240,
                            constraints.maxWidth - 64,
                          );
                          final double scale = math.min(
                            1,
                            available / document.page.widthPx,
                          );
                          return SingleChildScrollView(
                            padding: const EdgeInsets.all(AppSpacing.xxxl),
                            child: Center(
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: Color(0x1F101828),
                                      blurRadius: 28,
                                      offset: Offset(0, 12),
                                    ),
                                  ],
                                ),
                                child: TemplatePageView(
                                  page: document.page,
                                  blocks: document.blocks,
                                  scale: scale,
                                  fieldLabels: <String, String>{
                                    for (final field in document.fields)
                                      field.key: field.label,
                                  },
                                ),
                              ),
                            ),
                          );
                        },
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
