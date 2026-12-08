import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the application's SQLite database and owns its schema.
class AppDatabase {
  const AppDatabase._();

  static const fileName = 'udemy_tracker.db';
  static const schemaVersion = 1;

  /// [factory] and [path] are injectable so tests can use an in-memory
  /// database through `sqflite_common_ffi`.
  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await dbFactory.getDatabasesPath(), fileName);
    return dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) => _createSchema(db),
      ),
    );
  }

  static Future<void> _createSchema(Database db) async {
    final batch = db.batch()
      ..execute('''
        CREATE TABLE courses (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          total_duration_minutes INTEGER NOT NULL,
          total_sections INTEGER NOT NULL,
          daily_study_minutes INTEGER NOT NULL DEFAULT 0,
          start_date TEXT NOT NULL,
          total_days INTEGER NOT NULL,
          completed_minutes INTEGER NOT NULL DEFAULT 0,
          streak INTEGER NOT NULL DEFAULT 0,
          today_completed_minutes INTEGER NOT NULL DEFAULT 0,
          last_study_date TEXT,
          target_date TEXT
        )
      ''')
      ..execute('''
        CREATE TABLE study_sessions (
          id TEXT PRIMARY KEY,
          course_id TEXT NOT NULL
            REFERENCES courses(id) ON DELETE CASCADE,
          started_at TEXT NOT NULL,
          ended_at TEXT NOT NULL,
          duration_minutes INTEGER NOT NULL,
          source TEXT NOT NULL
        )
      ''')
      ..execute(
        'CREATE INDEX idx_study_sessions_course ON study_sessions(course_id)',
      )
      ..execute(
        'CREATE INDEX idx_study_sessions_ended ON study_sessions(ended_at)',
      )
      ..execute('''
        CREATE TABLE settings (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        )
      ''');
    await batch.commit(noResult: true);
  }
}
