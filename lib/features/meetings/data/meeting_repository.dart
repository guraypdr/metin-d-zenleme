import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/utils/id_generator.dart';
import '../../../shared/models/document_status.dart';
import '../domain/meeting_record.dart';

class MeetingRepositoryException implements Exception {
  const MeetingRepositoryException(this.message);
  final String message;
  @override
  String toString() => message;
}

class MeetingRepository {
  MeetingRepository(this._database);
  final AppDatabase _database;

  Future<List<MeetingSummary>> list({String search = ''}) async {
    final rows = await _database.db.rawQuery('''
      SELECT m.id, m.title, m.meeting_type, m.status,
             m.created_at, m.updated_at, t.name AS template_name
      FROM meetings m
      LEFT JOIN templates t ON t.id = m.template_id
      ORDER BY m.updated_at DESC
    ''');

    final query = search.trim().toLowerCase();
    return rows
        .map(_mapSummary)
        .whereType<MeetingSummary>()
        .where((MeetingSummary item) {
          if (query.isEmpty) return true;
          return '${item.title} ${item.meetingType} ${item.templateName}'
              .toLowerCase()
              .contains(query);
        })
        .toList(growable: false);
  }

  MeetingSummary? _mapSummary(Map<String, Object?> row) {
    final id = row['id'] as String?;
    if (id == null) return null;
    final created = AppDateFormatters.tryParse(row['created_at']);
    final updated = AppDateFormatters.tryParse(row['updated_at']);
    if (created == null || updated == null) return null;
    return MeetingSummary(
      id: id,
      title: row['title'] as String? ?? 'Adsız toplantı',
      meetingType: row['meeting_type'] as String? ?? '',
      status: DocumentStatus.fromDatabase(row['status']),
      createdAt: created,
      updatedAt: updated,
      templateName: row['template_name'] as String? ?? '',
    );
  }

  Future<MeetingRecord?> getById(String id) async {
    final rows = await _database.db.query(
      'meetings',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;

    final fieldRows = await _database.db.query(
      'meeting_field_values',
      where: 'meeting_id = ?',
      whereArgs: <Object?>[id],
    );
    final fieldValues = <String, String>{};
    for (final fieldRow in fieldRows) {
      final raw = fieldRow['value_json']?.toString() ?? '';
      try {
        final decoded = jsonDecode(raw);
        fieldValues[fieldRow['field_key'] as String] = decoded is String
            ? decoded
            : raw;
      } catch (_) {
        fieldValues[fieldRow['field_key'] as String] = raw;
      }
    }

    final participantRows = await _database.db.query(
      'meeting_participants',
      where: 'meeting_id = ?',
      whereArgs: <Object?>[id],
      orderBy: 'sort_order ASC',
    );
    final participants = participantRows
        .map((participantRow) {
          return MeetingParticipant(
            id: participantRow['id'] as String,
            name: participantRow['name'] as String,
            title: participantRow['title'] as String? ?? '',
            attended: participantRow['attendance_status'] == 'attended',
          );
        })
        .toList(growable: false);

    final agendaRows = await _database.db.query(
      'agenda_items',
      where: 'meeting_id = ?',
      whereArgs: <Object?>[id],
      orderBy: 'sort_order ASC',
    );
    final agendaItems = <AgendaItem>[];
    for (final agendaRow in agendaRows) {
      final agendaId = agendaRow['id'] as String;
      final opinionRows = await _database.db.query(
        'participant_opinions',
        where: 'agenda_item_id = ?',
        whereArgs: <Object?>[agendaId],
        orderBy: 'sort_order ASC',
      );
      final decisionRows = await _database.db.query(
        'decisions',
        where: 'agenda_item_id = ?',
        whereArgs: <Object?>[agendaId],
        orderBy: 'sort_order ASC',
      );
      agendaItems.add(
        AgendaItem(
          id: agendaId,
          title: agendaRow['title'] as String,
          description: agendaRow['description'] as String? ?? '',
          opinions: opinionRows
              .map(
                (opinionRow) => ParticipantOpinion(
                  id: opinionRow['id'] as String,
                  participantId: opinionRow['participant_id'] as String?,
                  text: opinionRow['opinion_text'] as String,
                ),
              )
              .toList(growable: false),
          decisions: decisionRows
              .map(
                (decisionRow) => MeetingDecision(
                  id: decisionRow['id'] as String,
                  text: decisionRow['decision_text'] as String,
                  number: decisionRow['decision_number'] as int,
                ),
              )
              .toList(growable: false),
        ),
      );
    }

    return MeetingRecord(
      id: id,
      title: row['title'] as String,
      templateId: row['template_id'] as String?,
      templateVersion: row['template_version'] as int? ?? 1,
      meetingType: row['meeting_type'] as String? ?? '',
      meetingDate: row['meeting_date'] as String? ?? '',
      meetingTime: row['meeting_time'] as String? ?? '',
      location: row['location'] as String? ?? '',
      chairperson: row['chairperson'] as String? ?? '',
      secretary: row['secretary'] as String? ?? '',
      status: DocumentStatus.fromDatabase(row['status']),
      notes: row['notes'] as String? ?? '',
      fieldValues: fieldValues,
      participants: participants,
      agendaItems: agendaItems,
    );
  }

  Future<MeetingRecord> create({
    required String title,
    required String meetingType,
    String? templateId,
    String meetingDate = '',
    String meetingTime = '',
    String location = '',
    String chairperson = '',
    String secretary = '',
    String notes = '',
    Map<String, String> fieldValues = const <String, String>{},
    List<MeetingParticipant> participants = const <MeetingParticipant>[],
    List<AgendaItem> agendaItems = const <AgendaItem>[],
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw const MeetingRepositoryException('Toplantı adı boş olamaz.');
    }

    int templateVersion = 1;
    if (templateId != null) {
      final templateRows = await _database.db.query(
        'templates',
        columns: <String>['version'],
        where: 'id = ?',
        whereArgs: <Object?>[templateId],
        limit: 1,
      );
      if (templateRows.isNotEmpty) {
        templateVersion = templateRows.first['version'] as int? ?? 1;
      }
    }

    final id = IdGenerator.newId(prefix: 'meet');
    final now = AppDateFormatters.nowForDatabase();
    await _database.transaction((Transaction txn) async {
      await txn.insert('meetings', <String, Object?>{
        'id': id,
        'template_id': templateId,
        'template_version': templateVersion,
        'title': cleanTitle,
        'meeting_type': meetingType.trim(),
        'meeting_date': meetingDate.isEmpty ? null : meetingDate,
        'meeting_time': meetingTime.isEmpty ? null : meetingTime,
        'location': location.trim(),
        'chairperson': chairperson.trim(),
        'secretary': secretary.trim(),
        'status': 'draft',
        'notes': notes.trim(),
        'created_at': now,
        'updated_at': now,
      });

      for (final entry in fieldValues.entries) {
        await txn.insert('meeting_field_values', <String, Object?>{
          'id': IdGenerator.newId(prefix: 'fv'),
          'meeting_id': id,
          'field_key': entry.key,
          'value_json': jsonEncode(entry.value),
          'updated_at': now,
        });
      }

      for (int i = 0; i < participants.length; i++) {
        final participant = participants[i];
        await txn.insert('meeting_participants', <String, Object?>{
          'id': participant.id.isEmpty
              ? IdGenerator.newId(prefix: 'part')
              : participant.id,
          'meeting_id': id,
          'name': participant.name.trim(),
          'title': participant.title.trim(),
          'attendance_status': participant.attended ? 'attended' : 'absent',
          'sort_order': i,
          'created_at': now,
        });
      }

      for (int i = 0; i < agendaItems.length; i++) {
        final agenda = agendaItems[i];
        final agendaId = agenda.id.isEmpty
            ? IdGenerator.newId(prefix: 'agenda')
            : agenda.id;
        await txn.insert('agenda_items', <String, Object?>{
          'id': agendaId,
          'meeting_id': id,
          'title': agenda.title.trim(),
          'description': agenda.description.trim(),
          'sort_order': i,
          'created_at': now,
          'updated_at': now,
        });
        for (int j = 0; j < agenda.opinions.length; j++) {
          final opinion = agenda.opinions[j];
          await txn.insert('participant_opinions', <String, Object?>{
            'id': opinion.id.isEmpty
                ? IdGenerator.newId(prefix: 'op')
                : opinion.id,
            'agenda_item_id': agendaId,
            'participant_id': opinion.participantId,
            'opinion_text': opinion.text.trim(),
            'sort_order': j,
            'created_at': now,
          });
        }
        for (int j = 0; j < agenda.decisions.length; j++) {
          final decision = agenda.decisions[j];
          await txn.insert('decisions', <String, Object?>{
            'id': decision.id.isEmpty
                ? IdGenerator.newId(prefix: 'dec')
                : decision.id,
            'agenda_item_id': agendaId,
            'decision_text': decision.text.trim(),
            'decision_number': j + 1,
            'sort_order': j,
            'created_at': now,
            'updated_at': now,
          });
        }
      }
    });

    return (await getById(id))!;
  }

  Future<void> delete(String id) async {
    await _database.db.delete(
      'meetings',
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }
}
