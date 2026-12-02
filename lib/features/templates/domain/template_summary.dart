import 'template_document.dart';

/// Şablon listesinde gösterilen hafif kayıt.
class TemplateSummary {
  const TemplateSummary({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.version,
    required this.isActive,
    required this.blockCount,
    required this.fieldCount,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final int version;
  final bool isActive;
  final int blockCount;
  final int fieldCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get displayCategory =>
      category.trim().isEmpty ? 'Genel' : category.trim();
}

/// İçeriğiyle birlikte tam şablon kaydı.
class TemplateRecord {
  const TemplateRecord({required this.summary, required this.document});

  final TemplateSummary summary;
  final TemplateDocument document;
}

/// Şablon listesi sıralama seçenekleri.
enum TemplateSort {
  updatedDesc('Son güncellenen'),
  nameAsc('Ada göre'),
  createdDesc('Son oluşturulan');

  const TemplateSort(this.label);

  final String label;
}

/// Şablon adı doğrulaması ve içerik hataları.
class TemplateException implements Exception {
  const TemplateException(this.message);

  final String message;

  @override
  String toString() => message;
}
