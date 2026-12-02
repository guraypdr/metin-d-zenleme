import '../../../shared/models/document_status.dart';

/// Ana ekrandaki sayaçlar.
class DashboardSnapshot {
  const DashboardSnapshot({
    required this.templateCount,
    required this.activeTemplateCount,
    required this.meetingCount,
    required this.documentCount,
    required this.draftDocumentCount,
    required this.recentDocuments,
  });

  final int templateCount;
  final int activeTemplateCount;
  final int meetingCount;
  final int documentCount;
  final int draftDocumentCount;
  final List<RecentDocument> recentDocuments;

  static const DashboardSnapshot empty = DashboardSnapshot(
    templateCount: 0,
    activeTemplateCount: 0,
    meetingCount: 0,
    documentCount: 0,
    draftDocumentCount: 0,
    recentDocuments: <RecentDocument>[],
  );
}

/// Son belgeler listesindeki satır.
class RecentDocument {
  const RecentDocument({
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
