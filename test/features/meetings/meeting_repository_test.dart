import 'package:flutter_test/flutter_test.dart';
import 'package:tutanak_studyosu/core/database/app_database.dart';
import 'package:tutanak_studyosu/features/meetings/data/meeting_repository.dart';
import 'package:tutanak_studyosu/features/meetings/domain/meeting_record.dart';

void main() {
  setUpAll(AppDatabase.ensureInitialized);

  late AppDatabase database;
  late MeetingRepository repository;

  setUp(() async {
    database = await AppDatabase.openInMemory();
    repository = MeetingRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'toplantı, dinamik alan, katılımcı, gündem, görüş ve karar kaydeder',
    () async {
      final MeetingRecord meeting = await repository.create(
        title: 'BEP Geliştirme Birimi',
        meetingType: 'BEP',
        meetingDate: '2026-12-02',
        meetingTime: '10:30',
        location: 'Toplantı Salonu',
        chairperson: 'Ayşe Yılmaz',
        secretary: 'Mehmet Demir',
        fieldValues: <String, String>{'TOPLANTI_TARIHI': '2026-12-02'},
        participants: <MeetingParticipant>[
          const MeetingParticipant(
            id: '',
            name: 'Ayşe Yılmaz',
            title: 'BEP Birim Başkanı',
            attended: true,
          ),
          const MeetingParticipant(
            id: '',
            name: 'Ali Kaya',
            title: 'Öğretmen',
            attended: false,
          ),
        ],
        agendaItems: <AgendaItem>[
          const AgendaItem(
            id: '',
            title: 'Bireyselleştirilmiş eğitim planı',
            description: 'Yeni dönem planı görüşüldü.',
            opinions: <ParticipantOpinion>[
              ParticipantOpinion(id: '', text: 'Plan uygulanabilir.'),
            ],
            decisions: <MeetingDecision>[
              MeetingDecision(id: '', text: 'Plan kabul edildi.', number: 1),
            ],
          ),
        ],
      );

      expect(meeting.title, 'BEP Geliştirme Birimi');
      expect(meeting.fieldValues['TOPLANTI_TARIHI'], '2026-12-02');
      expect(meeting.participants, hasLength(2));
      expect(meeting.participants[1].attended, isFalse);
      expect(meeting.agendaItems, hasLength(1));
      expect(meeting.agendaItems.single.opinions, hasLength(1));
      expect(meeting.agendaItems.single.decisions, hasLength(1));
    },
  );

  test('toplantı listelenir ve silinir', () async {
    final MeetingRecord meeting = await repository.create(
      title: 'Zümre Toplantısı',
      meetingType: 'Zümre',
    );

    final items = await repository.list(search: 'zümre');
    expect(items, hasLength(1));
    expect(items.single.id, meeting.id);

    await repository.delete(meeting.id);
    expect(await repository.list(), isEmpty);
  });

  test('boş toplantı adı reddedilir', () async {
    expect(
      repository.create(title: '   ', meetingType: 'Genel'),
      throwsA(isA<MeetingRepositoryException>()),
    );
  });
}
