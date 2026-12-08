import '../../../core/utils/course_progress.dart';
import 'study_session_model.dart';

int totalStudyMinutes(Iterable<StudySession> sessions) {
  return sessions.fold(0, (total, session) => total + session.durationMinutes);
}

int studyMinutesToday(Iterable<StudySession> sessions, DateTime now) {
  return sessions
      .where((session) => isSameCalendarDay(session.endedAt, now))
      .fold(0, (total, session) => total + session.durationMinutes);
}

/// Includes today and the preceding six local calendar days.
int studyMinutesInLast7CalendarDays(
  Iterable<StudySession> sessions,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  final firstDay = today.subtract(const Duration(days: 6));

  return sessions
      .where((session) {
        final sessionDay = DateTime(
          session.endedAt.year,
          session.endedAt.month,
          session.endedAt.day,
        );
        return !sessionDay.isBefore(firstDay) && !sessionDay.isAfter(today);
      })
      .fold(0, (total, session) => total + session.durationMinutes);
}

/// Counts consecutive local study dates ending today, or yesterday when the
/// learner has not studied today. A study date needs one positive session.
int currentStudyStreak(Iterable<StudySession> sessions, DateTime now) {
  final studyDays = <DateTime>{
    for (final session in sessions)
      if (session.durationMinutes > 0)
        DateTime(
          session.endedAt.year,
          session.endedAt.month,
          session.endedAt.day,
        ),
  };
  final today = DateTime(now.year, now.month, now.day);
  var currentDay = studyDays.contains(today)
      ? today
      : today.subtract(const Duration(days: 1));
  var streak = 0;

  while (studyDays.contains(currentDay)) {
    streak++;
    currentDay = currentDay.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Minutes studied on each of the [days] local calendar days ending today,
/// oldest first. Days without study are included with zero minutes.
List<({DateTime day, int minutes})> dailyStudyMinutes(
  Iterable<StudySession> sessions,
  DateTime now, {
  int days = 7,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final totals = <DateTime, int>{
    for (var offset = days - 1; offset >= 0; offset--)
      DateTime(today.year, today.month, today.day - offset): 0,
  };
  for (final session in sessions) {
    final day = DateTime(
      session.endedAt.year,
      session.endedAt.month,
      session.endedAt.day,
    );
    if (totals.containsKey(day)) {
      totals[day] = totals[day]! + session.durationMinutes;
    }
  }
  return [
    for (final entry in totals.entries) (day: entry.key, minutes: entry.value),
  ];
}
