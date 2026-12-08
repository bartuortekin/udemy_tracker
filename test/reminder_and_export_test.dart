import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:udemy_tracker/core/database/app_database.dart';
import 'package:udemy_tracker/core/export/data_export.dart';
import 'package:udemy_tracker/core/notifications/reminder_scheduler.dart';
import 'package:udemy_tracker/core/settings/reminder_settings.dart';
import 'package:udemy_tracker/core/state/app_store.dart';
import 'package:udemy_tracker/features/courses/data/course_model.dart';
import 'package:udemy_tracker/features/study/data/study_session_model.dart';

class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({this.permissionGranted = true});

  bool permissionGranted;
  final calls = <String>[];

  @override
  Future<bool> requestPermission() async {
    calls.add('permission');
    return permissionGranted;
  }

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async =>
      calls.add('schedule $hour:$minute');

  @override
  Future<void> cancel() async => calls.add('cancel');

  @override
  Future<void> showNow() async => calls.add('show');
}

void main() {
  sqfliteFfiInit();
  late Database db;

  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() => db.close());

  group('ReminderSettingsRepository', () {
    test('returns defaults, then persists saved values', () async {
      final repository = ReminderSettingsRepository(db);
      expect(await repository.get(), ReminderSettings.defaults);

      const settings = ReminderSettings(enabled: true, hour: 7, minute: 5);
      await repository.save(settings);

      expect(await repository.get(), settings);
      expect(settings.timeLabel, '07:05');
    });

    test('falls back to the default time for corrupt values', () async {
      await db.insert('settings', {'key': reminderTimeKey, 'value': '99:xx'});

      final settings = await ReminderSettingsRepository(db).get();

      expect(settings.hour, ReminderSettings.defaults.hour);
      expect(settings.minute, ReminderSettings.defaults.minute);
    });
  });

  group('AppStore reminders', () {
    test('enabling requests permission, persists and schedules', () async {
      final scheduler = FakeReminderScheduler();
      final store = await AppStore.load(db, reminderScheduler: scheduler);

      final applied = await store.setReminder(
        const ReminderSettings(enabled: true, hour: 21, minute: 30),
      );

      expect(applied, isTrue);
      expect(scheduler.calls, ['permission', 'schedule 21:30']);
      final reloaded = await AppStore.load(db);
      expect(reloaded.reminder.enabled, isTrue);
      expect(reloaded.reminder.timeLabel, '21:30');
    });

    test('denied permission leaves the reminder disabled', () async {
      final scheduler = FakeReminderScheduler(permissionGranted: false);
      final store = await AppStore.load(db, reminderScheduler: scheduler);

      final applied = await store.setReminder(
        const ReminderSettings(enabled: true, hour: 21, minute: 30),
      );

      expect(applied, isFalse);
      expect(store.reminder.enabled, isFalse);
      expect(scheduler.calls, ['permission']);
    });

    test('disabling cancels without asking for permission', () async {
      final scheduler = FakeReminderScheduler();
      final store = await AppStore.load(db, reminderScheduler: scheduler);

      await store.setReminder(ReminderSettings.defaults);

      expect(scheduler.calls, ['cancel']);
    });
  });

  group('nextInstanceOf', () {
    setUpAll(tz_data.initializeTimeZones);

    test('uses today when the time is still ahead', () {
      final istanbul = tz.getLocation('Europe/Istanbul');
      final now = tz.TZDateTime(istanbul, 2026, 12, 8, 18);

      final next = nextInstanceOf(now, 20, 0);

      expect(next, tz.TZDateTime(istanbul, 2026, 12, 8, 20));
    });

    test('rolls over to the next day, including month ends', () {
      final istanbul = tz.getLocation('Europe/Istanbul');
      final now = tz.TZDateTime(istanbul, 2026, 12, 31, 20);

      final next = nextInstanceOf(now, 20, 0);

      expect(next, tz.TZDateTime(istanbul, 2027, 1, 1, 20));
    });
  });

  group('data export', () {
    test('contains every course, session and setting', () {
      final course = Course(
        id: 'c1',
        title: 'Flutter',
        totalDurationMinutes: 600,
        totalSections: 10,
        dailyStudyMinutes: 0,
        startDate: DateTime(2026, 9, 1),
        totalDays: 30,
      );
      final session = StudySession(
        id: 's1',
        courseId: 'c1',
        startedAt: DateTime(2026, 9, 2, 10),
        endedAt: DateTime(2026, 9, 2, 10, 30),
        durationMinutes: 30,
        source: StudySessionSource.timer,
      );

      final decoded =
          jsonDecode(
                buildExportJson(
                  courses: [course],
                  sessions: [session],
                  dailyAvailableMinutes: 45,
                  reminder: const ReminderSettings(
                    enabled: true,
                    hour: 8,
                    minute: 0,
                  ),
                  exportedAt: DateTime(2026, 12, 8, 9),
                ),
              )
              as Map<String, dynamic>;

      expect(decoded['formatVersion'], 1);
      expect(decoded['settings'], {
        'dailyAvailableMinutes': 45,
        'reminderEnabled': true,
        'reminderTime': '08:00',
      });
      expect(decoded['courses'], [course.toMap()]);
      expect(decoded['studySessions'], [session.toMap()]);
    });

    test('names the file after the export date', () {
      expect(
        exportFileName(DateTime(2026, 3, 7)),
        'kurs-takip-yedek-2026-03-07.json',
      );
    });
  });
}
