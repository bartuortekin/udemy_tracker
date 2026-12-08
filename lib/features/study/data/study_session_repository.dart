import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/course_progress.dart';
import '../../courses/data/course_model.dart';
import '../../courses/data/course_repository.dart';
import 'study_session_model.dart';

/// Persists a course progress update and, when minutes were actually added,
/// an immutable session describing that activity. Both writes happen in one
/// SQLite transaction so the course and its history never disagree.
class StudySessionRepository {
  StudySessionRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  static const table = 'study_sessions';

  final Database _db;
  final Uuid _uuid;

  Future<List<StudySession>> getAll() async {
    final rows = await _db.query(table, orderBy: 'ended_at');
    return rows.map(StudySession.fromMap).toList();
  }

  /// Returns the update and the created session (null when nothing was
  /// recorded). [course] is updated in place.
  Future<(ProgressUpdate, StudySession?)> recordProgress({
    required Course course,
    required int requestedMinutes,
    required DateTime startedAt,
    required DateTime endedAt,
    required StudySessionSource source,
  }) async {
    final update = recordStudyProgress(
      course: course,
      requestedMinutes: requestedMinutes,
      studiedAt: endedAt,
    );

    StudySession? session;
    if (update.recordedMinutes > 0) {
      session = StudySession(
        id: _uuid.v4(),
        courseId: course.id,
        startedAt: startedAt,
        endedAt: endedAt,
        durationMinutes: update.recordedMinutes,
        source: source,
      );
    }

    if (update.didChange || session != null) {
      await _db.transaction((txn) async {
        if (update.didChange) {
          await CourseRepository(txn).update(course);
        }
        if (session != null) {
          await txn.insert(table, session.toMap());
        }
      });
    }

    return (update, session);
  }
}
