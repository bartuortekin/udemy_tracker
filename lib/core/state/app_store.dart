import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import '../../features/courses/data/course_model.dart';
import '../../features/courses/data/course_repository.dart';
import '../../features/study/data/study_session_model.dart';
import '../../features/study/data/study_session_repository.dart';
import '../notifications/reminder_scheduler.dart';
import '../settings/daily_capacity_repository.dart';
import '../settings/reminder_settings.dart';
import '../utils/course_progress.dart';

/// Overridden in `main()` with a store loaded from the SQLite database.
final appStoreProvider = ChangeNotifierProvider<AppStore>(
  (ref) => throw UnimplementedError('appStoreProvider must be overridden'),
);

/// Single source of truth for the UI. Every mutation is written to SQLite
/// first, then mirrored in memory and broadcast to listening widgets.
class AppStore extends ChangeNotifier {
  AppStore._(
    this._courseRepository,
    this._sessionRepository,
    this._capacityRepository,
    this._reminderRepository,
    this._reminderScheduler,
  );

  final CourseRepository _courseRepository;
  final StudySessionRepository _sessionRepository;
  final DailyCapacityRepository _capacityRepository;
  final ReminderSettingsRepository _reminderRepository;
  final ReminderScheduler _reminderScheduler;

  List<Course> _courses = [];
  List<StudySession> _sessions = [];
  int _dailyAvailableMinutes = defaultDailyAvailableMinutes;
  ReminderSettings _reminder = ReminderSettings.defaults;

  static Future<AppStore> load(
    Database db, {
    ReminderScheduler reminderScheduler = const NoopReminderScheduler(),
  }) async {
    final store = AppStore._(
      CourseRepository(db),
      StudySessionRepository(db),
      DailyCapacityRepository(db),
      ReminderSettingsRepository(db),
      reminderScheduler,
    );
    await store.reload();
    return store;
  }

  List<Course> get courses => List.unmodifiable(_courses);
  List<StudySession> get sessions => List.unmodifiable(_sessions);
  int get dailyAvailableMinutes => _dailyAvailableMinutes;
  ReminderSettings get reminder => _reminder;

  Future<void> reload() async {
    _courses = await _courseRepository.getAll();
    _sessions = await _sessionRepository.getAll();
    _dailyAvailableMinutes = await _capacityRepository
        .getDailyAvailableMinutes();
    _reminder = await _reminderRepository.get();
    notifyListeners();
  }

  Future<void> addCourse(Course course) async {
    await _courseRepository.insert(course);
    _courses = [..._courses, course];
    notifyListeners();
  }

  Future<void> updateCourse(Course course) async {
    await _courseRepository.update(course);
    _courses = [
      for (final existing in _courses)
        existing.id == course.id ? course : existing,
    ];
    notifyListeners();
  }

  Future<void> deleteCourse(String courseId) async {
    await _courseRepository.delete(courseId);
    _courses = _courses.where((course) => course.id != courseId).toList();
    _sessions = _sessions
        .where((session) => session.courseId != courseId)
        .toList();
    notifyListeners();
  }

  Future<ProgressUpdate> recordProgress({
    required Course course,
    required int requestedMinutes,
    required DateTime startedAt,
    required DateTime endedAt,
    required StudySessionSource source,
  }) async {
    try {
      final (update, session) = await _sessionRepository.recordProgress(
        course: course,
        requestedMinutes: requestedMinutes,
        startedAt: startedAt,
        endedAt: endedAt,
        source: source,
      );
      if (session != null) {
        _sessions = [..._sessions, session];
      }
      if (update.didChange) {
        notifyListeners();
      }
      return update;
    } catch (_) {
      // The course object was mutated in memory before the write failed;
      // restore the persisted state so the UI does not show phantom progress.
      await reload();
      rethrow;
    }
  }

  Future<void> setDailyAvailableMinutes(int minutes) async {
    await _capacityRepository.setDailyAvailableMinutes(minutes);
    _dailyAvailableMinutes = minutes;
    notifyListeners();
  }

  /// Saves the reminder preference and (re)schedules or cancels the
  /// notification. Returns false when enabling was refused because the user
  /// denied notification permission; nothing is changed in that case.
  Future<bool> setReminder(ReminderSettings settings) async {
    if (settings.enabled && !await _reminderScheduler.requestPermission()) {
      return false;
    }
    await _reminderRepository.save(settings);
    _reminder = settings;
    notifyListeners();
    await syncReminder();
    return true;
  }

  /// Re-applies the stored reminder, e.g. at app start after an update.
  Future<void> syncReminder() async {
    if (_reminder.enabled) {
      await _reminderScheduler.scheduleDaily(
        hour: _reminder.hour,
        minute: _reminder.minute,
      );
    } else {
      await _reminderScheduler.cancel();
    }
  }

  Future<void> sendTestReminder() => _reminderScheduler.showNow();
}
