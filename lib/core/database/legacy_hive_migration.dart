import 'package:hive/hive.dart';
import 'package:sqflite/sqflite.dart';
import '../../features/courses/data/course_model.dart';
import '../../features/study/data/study_session_model.dart';
import '../settings/daily_capacity_repository.dart';

/// One-time import of data written by the earlier Hive-based prototype.
///
/// Hive must already be initialised (`Hive.initFlutter()` in the app,
/// `Hive.init(path)` in tests). Hive files are left on disk untouched; a flag
/// in `settings` prevents the import from running twice.
class LegacyHiveMigration {
  LegacyHiveMigration(this._db);

  static const migratedFlagKey = 'legacyHiveMigrated';
  static const courseBoxName = 'courses';
  static const sessionBoxName = 'studySessions';
  static const settingsBoxName = 'settings';

  final Database _db;

  Future<bool> get isDone async {
    final rows = await _db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [migratedFlagKey],
    );
    return rows.isNotEmpty;
  }

  /// Returns the number of imported courses and sessions.
  Future<({int courses, int sessions})> run() async {
    if (await isDone) {
      return (courses: 0, sessions: 0);
    }
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(LegacyCourseAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(LegacyStudySessionAdapter());
    }

    final courses = await _readValues<Course>(courseBoxName);
    final sessions = await _readValues<StudySession>(sessionBoxName);
    final settings = await _readMap<int>(settingsBoxName);
    final capacity = settings[dailyAvailableMinutesKey];
    final courseIds = {for (final course in courses) course.id};

    var importedSessions = 0;
    await _db.transaction((txn) async {
      for (final course in courses) {
        await txn.insert(
          'courses',
          course.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      for (final session in sessions) {
        // Sessions of deleted courses would violate the foreign key.
        if (!courseIds.contains(session.courseId)) {
          continue;
        }
        await txn.insert(
          'study_sessions',
          session.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        importedSessions++;
      }
      if (capacity != null && capacity > 0) {
        await DailyCapacityRepository(txn).setDailyAvailableMinutes(capacity);
      }
      await txn.insert('settings', {
        'key': migratedFlagKey,
        'value': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });

    return (courses: courses.length, sessions: importedSessions);
  }

  Future<List<T>> _readValues<T>(String name) async {
    if (!await Hive.boxExists(name)) {
      return const [];
    }
    final box = await Hive.openBox<T>(name);
    try {
      return box.values.toList();
    } finally {
      await box.close();
    }
  }

  Future<Map<dynamic, T>> _readMap<T>(String name) async {
    if (!await Hive.boxExists(name)) {
      return const {};
    }
    final box = await Hive.openBox<T>(name);
    try {
      return box.toMap();
    } finally {
      await box.close();
    }
  }
}

/// Binary format of the Hive prototype's `Course` (typeId 0).
class LegacyCourseAdapter extends TypeAdapter<Course> {
  @override
  final int typeId = 0;

  @override
  Course read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Course(
      id: fields[0] as String,
      title: fields[1] as String,
      totalDurationMinutes: fields[2] as int,
      totalSections: fields[3] as int,
      dailyStudyMinutes: (fields[4] as int?) ?? 0,
      startDate: fields[5] as DateTime,
      completedMinutes: (fields[6] as int?) ?? 0,
      streak: (fields[7] as int?) ?? 0,
      totalDays: (fields[8] as int?) ?? 1,
      todayCompletedMinutes: (fields[9] as int?) ?? 0,
      lastStudyDate: fields[10] as DateTime?,
      targetDate: fields[11] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, Course obj) {
    writer
      ..writeByte(12)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.totalDurationMinutes)
      ..writeByte(3)
      ..write(obj.totalSections)
      ..writeByte(4)
      ..write(obj.dailyStudyMinutes)
      ..writeByte(5)
      ..write(obj.startDate)
      ..writeByte(6)
      ..write(obj.completedMinutes)
      ..writeByte(7)
      ..write(obj.streak)
      ..writeByte(8)
      ..write(obj.totalDays)
      ..writeByte(9)
      ..write(obj.todayCompletedMinutes)
      ..writeByte(10)
      ..write(obj.lastStudyDate)
      ..writeByte(11)
      ..write(obj.targetDate);
  }
}

/// Binary format of the Hive prototype's `StudySession` (typeId 1).
class LegacyStudySessionAdapter extends TypeAdapter<StudySession> {
  @override
  final int typeId = 1;

  @override
  StudySession read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (var i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return StudySession(
      id: fields[0] as String,
      courseId: fields[1] as String,
      startedAt: fields[2] as DateTime,
      endedAt: fields[3] as DateTime,
      durationMinutes: fields[4] as int,
      source: StudySessionSource.fromStorage(fields[5] as String),
    );
  }

  @override
  void write(BinaryWriter writer, StudySession obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.courseId)
      ..writeByte(2)
      ..write(obj.startedAt)
      ..writeByte(3)
      ..write(obj.endedAt)
      ..writeByte(4)
      ..write(obj.durationMinutes)
      ..writeByte(5)
      ..write(obj.source.storageValue);
  }
}
