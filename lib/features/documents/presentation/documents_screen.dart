import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_stat_card.dart';
import '../../../shared/widgets/coming_soon_dialog.dart';
import '../../../shared/widgets/feature_placeholder.dart';

class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxxl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AppPageHeader(
                title: 'Belgelerim',
                subtitle:
                    'Oluşturulan tutanakları görüntüleyin, düzenleyin ve '
                    'dışa aktarın.',
                actions: <Widget>[
                  OutlinedButton.icon(
                    onPressed: () => _showComingSoon(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Yeni Toplantı'),
                  ),
                ],
              ),
              const FeaturePlaceholder(
                icon: Icons.description_outlined,
                title: 'Belge arşivi',
                description:
                    'Her belge, oluşturulduğu andaki şablonun ve toplantı '
                    'verilerinin bağımsız bir kopyasını saklar. Şablon '
                    'değişiklikleri geçmiş belgeleri etkilemez.',
                phase: 'Aşama 6',
                tone: AppTone.info,
                items: <FeaturePreviewItem>[
                  FeaturePreviewItem(
                    icon: Icons.article_outlined,
                    title: 'A4 belge önizleme',
                    description:
                        'Kenar boşlukları, sayfa numaraları ve gerçek alan '
                        'değerleriyle yazdırma görünümü.',
                  ),
                  FeaturePreviewItem(
                    icon: Icons.edit_note_outlined,
                    title: 'Belge üzerinde son düzenleme',
                    description:
                        'Şablondan bağımsız olarak yalnızca ilgili belgeyi '
                        'etkileyen düzenlemeler.',
                  ),
                  FeaturePreviewItem(
                    icon: Icons.history_rounded,
                    title: 'Sürüm ve durum takibi',
                    description:
                        'Taslak, tamamlandı ve arşiv durumları; oluşturulma ve '
                        'son düzenlenme tarihleri.',
                  ),
                  FeaturePreviewItem(
                    icon: Icons.ios_share_rounded,
                    title: 'Word ve PDF dışa aktarma',
                    description:
                        'Türkçe karakterleri koruyan, A4 düzeninde DOCX ve PDF '
                        'çıktıları.',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    showComingSoonDialog(
      context,
      title: 'Belge oluşturma',
      message:
          'Belge önizleme ve son düzenleme, toplantı verilerinin şablonla '
          'birleştirilmesinden sonra Aşama 6\'da etkinleştirilecek.',
      phase: 'Plan: Aşama 6 · Belge Oluşturma',
    );
  }
}
