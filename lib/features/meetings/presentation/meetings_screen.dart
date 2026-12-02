import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/coming_soon_dialog.dart';
import '../../../shared/widgets/feature_placeholder.dart';

class MeetingsScreen extends StatelessWidget {
  const MeetingsScreen({super.key});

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
                title: 'Toplantılar',
                subtitle:
                    'Toplantı bilgilerini, katılımcıları ve kararları tek '
                    'yerden yönetin.',
                actions: <Widget>[
                  FilledButton.icon(
                    onPressed: () => _showComingSoon(context),
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: const Text('Yeni Toplantı'),
                  ),
                ],
              ),
              const FeaturePlaceholder(
                icon: Icons.groups_outlined,
                title: 'Toplantı yönetimi',
                description:
                    'Şablona bağlı dinamik veri girişi, katılımcı listesi, '
                    'gündem maddeleri, görüşler ve kararlar bu modülde '
                    'yönetilecek. Toplantı verileri ilişkisel olarak SQLite '
                    'üzerinde saklanacak.',
                phase: 'Aşama 5',
                items: <FeaturePreviewItem>[
                  FeaturePreviewItem(
                    icon: Icons.dashboard_customize_outlined,
                    title: 'Şablondan başlama',
                    description:
                        'Aktif bir şablon seçilir; form alanları şablonun '
                        'dinamik alan tanımlarından üretilir.',
                  ),
                  FeaturePreviewItem(
                    icon: Icons.group_add_outlined,
                    title: 'Katılımcı yönetimi',
                    description:
                        'Ad soyad, unvan ve katılım durumu bilgileriyle '
                        'katılımcı ekleme ve sıralama.',
                  ),
                  FeaturePreviewItem(
                    icon: Icons.format_list_bulleted_rounded,
                    title: 'Gündem ve görüşler',
                    description:
                        'Sıralanabilir gündem maddeleri, katılımcı görüşleri '
                        've otomatik numaralandırılan kararlar.',
                  ),
                  FeaturePreviewItem(
                    icon: Icons.save_outlined,
                    title: 'Taslak olarak saklama',
                    description:
                        'Yarım kalan toplantılar taslak olarak kaydedilir ve '
                        'daha sonra kaldığı yerden devam ettirilir.',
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
      title: 'Toplantı oluşturma',
      message:
          'Toplantı oluşturma akışı, şablon seçimi ve dinamik veri girişiyle '
          'birlikte Aşama 5\'te etkinleştirilecek.',
      phase: 'Plan: Aşama 5 · Toplantı Oluşturma',
    );
  }
}
