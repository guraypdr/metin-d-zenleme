import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:provider/provider.dart';
import 'dart:io';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_stat_card.dart';
import '../../meetings/data/meeting_repository.dart';
import '../../meetings/domain/meeting_record.dart';
import '../../templates/data/template_repository.dart';
import '../../templates/domain/template_summary.dart';
import '../../templates/presentation/widgets/preview_dialog.dart';
import '../../document_export/data/document_export_service.dart';
import '../data/document_composer.dart';
import '../data/document_repository.dart';
import '../domain/document_record.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  List<DocumentSummary> _documents = const <DocumentSummary>[];
  bool _loading = true;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final documents = await context.read<DocumentRepository>().list(
      search: _search,
    );
    if (!mounted) return;
    setState(() {
      _documents = documents;
      _loading = false;
    });
  }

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
                    'Oluşturulan tutanakları bağımsız snapshot olarak '
                    'görüntüleyin ve düzenleyin.',
                actions: <Widget>[
                  FilledButton.icon(
                    onPressed: _createDocument,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Belge oluştur'),
                  ),
                ],
              ),
              AppSurface(
                padding: const EdgeInsets.all(AppSpacing.md),
                shadow: false,
                child: TextField(
                  onChanged: (value) {
                    _search = value;
                    _load();
                  },
                  decoration: const InputDecoration(
                    hintText: 'Belge adı veya kategori ara',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 90),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_documents.isEmpty)
                const AppSurface(
                  padding: EdgeInsets.zero,
                  child: AppEmptyState(
                    icon: Icons.description_outlined,
                    title: 'Henüz belge yok',
                    message:
                        'Bir toplantı ve şablon seçerek ilk belgenizi oluşturun.',
                  ),
                )
              else
                for (final document in _documents)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: AppSurface(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      onTap: () => _openPreview(document),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: const Icon(
                              Icons.article_outlined,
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
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  document.category.isEmpty
                                      ? 'Genel'
                                      : document.category,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AppStatusBadge(
                            label: document.status.label,
                            tone: document.status.databaseValue == 'draft'
                                ? AppTone.warning
                                : AppTone.success,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Text(
                            AppDateFormatters.shortDate(document.updatedAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Belgeyi önizle',
                            onPressed: () => _openPreview(document),
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Word olarak dışa aktar',
                            onPressed: () => _export(document, docx: true),
                            icon: const Icon(
                              Icons.description_rounded,
                              size: 18,
                            ),
                          ),
                          IconButton(
                            tooltip: 'PDF olarak dışa aktar',
                            onPressed: () => _export(document, docx: false),
                            icon: const Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 18,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Belgeyi sil',
                            onPressed: () => _delete(document),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _createDocument() async {
    final meetingRepository = context.read<MeetingRepository>();
    final templateRepository = context.read<TemplateRepository>();
    final documentRepository = context.read<DocumentRepository>();
    final meetings = await meetingRepository.list();
    final templates = await templateRepository.list();
    if (!mounted) return;
    final result = await showDialog<_DocumentCreateSelection>(
      context: context,
      builder: (_) =>
          _DocumentCreateDialog(meetings: meetings, templates: templates),
    );
    if (result == null || !mounted) return;

    final meeting = await meetingRepository.getById(result.meetingId);
    final template = await templateRepository.getById(result.templateId);
    if (meeting == null || template == null || !mounted) return;

    final resolved = DocumentComposer().compose(
      template: template.document,
      meeting: meeting,
    );
    final snapshot = DocumentComposer().toDataSnapshot(
      template.document,
      meeting,
    );
    await documentRepository.create(
      meetingId: meeting.id,
      templateId: template.summary.id,
      templateVersion: template.summary.version,
      templateName: template.summary.name,
      category: template.summary.displayCategory,
      title: meeting.title,
      resolvedDocument: resolved,
      dataSnapshot: snapshot,
    );
    if (!mounted) return;
    await showTemplatePreviewDialog(
      context,
      document: resolved,
      templateName: meeting.title,
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openPreview(DocumentSummary document) async {
    final documentRepository = context.read<DocumentRepository>();
    final resolved = await documentRepository.getResolvedDocument(document.id);
    if (resolved == null || !mounted) return;
    await showTemplatePreviewDialog(
      context,
      document: resolved,
      templateName: document.title,
    );
  }

  Future<void> _export(DocumentSummary document, {required bool docx}) async {
    final documentRepository = context.read<DocumentRepository>();
    final resolved = await documentRepository.getResolvedDocument(document.id);
    if (resolved == null || !mounted) return;

    final safeName = document.title
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .trim();
    final location = await getSaveLocation(
      suggestedName: '$safeName.${docx ? 'docx' : 'pdf'}',
      acceptedTypeGroups: <XTypeGroup>[
        XTypeGroup(
          label: docx ? 'Word Belgesi' : 'PDF Belgesi',
          extensions: <String>[docx ? 'docx' : 'pdf'],
        ),
      ],
    );
    if (location == null || !mounted) return;

    try {
      final service = DocumentExportService();
      final bytes = docx
          ? await service.exportDocx(resolved)
          : await service.exportPdf(resolved);
      await File(location.path).writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${docx ? 'DOCX' : 'PDF'} dosyası dışa aktarıldı.'),
        ),
      );
    } on DocumentExportException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _delete(DocumentSummary document) async {
    final documentRepository = context.read<DocumentRepository>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Belgeyi sil'),
        content: Text('“${document.title}” belgesi silinecek.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await documentRepository.delete(document.id);
    await _load();
  }
}

class _DocumentCreateSelection {
  const _DocumentCreateSelection({
    required this.meetingId,
    required this.templateId,
  });

  final String meetingId;
  final String templateId;
}

class _DocumentCreateDialog extends StatefulWidget {
  const _DocumentCreateDialog({
    required this.meetings,
    required this.templates,
  });

  final List<MeetingSummary> meetings;
  final List<TemplateSummary> templates;

  @override
  State<_DocumentCreateDialog> createState() => _DocumentCreateDialogState();
}

class _DocumentCreateDialogState extends State<_DocumentCreateDialog> {
  String? meetingId;
  String? templateId;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Belge oluştur'),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue: meetingId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Toplantı'),
              items: <DropdownMenuItem<String>>[
                for (final meeting in widget.meetings)
                  DropdownMenuItem(
                    value: meeting.id,
                    child: Text(meeting.title),
                  ),
              ],
              onChanged: (value) => setState(() => meetingId = value),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: templateId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Şablon'),
              items: <DropdownMenuItem<String>>[
                for (final template in widget.templates)
                  if (template.isActive)
                    DropdownMenuItem(
                      value: template.id,
                      child: Text(template.name),
                    ),
              ],
              onChanged: (value) => setState(() => templateId = value),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: meetingId != null && templateId != null
              ? () => Navigator.of(context).pop(
                  _DocumentCreateSelection(
                    meetingId: meetingId!,
                    templateId: templateId!,
                  ),
                )
              : null,
          child: const Text('Oluştur'),
        ),
      ],
    );
  }
}
