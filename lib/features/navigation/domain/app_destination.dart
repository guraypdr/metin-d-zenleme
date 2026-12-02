import 'package:flutter/material.dart';

/// Sol menüdeki sayfalar.
enum AppDestination {
  dashboard(
    'Ana Sayfa',
    Icons.space_dashboard_outlined,
    Icons.space_dashboard_rounded,
  ),
  meetings('Toplantılar', Icons.groups_outlined, Icons.groups_rounded),
  documents(
    'Belgelerim',
    Icons.description_outlined,
    Icons.description_rounded,
  ),
  templates(
    'Şablonlar',
    Icons.dashboard_customize_outlined,
    Icons.dashboard_customize,
  ),
  templateEditor('Yeni Şablon', Icons.add_box_outlined, Icons.add_box_rounded),
  settings('Ayarlar', Icons.settings_outlined, Icons.settings_rounded);

  const AppDestination(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
