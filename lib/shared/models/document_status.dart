/// Belge yaşam döngüsü.
enum DocumentStatus {
  draft('draft', 'Taslak'),
  completed('completed', 'Tamamlandı'),
  archived('archived', 'Arşivlendi');

  const DocumentStatus(this.databaseValue, this.label);

  final String databaseValue;
  final String label;

  static DocumentStatus fromDatabase(Object? value) {
    return DocumentStatus.values.firstWhere(
      (DocumentStatus status) => status.databaseValue == value,
      orElse: () => DocumentStatus.draft,
    );
  }
}
