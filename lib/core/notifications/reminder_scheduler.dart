import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Schedules the daily study reminder. Abstracted so tests and the
/// [AppStore] do not depend on the notification plugin.
abstract interface class ReminderScheduler {
  /// Asks the OS for notification permission. Returns whether it is granted.
  Future<bool> requestPermission();

  Future<void> scheduleDaily({required int hour, required int minute});

  Future<void> cancel();

  /// Shows a reminder immediately (used to demo / verify notifications).
  Future<void> showNow();
}

/// Used in tests and on platforms without notification support.
class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async {}

  @override
  Future<void> cancel() async {}

  @override
  Future<void> showNow() async {}
}

class LocalNotificationReminderScheduler implements ReminderScheduler {
  LocalNotificationReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _dailyReminderId = 1001;
  static const _testReminderId = 1002;
  static const _title = 'Çalışma zamanı 📚';
  static const _body = 'Bugünkü kurs planın seni bekliyor. Birkaç dakika ayır!';

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_study_reminder',
      'Günlük çalışma hatırlatıcısı',
      channelDescription: 'Her gün seçilen saatte çalışma hatırlatması',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(),
  );

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initialization;

  Future<void> _ensureInitialized() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    tz_data.initializeTimeZones();
    try {
      final timezone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezone.identifier));
    } catch (error) {
      debugPrint('Falling back to Europe/Istanbul time zone: $error');
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is requested only when the user enables the reminder.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  @override
  Future<bool> requestPermission() async {
    await _ensureInitialized();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      return await ios.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  @override
  Future<void> scheduleDaily({required int hour, required int minute}) async {
    await _ensureInitialized();
    await _plugin.zonedSchedule(
      id: _dailyReminderId,
      scheduledDate: nextInstanceOf(tz.TZDateTime.now(tz.local), hour, minute),
      notificationDetails: _details,
      // Inexact alarms need no extra permission and are fine for a reminder.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: _title,
      body: _body,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    await _ensureInitialized();
    await _plugin.cancel(id: _dailyReminderId);
  }

  @override
  Future<void> showNow() async {
    await _ensureInitialized();
    await _plugin.show(
      id: _testReminderId,
      title: _title,
      body: _body,
      notificationDetails: _details,
    );
  }
}

/// The next occurrence of [hour]:[minute] strictly after [now].
@visibleForTesting
tz.TZDateTime nextInstanceOf(tz.TZDateTime now, int hour, int minute) {
  var scheduled = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    hour,
    minute,
  );
  if (!scheduled.isAfter(now)) {
    scheduled = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + 1,
      hour,
      minute,
    );
  }
  return scheduled;
}
