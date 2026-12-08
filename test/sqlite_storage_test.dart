import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:udemy_tracker/core/database/app_database.dart';
import 'package:udemy_tracker/core/database/legacy_hive_migration.dart';
import 'package:udemy_tracker/core/settings/daily_capacity_repository.dart';
import 'package:udemy_tracker/core/state/app_store.dart';
import 'package:udemy_tracker/features/courses/data/course_model.dart';
import 'package:udemy_tracker/features/courses/data/course_repository.dart';
import 'package:udemy_tracker/features/study/data/study_session_model.dart';

late Database db;

Course createCourse({String id = 'course-1', String title = 'Flutter'}) {
  return Course(
    id: id,
    title: title,
    totalDurationMinutes: 600,
    totalSections: 12,
    dailyStudyMinutes: 0,
    startDate: DateTime(2026, 9, 1),
    totalDays: 30,
    completedMinutes: 90,
    streak: 2,
    todayCompletedMinutes: 30,
    lastStudyDate: DateTime(2026, 9, 15, 21, 30),
    targetDate: DateTime(2026, 10, 1),
  );
}

void main() {
  sqfliteFfiInit();

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() => db.close());

  group('CourseRepository', () {
    test('round-trips every field, including nullable dates', () async {
      final repository = CourseRepository(db);
      final course = createCourse();
      final withoutDates = createCourse(id: 'course-2', title: 'Dart')
        ..lastStudyDate = null
        ..targetDate = null;

      await repository.insert(course);
      await repository.insert(withoutDates);
      final stored = await repository.getAll();

      expect(stored.map((c) => c.id), ['course-1', 'course-2']);
      expect(stored.first.toMap(), course.toMap());
      expect(stored.first.lastStudyDate, DateTime(2026, 9, 15, 21, 30));
      expect(stored.last.lastStudyDate, isNull);
      expect(stored.last.targetDate, isNull);
    });

    test('update and delete affect only the targeted course', () async {
      final repository = CourseRepository(db);
      await repository.insert(createCourse());
      await repository.insert(createCourse(id: 'course-2', title: 'Dart'));

      await repository.update(createCourse()..title = 'Flutter Advanced');
      await repository.delete('course-2');

      final stored = await repository.getAll();
      expect(stored.single.title, 'Flutter Advanced');
    });
  });

  group('DailyCapacityRepository', () {
    test('defaults until a value is saved, then persists it', () async {
      final repository = DailyCapacityRepository(db);
      expect(
        await repository.getDailyAvailableMinutes(),
        defaultDailyAvailableMinutes,
      );

      await repository.setDailyAvailableMinutes(90);
      await repository.setDailyAvailableMinutes(120);

      expect(await repository.getDailyAvailableMinutes(), 120);
    });

    test('rejects non-positive values', () {
      expect(
        () => DailyCapacityRepository(db).setDailyAvailableMinutes(0),
        throwsArgumentError,
      );
    });
  });

  group('AppStore', () {
    test('persists mutations and notifies listeners', () async {
      final store = await AppStore.load(db);
      var notifications = 0;
      store.addListener(() => notifications++);

      final course = createCourse()
        ..completedMinutes = 0
        ..todayCompletedMinutes = 0
        ..lastStudyDate = null;
      await store.addCourse(course);
      await store.recordProgress(
        course: course,
        requestedMinutes: 25,
        startedAt: DateTime(2026, 9, 16, 10),
        endedAt: DateTime(2026, 9, 16, 10, 25),
        source: StudySessionSource.timer,
      );
      await store.setDailyAvailableMinutes(45);

      expect(notifications, 3);
      final reloaded = await AppStore.load(db);
      expect(reloaded.courses.single.completedMinutes, 25);
      expect(reloaded.sessions.single.durationMinutes, 25);
      expect(reloaded.dailyAvailableMinutes, 45);
    });

    test('deleting a course cascades to its study sessions', () async {
      final store = await AppStore.load(db);
      final course = createCourse()..completedMinutes = 0;
      await store.addCourse(course);
      await store.recordProgress(
        course: course,
        requestedMinutes: 10,
        startedAt: DateTime(2026, 9, 16, 10),
        endedAt: DateTime(2026, 9, 16, 10, 10),
        source: StudySessionSource.quickAdd,
      );

      await store.deleteCourse(course.id);

      expect(store.courses, isEmpty);
      expect(store.sessions, isEmpty);
      final rows = await db.query('study_sessions');
      expect(rows, isEmpty);
    });
  });

  group('LegacyHiveMigration', () {
    late Directory hiveDirectory;

    setUp(() async {
      hiveDirectory = await Directory.systemTemp.createTemp('legacy_hive_');
      Hive.init(hiveDirectory.path);
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(LegacyCourseAdapter());
      }
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(LegacyStudySessionAdapter());
      }
    });

    tearDown(() async {
      await Hive.close();
      await hiveDirectory.delete(recursive: true);
    });

    test('imports Hive data once and skips orphaned sessions', () async {
      final courseBox = await Hive.openBox<Course>(
        LegacyHiveMigration.courseBoxName,
      );
      await courseBox.put('course-1', createCourse());
      final sessionBox = await Hive.openBox<StudySession>(
        LegacyHiveMigration.sessionBoxName,
      );
      for (final courseId in ['course-1', 'deleted-course']) {
        await sessionBox.put(
          'session-$courseId',
          StudySession(
            id: 'session-$courseId',
            courseId: courseId,
            startedAt: DateTime(2026, 9, 15, 21),
            endedAt: DateTime(2026, 9, 15, 21, 30),
            durationMinutes: 30,
            source: StudySessionSource.timer,
          ),
        );
      }
      final settingsBox = await Hive.openBox<int>(
        LegacyHiveMigration.settingsBoxName,
      );
      await settingsBox.put(dailyAvailableMinutesKey, 75);
      await Hive.close();

      final migration = LegacyHiveMigration(db);
      final firstRun = await migration.run();
      final secondRun = await migration.run();

      expect(firstRun, (courses: 1, sessions: 1));
      expect(secondRun, (courses: 0, sessions: 0));
      final store = await AppStore.load(db);
      expect(store.courses.single.toMap(), createCourse().toMap());
      expect(store.sessions.single.courseId, 'course-1');
      expect(store.dailyAvailableMinutes, 75);
    });

    test('marks a fresh install as migrated without data', () async {
      final migration = LegacyHiveMigration(db);

      expect(await migration.run(), (courses: 0, sessions: 0));
      expect(await migration.isDone, isTrue);
    });
  });
}
