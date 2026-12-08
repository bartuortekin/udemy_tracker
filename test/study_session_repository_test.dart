import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:udemy_tracker/core/database/app_database.dart';
import 'package:udemy_tracker/features/courses/data/course_model.dart';
import 'package:udemy_tracker/features/courses/data/course_repository.dart';
import 'package:udemy_tracker/features/study/data/study_session_model.dart';
import 'package:udemy_tracker/features/study/data/study_session_repository.dart';
import 'package:udemy_tracker/features/study/data/study_session_statistics.dart';

late Database db;

Course createCourse({int totalMinutes = 120}) {
  return Course(
    id: 'course-1',
    title: 'Test course',
    totalDurationMinutes: totalMinutes,
    totalSections: 1,
    dailyStudyMinutes: 30,
    startDate: DateTime(2026, 1, 1),
    totalDays: 4,
  );
}

StudySession createSession({
  required String id,
  required DateTime endedAt,
  required int durationMinutes,
}) {
  return StudySession(
    id: id,
    courseId: 'course-1',
    startedAt: endedAt.subtract(Duration(minutes: durationMinutes)),
    endedAt: endedAt,
    durationMinutes: durationMinutes,
    source: StudySessionSource.timer,
  );
}

Future<Course> saveCourse(Course course) async {
  await CourseRepository(db).insert(course);
  return course;
}

Future<List<StudySession>> storedSessions() =>
    StudySessionRepository(db).getAll();

void main() {
  sqfliteFfiInit();

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() => db.close());

  group('StudySessionRepository', () {
    test('creates a persisted session for recorded progress', () async {
      final course = await saveCourse(createCourse());
      final repository = StudySessionRepository(db);
      final startedAt = DateTime(2026, 9, 16, 10);
      final endedAt = DateTime(2026, 9, 16, 10, 20);

      await repository.recordProgress(
        course: course,
        requestedMinutes: 20,
        startedAt: startedAt,
        endedAt: endedAt,
        source: StudySessionSource.timer,
      );

      expect(course.completedMinutes, 20);
      final persistedCourse = (await CourseRepository(db).getAll()).single;
      expect(persistedCourse.completedMinutes, 20);
      expect(persistedCourse.lastStudyDate, endedAt);
      final sessions = await storedSessions();
      expect(sessions, hasLength(1));
      final session = sessions.single;
      expect(session.courseId, course.id);
      expect(session.durationMinutes, 20);
      expect(session.startedAt, startedAt);
      expect(session.endedAt, endedAt);
      expect(session.source, StudySessionSource.timer);
    });

    test('records only the capped progress duration in the session', () async {
      final course = await saveCourse(createCourse(totalMinutes: 10));
      final repository = StudySessionRepository(db);

      await repository.recordProgress(
        course: course,
        requestedMinutes: 30,
        startedAt: DateTime(2026, 9, 16, 9),
        endedAt: DateTime(2026, 9, 16, 9, 30),
        source: StudySessionSource.quickAdd,
      );

      expect(course.completedMinutes, 10);
      expect((await storedSessions()).single.durationMinutes, 10);
    });

    test('does not create a session for zero minutes', () async {
      final course = await saveCourse(createCourse());
      final repository = StudySessionRepository(db);

      await repository.recordProgress(
        course: course,
        requestedMinutes: 0,
        startedAt: DateTime(2026, 9, 16, 9),
        endedAt: DateTime(2026, 9, 16, 9),
        source: StudySessionSource.timer,
      );

      expect(course.completedMinutes, 0);
      expect(await storedSessions(), isEmpty);
    });
  });

  group('study session statistics', () {
    final now = DateTime(2026, 9, 16, 18);
    final sessions = [
      createSession(
        id: 'today',
        endedAt: DateTime(2026, 9, 16, 9),
        durationMinutes: 20,
      ),
      createSession(
        id: 'six-days-ago',
        endedAt: DateTime(2026, 9, 10, 9),
        durationMinutes: 30,
      ),
      createSession(
        id: 'seven-days-ago',
        endedAt: DateTime(2026, 9, 9, 9),
        durationMinutes: 40,
      ),
    ];

    test('aggregates study time for today', () {
      expect(studyMinutesToday(sessions, now), 20);
    });

    test('lists minutes for each of the last seven days', () {
      final days = dailyStudyMinutes(sessions, now);

      expect(days, hasLength(7));
      expect(days.first.day, DateTime(2026, 9, 10));
      expect(days.first.minutes, 30);
      expect(days.last.day, DateTime(2026, 9, 16));
      expect(days.last.minutes, 20);
      expect(days.map((d) => d.minutes).reduce((a, b) => a + b), 50);
    });

    test('aggregates the current and previous six calendar days', () {
      expect(studyMinutesInLast7CalendarDays(sessions, now), 50);
    });

    test('counts consecutive study days ending today', () {
      final streakSessions = [
        createSession(
          id: 'today-streak',
          endedAt: DateTime(2026, 9, 16, 10),
          durationMinutes: 10,
        ),
        createSession(
          id: 'yesterday-streak',
          endedAt: DateTime(2026, 9, 15, 10),
          durationMinutes: 10,
        ),
        createSession(
          id: 'two-days-ago-streak',
          endedAt: DateTime(2026, 9, 14, 10),
          durationMinutes: 10,
        ),
      ];

      expect(currentStudyStreak(streakSessions, now), 3);
    });

    test('continues a streak from yesterday when today has no study', () {
      final streakSessions = [
        createSession(
          id: 'yesterday-streak',
          endedAt: DateTime(2026, 9, 15, 10),
          durationMinutes: 10,
        ),
        createSession(
          id: 'two-days-ago-streak',
          endedAt: DateTime(2026, 9, 14, 10),
          durationMinutes: 10,
        ),
      ];

      expect(currentStudyStreak(streakSessions, now), 2);
    });

    test('resets the streak after a gap', () {
      final streakSessions = [
        createSession(
          id: 'today-streak',
          endedAt: DateTime(2026, 9, 16, 10),
          durationMinutes: 10,
        ),
        createSession(
          id: 'old-streak',
          endedAt: DateTime(2026, 9, 13, 10),
          durationMinutes: 10,
        ),
      ];

      expect(currentStudyStreak(streakSessions, now), 1);
    });
  });
}
