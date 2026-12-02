import '../../../shared/models/document_status.dart';

class MeetingParticipant {
  const MeetingParticipant({
    required this.id,
    required this.name,
    this.title = '',
    this.attended = true,
  });

  final String id;
  final String name;
  final String title;
  final bool attended;

  MeetingParticipant copyWith({
    String? id,
    String? name,
    String? title,
    bool? attended,
  }) {
    return MeetingParticipant(
      id: id ?? this.id,
      name: name ?? this.name,
      title: title ?? this.title,
      attended: attended ?? this.attended,
    );
  }
}

class ParticipantOpinion {
  const ParticipantOpinion({
    required this.id,
    this.participantId,
    required this.text,
  });

  final String id;
  final String? participantId;
  final String text;
}

class MeetingDecision {
  const MeetingDecision({
    required this.id,
    required this.text,
    required this.number,
  });

  final String id;
  final String text;
  final int number;
}

class AgendaItem {
  const AgendaItem({
    required this.id,
    required this.title,
    this.description = '',
    this.opinions = const <ParticipantOpinion>[],
    this.decisions = const <MeetingDecision>[],
  });

  final String id;
  final String title;
  final String description;
  final List<ParticipantOpinion> opinions;
  final List<MeetingDecision> decisions;

  AgendaItem copyWith({
    String? id,
    String? title,
    String? description,
    List<ParticipantOpinion>? opinions,
    List<MeetingDecision>? decisions,
  }) {
    return AgendaItem(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      opinions: opinions ?? this.opinions,
      decisions: decisions ?? this.decisions,
    );
  }
}

class MeetingSummary {
  const MeetingSummary({
    required this.id,
    required this.title,
    required this.meetingType,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.templateName = '',
  });

  final String id;
  final String title;
  final String meetingType;
  final DocumentStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String templateName;
}

class MeetingRecord {
  const MeetingRecord({
    required this.id,
    required this.title,
    required this.templateId,
    required this.templateVersion,
    required this.meetingType,
    required this.meetingDate,
    required this.meetingTime,
    required this.location,
    required this.chairperson,
    required this.secretary,
    required this.status,
    required this.notes,
    required this.fieldValues,
    required this.participants,
    required this.agendaItems,
  });

  final String id;
  final String title;
  final String? templateId;
  final int templateVersion;
  final String meetingType;
  final String meetingDate;
  final String meetingTime;
  final String location;
  final String chairperson;
  final String secretary;
  final DocumentStatus status;
  final String notes;
  final Map<String, String> fieldValues;
  final List<MeetingParticipant> participants;
  final List<AgendaItem> agendaItems;
}
