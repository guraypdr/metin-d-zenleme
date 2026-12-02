import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../../shared/widgets/app_stat_card.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/models/document_status.dart';
import '../../templates/data/template_repository.dart';
import '../../templates/domain/template_document.dart';
import '../../templates/domain/template_summary.dart';
import '../domain/meeting_record.dart';
import 'meetings_controller.dart';

class MeetingsScreen extends StatelessWidget {
  const MeetingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final MeetingsController controller = context.watch<MeetingsController>();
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
                    'Toplantı bilgilerini, katılımcıları, gündem maddelerini '
                    've kararları yönetin.',
                actions: <Widget>[
                  FilledButton.icon(
                    onPressed: () => _openCreateDialog(context),
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: const Text('Yeni Toplantı'),
                  ),
                ],
              ),
              AppSurface(
                padding: const EdgeInsets.all(AppSpacing.md),
                shadow: false,
                child: TextField(
                  onChanged: controller.setSearch,
                  decoration: const InputDecoration(
                    hintText: 'Toplantı adı veya türü ara',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              if (controller.errorMessage != null)
                AppErrorState(
                  message: controller.errorMessage!,
                  onRetry: controller.load,
                )
              else if (controller.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 90),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (controller.items.isEmpty)
                const AppSurface(
                  padding: EdgeInsets.zero,
                  child: AppEmptyState(
                    icon: Icons.groups_outlined,
                    title: 'Henüz toplantı yok',
                    message:
                        'Yeni Toplantı seçeneğiyle şablonunuzu seçip toplantı '
                        'bilgilerini girebilirsiniz.',
                  ),
                )
              else
                for (final MeetingSummary meeting in controller.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: AppSurface(
                      padding: const EdgeInsets.all(AppSpacing.lg),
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
                              Icons.groups_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  meeting.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${meeting.meetingType.isEmpty ? 'Genel' : meeting.meetingType}'
                                  '${meeting.templateName.isEmpty ? '' : ' · ${meeting.templateName}'}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AppStatusBadge(
                            label: meeting.status.label,
                            tone: meeting.status == DocumentStatus.draft
                                ? AppTone.warning
                                : AppTone.success,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Text(
                            AppDateFormatters.shortDate(meeting.updatedAt),
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Toplantıyı sil',
                            onPressed: () => _confirmDelete(context, meeting),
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

  Future<void> _openCreateDialog(BuildContext context) async {
    final result = await showDialog<MeetingDraft>(
      context: context,
      builder: (_) => const _CreateMeetingDialog(),
    );
    if (result == null || !context.mounted) return;
    final error = await context.read<MeetingsController>().create(result);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Toplantı taslak olarak kaydedildi.')),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    MeetingSummary meeting,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Toplantıyı sil'),
        content: Text('“${meeting.title}” toplantısı silinecek.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await context.read<MeetingsController>().delete(meeting.id);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error ?? 'Toplantı silindi.')));
    }
  }
}

class _CreateMeetingDialog extends StatefulWidget {
  const _CreateMeetingDialog();

  @override
  State<_CreateMeetingDialog> createState() => _CreateMeetingDialogState();
}

class _CreateMeetingDialogState extends State<_CreateMeetingDialog> {
  final title = TextEditingController();
  final meetingType = TextEditingController();
  final meetingDate = TextEditingController();
  final meetingTime = TextEditingController();
  final location = TextEditingController();
  final chairperson = TextEditingController();
  final secretary = TextEditingController();
  final notes = TextEditingController();
  final participantName = TextEditingController();
  final participantTitle = TextEditingController();
  final agendaTitle = TextEditingController();
  final agendaDescription = TextEditingController();
  final opinionText = TextEditingController();
  final decisionText = TextEditingController();

  TemplateSummary? selectedTemplate;
  Map<String, TemplateField> fieldDefinitions = <String, TemplateField>{};
  bool participantAttended = true;
  Map<String, TextEditingController> fieldControllers =
      <String, TextEditingController>{};
  final List<MeetingParticipant> participants = <MeetingParticipant>[];
  final List<AgendaItem> agendas = <AgendaItem>[];

  @override
  void dispose() {
    title.dispose();
    meetingType.dispose();
    meetingDate.dispose();
    meetingTime.dispose();
    location.dispose();
    chairperson.dispose();
    secretary.dispose();
    notes.dispose();
    participantName.dispose();
    participantTitle.dispose();
    agendaTitle.dispose();
    agendaDescription.dispose();
    opinionText.dispose();
    decisionText.dispose();
    for (final controller in fieldControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _selectTemplate(TemplateSummary? template) async {
    setState(() {
      selectedTemplate = template;
      fieldDefinitions = <String, TemplateField>{};
    });
    for (final controller in fieldControllers.values) {
      controller.dispose();
    }
    fieldControllers = <String, TextEditingController>{};
    if (template == null) return;
    final record = await context.read<TemplateRepository>().getById(
      template.id,
    );
    if (record == null || !mounted || selectedTemplate?.id != template.id) {
      return;
    }
    for (final controller in fieldControllers.values) {
      controller.dispose();
    }
    setState(() {
      fieldDefinitions = <String, TemplateField>{
        for (final field in record.document.fields) field.key: field,
      };
      fieldControllers = <String, TextEditingController>{
        for (final field in record.document.fields)
          field.key: TextEditingController(text: field.defaultValue ?? ''),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.xxl),
      child: SizedBox(
        width: 760,
        height: 720,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Yeni toplantı',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TextField(
                      controller: title,
                      decoration: const InputDecoration(
                        labelText: 'Toplantı adı',
                        hintText: 'Örn. BEP Geliştirme Birimi Toplantısı',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _TemplateSelector(
                      selected: selectedTemplate,
                      onChanged: _selectTemplate,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: meetingType,
                            decoration: const InputDecoration(
                              labelText: 'Toplantı türü',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: TextField(
                            controller: meetingDate,
                            decoration: const InputDecoration(
                              labelText: 'Tarih',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: TextField(
                            controller: meetingTime,
                            decoration: const InputDecoration(
                              labelText: 'Saat',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: location,
                      decoration: const InputDecoration(labelText: 'Yer'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: chairperson,
                            decoration: const InputDecoration(
                              labelText: 'Toplantı başkanı',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: TextField(
                            controller: secretary,
                            decoration: const InputDecoration(
                              labelText: 'Sekreter',
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (fieldControllers.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpacing.xl),
                      const Text(
                        'ŞABLONDAN GELEN ALANLAR',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final entry in fieldControllers.entries)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: DynamicFieldInput(
                            field: fieldDefinitions[entry.key]!,
                            controller: entry.value,
                          ),
                        ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    _SectionTitle(title: 'Katılımcılar'),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: participantName,
                            decoration: const InputDecoration(
                              labelText: 'Ad soyad',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: TextField(
                            controller: participantTitle,
                            decoration: const InputDecoration(
                              labelText: 'Unvan / görev',
                            ),
                          ),
                        ),
                        FilterChip(
                          label: Text(
                            participantAttended ? 'Katıldı' : 'Katılmadı',
                          ),
                          selected: participantAttended,
                          onSelected: (value) =>
                              setState(() => participantAttended = value),
                        ),
                        IconButton(
                          tooltip: 'Katılımcı ekle',
                          onPressed: _addParticipant,
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                    for (final participant in participants)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          participant.name,
                          style: const TextStyle(fontSize: 12),
                        ),
                        subtitle: Text(
                          '${participant.title} · ${participant.attended ? 'Katıldı' : 'Katılmadı'}',
                          style: const TextStyle(fontSize: 10),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded, size: 16),
                          onPressed: () =>
                              setState(() => participants.remove(participant)),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    _SectionTitle(title: 'Gündem maddeleri'),
                    TextField(
                      controller: agendaTitle,
                      decoration: const InputDecoration(
                        labelText: 'Gündem başlığı',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: agendaDescription,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(labelText: 'Açıklama'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: opinionText,
                      decoration: const InputDecoration(
                        labelText: 'Katılımcı görüşü',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      controller: decisionText,
                      decoration: const InputDecoration(
                        labelText: 'Alınan karar',
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonalIcon(
                        onPressed: _addAgenda,
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('Gündem ekle'),
                      ),
                    ),
                    for (int i = 0; i < agendas.length; i++)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${i + 1}. ${agendas[i].title}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${agendas[i].opinions.length} görüş · ${agendas[i].decisions.length} karar',
                          style: const TextStyle(fontSize: 10),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded, size: 16),
                          onPressed: () => setState(() => agendas.removeAt(i)),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.lg),
                    TextField(
                      controller: notes,
                      minLines: 3,
                      maxLines: 5,
                      decoration: const InputDecoration(labelText: 'Ek notlar'),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Vazgeç'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.save_outlined, size: 16),
                    label: const Text('Taslak kaydet'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addParticipant() {
    if (participantName.text.trim().isEmpty) return;
    setState(() {
      participants.add(
        MeetingParticipant(
          id: '',
          name: participantName.text.trim(),
          title: participantTitle.text.trim(),
          attended: participantAttended,
        ),
      );
      participantName.clear();
      participantTitle.clear();
      participantAttended = true;
    });
  }

  void _addAgenda() {
    if (agendaTitle.text.trim().isEmpty) return;
    setState(() {
      agendas.add(
        AgendaItem(
          id: '',
          title: agendaTitle.text.trim(),
          description: agendaDescription.text.trim(),
          opinions: opinionText.text.trim().isEmpty
              ? const <ParticipantOpinion>[]
              : <ParticipantOpinion>[
                  ParticipantOpinion(id: '', text: opinionText.text.trim()),
                ],
          decisions: decisionText.text.trim().isEmpty
              ? const <MeetingDecision>[]
              : <MeetingDecision>[
                  MeetingDecision(
                    id: '',
                    text: decisionText.text.trim(),
                    number: 1,
                  ),
                ],
        ),
      );
      agendaTitle.clear();
      agendaDescription.clear();
      opinionText.clear();
      decisionText.clear();
    });
  }

  void _submit() {
    if (title.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Toplantı adı gereklidir.')));
      return;
    }
    Navigator.of(context).pop(
      MeetingDraft(
        title: title.text.trim(),
        meetingType: meetingType.text.trim(),
        templateId: selectedTemplate?.id,
        meetingDate: meetingDate.text.trim(),
        meetingTime: meetingTime.text.trim(),
        location: location.text.trim(),
        chairperson: chairperson.text.trim(),
        secretary: secretary.text.trim(),
        notes: notes.text.trim(),
        fieldValues: <String, String>{
          for (final entry in fieldControllers.entries)
            entry.key: entry.value.text.trim(),
        },
        participants: participants,
        agendaItems: agendas,
      ),
    );
  }
}

class _TemplateSelector extends StatelessWidget {
  const _TemplateSelector({required this.selected, required this.onChanged});

  final TemplateSummary? selected;
  final ValueChanged<TemplateSummary?> onChanged;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<TemplateSummary>>(
      future: context.read<TemplateRepository>().list(),
      builder: (context, snapshot) {
        final templates = snapshot.data ?? const <TemplateSummary>[];
        return DropdownButtonFormField<TemplateSummary>(
          initialValue: selected,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Şablon', isDense: true),
          items: <DropdownMenuItem<TemplateSummary>>[
            for (final template in templates)
              if (template.isActive)
                DropdownMenuItem(value: template, child: Text(template.name)),
          ],
          onChanged: onChanged,
        );
      },
    );
  }
}

class DynamicFieldInput extends StatefulWidget {
  const DynamicFieldInput({
    super.key,
    required this.field,
    required this.controller,
  });

  final TemplateField field;
  final TextEditingController controller;

  @override
  State<DynamicFieldInput> createState() => _DynamicFieldInputState();
}

class _DynamicFieldInputState extends State<DynamicFieldInput> {
  Set<String> get _selectedValues => widget.controller.text
      .split(',')
      .map((String value) => value.trim())
      .where((String value) => value.isNotEmpty)
      .toSet();

  @override
  Widget build(BuildContext context) {
    final TemplateField field = widget.field;
    final String label = '${field.label}${field.required ? ' *' : ''}';
    final String? helper = field.description.trim().isEmpty
        ? null
        : field.description.trim();

    if (field.type == TemplateFieldType.select && field.options.isNotEmpty) {
      final String? selected = field.options.contains(widget.controller.text)
          ? widget.controller.text
          : null;
      return DropdownButtonFormField<String>(
        key: ValueKey<String>('select-${field.key}'),
        initialValue: selected,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          isDense: true,
        ),
        hint: const Text('Seçim yapın'),
        items: <DropdownMenuItem<String>>[
          for (final String option in field.options)
            DropdownMenuItem<String>(value: option, child: Text(option)),
        ],
        onChanged: (String? value) {
          widget.controller.text = value ?? '';
        },
      );
    }

    if (field.type == TemplateFieldType.multiSelect &&
        field.options.isNotEmpty) {
      final Set<String> selected = _selectedValues;
      return InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          helperText: helper ?? 'Birden fazla öğe seçebilirsiniz.',
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.all(AppSpacing.md),
        ),
        child: Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            for (final String option in field.options)
              FilterChip(
                label: Text(option),
                selected: selected.contains(option),
                onSelected: (bool value) {
                  final Set<String> next = Set<String>.of(selected);
                  if (value) {
                    next.add(option);
                  } else {
                    next.remove(option);
                  }
                  final List<String> ordered = field.options
                      .where(next.contains)
                      .toList(growable: false);
                  widget.controller.text = ordered.join(', ');
                  setState(() {});
                },
              ),
          ],
        ),
      );
    }

    if (field.type == TemplateFieldType.boolean) {
      final bool selected =
          widget.controller.text.toLowerCase() == 'true' ||
          widget.controller.text == '1';
      return SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: helper == null ? null : Text(helper),
        value: selected,
        onChanged: (bool value) {
          widget.controller.text = value ? 'true' : 'false';
          setState(() {});
        },
      );
    }

    return TextField(
      controller: widget.controller,
      minLines: field.type == TemplateFieldType.longText ? 3 : 1,
      maxLines: field.type == TemplateFieldType.longText ? 5 : 1,
      keyboardType: field.type == TemplateFieldType.number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        isDense: true,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
