import '../../../core/database/db_date.dart';

enum StudySessionSource {
  timer,
  quickAdd,
  planner,
  manual;

  String get storageValue => switch (this) {
    StudySessionSource.timer => 'timer',
    StudySessionSource.quickAdd => 'quickAdd',
    StudySessionSource.planner => 'planner',
    StudySessionSource.manual => 'manual',
  };

  static StudySessionSource fromStorage(String value) => switch (value) {
    'timer' => StudySessionSource.timer,
    'quickAdd' => StudySessionSource.quickAdd,
    'planner' => StudySessionSource.planner,
    'manual' => StudySessionSource.manual,
    _ => StudySessionSource.manual,
  };
}

/// An immutable record of study activity. Persisted in `study_sessions`.
class StudySession {
  const StudySession({
    required this.id,
    required this.courseId,
    required this.startedAt,
    required this.endedAt,
    required this.durationMinutes,
    required this.source,
  });

  final String id;
  final String courseId;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationMinutes;

  /// Stored as a stable string rather than an enum index.
  final StudySessionSource source;

  Map<String, Object?> toMap() => {
    'id': id,
    'course_id': courseId,
    'started_at': encodeDate(startedAt),
    'ended_at': encodeDate(endedAt),
    'duration_minutes': durationMinutes,
    'source': source.storageValue,
  };

  factory StudySession.fromMap(Map<String, Object?> map) => StudySession(
    id: map['id']! as String,
    courseId: map['course_id']! as String,
    startedAt: decodeDate(map['started_at']! as String),
    endedAt: decodeDate(map['ended_at']! as String),
    durationMinutes: map['duration_minutes']! as int,
    source: StudySessionSource.fromStorage(map['source']! as String),
  );
}
