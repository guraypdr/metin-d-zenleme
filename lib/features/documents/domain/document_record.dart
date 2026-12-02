import '../../../shared/models/document_status.dart';

class DocumentSummary {
  const DocumentSummary({
    required this.id,
    required this.title,
    required this.category,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String category;
  final DocumentStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
}
