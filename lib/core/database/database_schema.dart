import 'package:sqflite_common/sqlite_api.dart';

/// Veritabanı şeması.
///
/// Şema sürümü `PRAGMA user_version` ile takip edilir. Her yeni sürüm
/// [DatabaseMigrations] listesine eklenir; mevcut sürümler değiştirilmez.
abstract final class DatabaseSchema {
  static const int initialVersion = 1;

  static const List<String> _initialStatements = <String>[
    '''
    CREATE TABLE templates (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      category TEXT NOT NULL DEFAULT 'Genel',
      content_json TEXT NOT NULL,
      version INTEGER NOT NULL DEFAULT 1,
      is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    '''
    CREATE TABLE template_fields (
      id TEXT PRIMARY KEY,
      template_id TEXT NOT NULL,
      field_key TEXT NOT NULL,
      label TEXT NOT NULL,
      field_type TEXT NOT NULL,
      is_required INTEGER NOT NULL DEFAULT 0 CHECK (is_required IN (0, 1)),
      default_value TEXT,
      description TEXT NOT NULL DEFAULT '',
      options_json TEXT NOT NULL DEFAULT '[]',
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE (template_id, field_key),
      FOREIGN KEY (template_id) REFERENCES templates (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE meetings (
      id TEXT PRIMARY KEY,
      template_id TEXT,
      template_version INTEGER NOT NULL DEFAULT 1,
      title TEXT NOT NULL,
      meeting_type TEXT NOT NULL DEFAULT '',
      meeting_date TEXT,
      meeting_time TEXT,
      location TEXT NOT NULL DEFAULT '',
      chairperson TEXT NOT NULL DEFAULT '',
      secretary TEXT NOT NULL DEFAULT '',
      status TEXT NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'completed', 'archived')),
      notes TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (template_id) REFERENCES templates (id) ON DELETE SET NULL
    )
    ''',
    '''
    CREATE TABLE meeting_field_values (
      id TEXT PRIMARY KEY,
      meeting_id TEXT NOT NULL,
      field_key TEXT NOT NULL,
      value_json TEXT,
      updated_at TEXT NOT NULL,
      UNIQUE (meeting_id, field_key),
      FOREIGN KEY (meeting_id) REFERENCES meetings (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE meeting_participants (
      id TEXT PRIMARY KEY,
      meeting_id TEXT NOT NULL,
      name TEXT NOT NULL,
      title TEXT NOT NULL DEFAULT '',
      attendance_status TEXT NOT NULL DEFAULT 'attended'
        CHECK (attendance_status IN ('attended', 'absent')),
      person_ref TEXT,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      FOREIGN KEY (meeting_id) REFERENCES meetings (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE agenda_items (
      id TEXT PRIMARY KEY,
      meeting_id TEXT NOT NULL,
      title TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (meeting_id) REFERENCES meetings (id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE participant_opinions (
      id TEXT PRIMARY KEY,
      agenda_item_id TEXT NOT NULL,
      participant_id TEXT,
      opinion_text TEXT NOT NULL,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      FOREIGN KEY (agenda_item_id) REFERENCES agenda_items (id)
        ON DELETE CASCADE,
      FOREIGN KEY (participant_id) REFERENCES meeting_participants (id)
        ON DELETE SET NULL
    )
    ''',
    '''
    CREATE TABLE decisions (
      id TEXT PRIMARY KEY,
      agenda_item_id TEXT NOT NULL,
      decision_text TEXT NOT NULL,
      decision_number INTEGER NOT NULL DEFAULT 0,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (agenda_item_id) REFERENCES agenda_items (id)
        ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE documents (
      id TEXT PRIMARY KEY,
      meeting_id TEXT,
      template_id TEXT,
      template_version INTEGER NOT NULL DEFAULT 1,
      template_name TEXT NOT NULL DEFAULT '',
      category TEXT NOT NULL DEFAULT '',
      title TEXT NOT NULL,
      content_snapshot TEXT NOT NULL,
      data_snapshot TEXT NOT NULL DEFAULT '{}',
      template_snapshot TEXT NOT NULL DEFAULT '{}',
      status TEXT NOT NULL DEFAULT 'draft'
        CHECK (status IN ('draft', 'completed', 'archived')),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (meeting_id) REFERENCES meetings (id) ON DELETE SET NULL,
      FOREIGN KEY (template_id) REFERENCES templates (id) ON DELETE SET NULL
    )
    ''',
    '''
    CREATE TABLE app_settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
    ''',
    'CREATE INDEX idx_templates_updated ON templates (updated_at DESC)',
    'CREATE INDEX idx_templates_active ON templates (is_active, updated_at DESC)',
    'CREATE INDEX idx_template_fields_template ON template_fields (template_id, sort_order)',
    'CREATE INDEX idx_meetings_date ON meetings (meeting_date)',
    'CREATE INDEX idx_meetings_template ON meetings (template_id)',
    'CREATE INDEX idx_meeting_field_values_meeting ON meeting_field_values (meeting_id)',
    'CREATE INDEX idx_participants_meeting ON meeting_participants (meeting_id, sort_order)',
    'CREATE INDEX idx_agenda_meeting ON agenda_items (meeting_id, sort_order)',
    'CREATE INDEX idx_opinions_agenda ON participant_opinions (agenda_item_id, sort_order)',
    'CREATE INDEX idx_opinions_participant ON participant_opinions (participant_id)',
    'CREATE INDEX idx_decisions_agenda ON decisions (agenda_item_id, sort_order)',
    'CREATE INDEX idx_documents_updated ON documents (updated_at DESC)',
    'CREATE INDEX idx_documents_status ON documents (status, updated_at DESC)',
    'CREATE INDEX idx_documents_meeting ON documents (meeting_id)',
    'CREATE INDEX idx_documents_template ON documents (template_id)',
  ];

  static Future<void> createInitial(DatabaseExecutor db) async {
    for (final String statement in _initialStatements) {
      await db.execute(statement);
    }
  }
}
