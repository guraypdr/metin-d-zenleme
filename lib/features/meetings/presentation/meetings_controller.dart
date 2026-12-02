import 'package:flutter/foundation.dart';

import '../data/meeting_repository.dart';
import '../domain/meeting_record.dart';

class MeetingsController extends ChangeNotifier {
  MeetingsController(this._repository);
  final MeetingRepository _repository;

  List<MeetingSummary> _items = const <MeetingSummary>[];
  bool _isLoading = true;
  String? _errorMessage;
  String _search = '';

  List<MeetingSummary> get items => _items;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get search => _search;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _items = await _repository.list(search: _search);
    } catch (error) {
      _errorMessage = 'Toplantılar yüklenemedi: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearch(String value) {
    _search = value;
    load();
  }

  Future<String?> create(MeetingDraft draft) async {
    try {
      await _repository.create(
        title: draft.title,
        meetingType: draft.meetingType,
        templateId: draft.templateId,
        meetingDate: draft.meetingDate,
        meetingTime: draft.meetingTime,
        location: draft.location,
        chairperson: draft.chairperson,
        secretary: draft.secretary,
        notes: draft.notes,
        fieldValues: draft.fieldValues,
        participants: draft.participants,
        agendaItems: draft.agendaItems,
      );
      await load();
      return null;
    } on MeetingRepositoryException catch (error) {
      return error.message;
    } catch (error) {
      return 'Toplantı kaydedilemedi: $error';
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _repository.delete(id);
      await load();
      return null;
    } catch (error) {
      return 'Toplantı silinemedi: $error';
    }
  }
}

class MeetingDraft {
  const MeetingDraft({
    required this.title,
    required this.meetingType,
    this.templateId,
    this.meetingDate = '',
    this.meetingTime = '',
    this.location = '',
    this.chairperson = '',
    this.secretary = '',
    this.notes = '',
    this.fieldValues = const <String, String>{},
    this.participants = const <MeetingParticipant>[],
    this.agendaItems = const <AgendaItem>[],
  });

  final String title;
  final String meetingType;
  final String? templateId;
  final String meetingDate;
  final String meetingTime;
  final String location;
  final String chairperson;
  final String secretary;
  final String notes;
  final Map<String, String> fieldValues;
  final List<MeetingParticipant> participants;
  final List<AgendaItem> agendaItems;
}
