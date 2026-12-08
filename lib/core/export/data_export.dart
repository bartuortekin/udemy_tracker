import 'dart:convert';

import '../../features/courses/data/course_model.dart';
import '../../features/study/data/study_session_model.dart';
import '../database/db_date.dart';
import '../settings/reminder_settings.dart';

/// Builds a human-readable JSON backup of everything stored in SQLite.
String buildExportJson({
  required List<Course> courses,
  required List<StudySession> sessions,
  required int dailyAvailableMinutes,
  required ReminderSettings reminder,
  required DateTime exportedAt,
}) {
  final data = {
    'app': 'udemy_tracker',
    'formatVersion': 1,
    'exportedAt': encodeDate(exportedAt),
    'settings': {
      'dailyAvailableMinutes': dailyAvailableMinutes,
      'reminderEnabled': reminder.enabled,
      'reminderTime': reminder.timeLabel,
    },
    'courses': [for (final course in courses) course.toMap()],
    'studySessions': [for (final session in sessions) session.toMap()],
  };
  return const JsonEncoder.withIndent('  ').convert(data);
}

/// File name such as `kurs-takip-yedek-2026-12-08.json`.
String exportFileName(DateTime date) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'kurs-takip-yedek-${date.year}-${two(date.month)}-${two(date.day)}.json';
}
