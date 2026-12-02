import 'dart:convert';

import '../../meetings/domain/meeting_record.dart';
import '../../templates/domain/template_document.dart';

class DocumentComposer {
  TemplateDocument compose({
    required TemplateDocument template,
    required MeetingRecord meeting,
  }) {
    final substitutions = <String, String>{
      for (final entry in meeting.fieldValues.entries) entry.key: entry.value,
      'TOPLANTI_ADI': meeting.title,
      'TOPLANTI_TURU': meeting.meetingType,
      'TOPLANTI_TARIHI': meeting.meetingDate,
      'TOPLANTI_SAATI': meeting.meetingTime,
      'TOPLANTI_YERI': meeting.location,
      'BASKAN_ADI': meeting.chairperson,
      'SEKRETER_ADI': meeting.secretary,
    };
    final resolvedBlocks = _resolveBlocks(
      template.blocks,
      substitutions,
      meeting,
    );
    return template.copyWith(blocks: resolvedBlocks);
  }

  List<TemplateBlock> _resolveBlocks(
    List<TemplateBlock> blocks,
    Map<String, String> substitutions,
    MeetingRecord meeting,
  ) {
    final output = <TemplateBlock>[];
    for (final block in blocks) {
      if (block.type == TemplateBlockType.repeatable) {
        final repeated = _repeatBlock(block, substitutions, meeting);
        output.addAll(repeated);
      } else if (block.type == TemplateBlockType.conditional) {
        final include = _evaluate(block.condition, substitutions, meeting);
        output.addAll(
          _resolveBlocks(
            include ? block.thenBlocks : block.elseBlocks,
            substitutions,
            meeting,
          ),
        );
      } else {
        output.add(_resolveBlock(block, substitutions));
      }
    }
    return output;
  }

  TemplateBlock _resolveBlock(
    TemplateBlock block,
    Map<String, String> substitutions,
  ) {
    if (block.type == TemplateBlockType.field) {
      final value = substitutions[block.fieldKey] ?? '';
      return block.copyWith(fieldKey: '', text: value);
    }
    final text = _replaceTokens(block.text, substitutions);
    final tableRows = block.tableRows
        .map(
          (row) => row
              .map((cell) => _replaceTokens(cell, substitutions))
              .toList(growable: false),
        )
        .toList(growable: false);
    final items = block.items
        .map((item) => _replaceTokens(item, substitutions))
        .toList(growable: false);
    return block.copyWith(text: text, tableRows: tableRows, items: items);
  }

  List<TemplateBlock> _repeatBlock(
    TemplateBlock block,
    Map<String, String> substitutions,
    MeetingRecord meeting,
  ) {
    final output = <TemplateBlock>[];
    if (block.repeatSource == 'participants') {
      for (int i = 0; i < meeting.participants.length; i++) {
        final participant = meeting.participants[i];
        final values = <String, String>{
          ...substitutions,
          'item.number': '${i + 1}',
          'item.name': participant.name,
          'item.title': participant.title,
          'item.attendanceLabel': participant.attended
              ? 'Katıldı'
              : 'Katılmadı',
        };
        output.addAll(_resolveBlocks(block.itemTemplate, values, meeting));
      }
    } else if (block.repeatSource == 'agendaItems') {
      for (int i = 0; i < meeting.agendaItems.length; i++) {
        final agenda = meeting.agendaItems[i];
        final values = <String, String>{
          ...substitutions,
          'item.number': '${i + 1}',
          'item.title': agenda.title,
          'item.description': agenda.description,
        };
        output.addAll(_resolveBlocks(block.itemTemplate, values, meeting));
      }
    } else if (block.repeatSource == 'decisions') {
      for (int i = 0; i < meeting.agendaItems.length; i++) {
        for (final decision in meeting.agendaItems[i].decisions) {
          final values = <String, String>{
            ...substitutions,
            'item.number': '${decision.number}',
            'item.text': decision.text,
          };
          output.addAll(_resolveBlocks(block.itemTemplate, values, meeting));
        }
      }
    }
    if (output.isEmpty && block.emptyText.trim().isNotEmpty) {
      return <TemplateBlock>[
        TemplateBlock(
          id: '${block.id}-empty',
          type: TemplateBlockType.paragraph,
          text: block.emptyText,
        ),
      ];
    }
    return output;
  }

  bool _evaluate(
    TemplateCondition condition,
    Map<String, String> substitutions,
    MeetingRecord meeting,
  ) {
    String left =
        substitutions[condition.left] ??
        substitutions[condition.left.replaceFirst('fields.', '')] ??
        '';
    if (condition.left == 'participants.absentCount') {
      left = '${meeting.participants.where((item) => !item.attended).length}';
    } else if (condition.left == 'participants.absentNames') {
      left = meeting.participants
          .where((item) => !item.attended)
          .map((item) => item.name)
          .join(', ');
    } else if (condition.left == 'participants.attendedCount') {
      left = '${meeting.participants.where((item) => item.attended).length}';
    }

    switch (condition.operator) {
      case 'isEmpty':
        return left.trim().isEmpty;
      case 'isTrue':
        return left.trim().toLowerCase() == 'true' ||
            left.trim() == '1' ||
            left.trim().toLowerCase() == 'evet';
      case 'isFalse':
        return left.trim().isEmpty ||
            left.trim().toLowerCase() == 'false' ||
            left.trim() == '0' ||
            left.trim().toLowerCase() == 'hayır';
      case 'equals':
        return left == (condition.right ?? '');
      case 'greaterThan':
        final a = num.tryParse(left);
        final b = num.tryParse(condition.right ?? '');
        return a != null && b != null && a > b;
      case 'isNotEmpty':
      default:
        return left.trim().isNotEmpty;
    }
  }

  String _replaceTokens(String text, Map<String, String> substitutions) {
    var output = text;
    final keys = <String>{...substitutions.keys};
    for (final match in RegExp(
      r'\{\{([^}]+)\}\}',
      caseSensitive: false,
    ).allMatches(output)) {
      keys.add(match.group(1)!);
    }
    for (final key in keys) {
      final value = substitutions[key] ?? '';
      output = output.replaceAll('{{$key}}', value);
    }
    return output;
  }

  Map<String, Object?> toDataSnapshot(
    TemplateDocument template,
    MeetingRecord meeting,
  ) {
    return <String, Object?>{
      'template': template.toJson(),
      'meeting': <String, Object?>{
        'id': meeting.id,
        'title': meeting.title,
        'fieldValues': meeting.fieldValues,
        'participants': meeting.participants
            .map(
              (item) => <String, Object?>{
                'name': item.name,
                'title': item.title,
                'attended': item.attended,
              },
            )
            .toList(),
        'agendaItems': meeting.agendaItems
            .map(
              (item) => <String, Object?>{
                'title': item.title,
                'description': item.description,
              },
            )
            .toList(),
      },
    };
  }

  String encodeSnapshot(TemplateDocument document) {
    return jsonEncode(document.toJson());
  }
}
