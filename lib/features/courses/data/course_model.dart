import '../../../core/database/db_date.dart';

/// A course the learner is tracking. Persisted in the `courses` SQLite table.
class Course {
  String id;
  String title;
  int totalDurationMinutes;
  int totalSections;

  /// Legacy per-course capacity; the global daily capacity drives plans.
  int dailyStudyMinutes;
  DateTime startDate;
  int completedMinutes;
  int streak;
  int totalDays;
  int todayCompletedMinutes;
  DateTime? lastStudyDate;

  /// Optional explicit completion goal. Legacy courses derive an effective
  /// target date from startDate and totalDays when this is null.
  DateTime? targetDate;

  Course({
    required this.id,
    required this.title,
    required this.totalDurationMinutes,
    required this.totalSections,
    required this.dailyStudyMinutes,
    required this.startDate,
    required this.totalDays,
    this.completedMinutes = 0,
    this.streak = 0,
    this.todayCompletedMinutes = 0,
    this.lastStudyDate,
    this.targetDate,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'total_duration_minutes': totalDurationMinutes,
    'total_sections': totalSections,
    'daily_study_minutes': dailyStudyMinutes,
    'start_date': encodeDate(startDate),
    'total_days': totalDays,
    'completed_minutes': completedMinutes,
    'streak': streak,
    'today_completed_minutes': todayCompletedMinutes,
    'last_study_date': encodeNullableDate(lastStudyDate),
    'target_date': encodeNullableDate(targetDate),
  };

  factory Course.fromMap(Map<String, Object?> map) => Course(
    id: map['id']! as String,
    title: map['title']! as String,
    totalDurationMinutes: map['total_duration_minutes']! as int,
    totalSections: map['total_sections']! as int,
    dailyStudyMinutes: map['daily_study_minutes']! as int,
    startDate: decodeDate(map['start_date']! as String),
    totalDays: map['total_days']! as int,
    completedMinutes: map['completed_minutes']! as int,
    streak: map['streak']! as int,
    todayCompletedMinutes: map['today_completed_minutes']! as int,
    lastStudyDate: decodeNullableDate(map['last_study_date'] as String?),
    targetDate: decodeNullableDate(map['target_date'] as String?),
  );
}
