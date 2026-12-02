import 'package:flutter/material.dart';

import '../domain/template_document.dart';

/// Blok paletinde gösterilen meta bilgiler.
class BlockCatalogEntry {
  const BlockCatalogEntry({
    required this.type,
    required this.label,
    required this.description,
    required this.icon,
    required this.available,
  });

  final TemplateBlockType type;
  final String label;
  final String description;
  final IconData icon;
  final bool available;
}

abstract final class BlockCatalog {
  static const List<BlockCatalogEntry> entries = <BlockCatalogEntry>[
    BlockCatalogEntry(
      type: TemplateBlockType.heading,
      label: 'Başlık',
      description: 'Bölüm ve belge başlığı',
      icon: Icons.title_rounded,
      available: true,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.paragraph,
      label: 'Paragraf',
      description: 'Serbest metin',
      icon: Icons.subject_rounded,
      available: true,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.table,
      label: 'Tablo',
      description: 'Satır ve sütunlu tablo',
      icon: Icons.table_chart_outlined,
      available: true,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.list,
      label: 'Liste',
      description: 'Madde işaretli veya numaralı',
      icon: Icons.format_list_bulleted_rounded,
      available: true,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.decisions,
      label: 'Kararlar',
      description: 'Otomatik numaralı kararlar',
      icon: Icons.gavel_rounded,
      available: true,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.pageBreak,
      label: 'Sayfa sonu',
      description: 'Sonraki sayfadan devam et',
      icon: Icons.insert_page_break_outlined,
      available: true,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.spacer,
      label: 'Boşluk',
      description: 'Dikey boşluk bırakır',
      icon: Icons.height_rounded,
      available: true,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.divider,
      label: 'Ayraç',
      description: 'Yatay çizgi',
      icon: Icons.horizontal_rule_rounded,
      available: true,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.field,
      label: 'Dinamik alan',
      description: 'Tarih, kişi, seçim...',
      icon: Icons.data_object_rounded,
      available: false,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.repeatable,
      label: 'Tekrarlı bölüm',
      description: 'Katılımcı, gündem, karar',
      icon: Icons.repeat_rounded,
      available: false,
    ),
    BlockCatalogEntry(
      type: TemplateBlockType.conditional,
      label: 'Koşullu içerik',
      description: 'Koşula göre göster/gizle',
      icon: Icons.call_split_rounded,
      available: false,
    ),
  ];

  static BlockCatalogEntry? find(TemplateBlockType type) {
    for (final BlockCatalogEntry entry in entries) {
      if (entry.type == type) return entry;
    }
    return null;
  }

  static String labelFor(TemplateBlockType type) {
    return find(type)?.label ?? 'Blok';
  }

  static IconData iconFor(TemplateBlockType type) {
    return find(type)?.icon ?? Icons.widgets_outlined;
  }
}
