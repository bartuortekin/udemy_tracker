import 'package:sqflite/sqflite.dart';

const reminderEnabledKey = 'reminderEnabled';
const reminderTimeKey = 'reminderTime';

/// The learner's daily study reminder preference.
class ReminderSettings {
  const ReminderSettings({
    required this.enabled,
    required this.hour,
    required this.minute,
  });

  static const defaults = ReminderSettings(enabled: false, hour: 20, minute: 0);

  final bool enabled;
  final int hour;
  final int minute;

  /// "HH:mm", the storage format and the label shown in the UI.
  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  ReminderSettings copyWith({bool? enabled, int? hour, int? minute}) =>
      ReminderSettings(
        enabled: enabled ?? this.enabled,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
      );

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.enabled == enabled &&
      other.hour == hour &&
      other.minute == minute;

  @override
  int get hashCode => Object.hash(enabled, hour, minute);
}

class ReminderSettingsRepository {
  ReminderSettingsRepository(this._db);

  static const table = 'settings';

  final DatabaseExecutor _db;

  Future<ReminderSettings> get() async {
    final rows = await _db.query(
      table,
      where: 'key IN (?, ?)',
      whereArgs: [reminderEnabledKey, reminderTimeKey],
    );
    final values = {
      for (final row in rows) row['key']! as String: row['value']! as String,
    };
    const defaults = ReminderSettings.defaults;
    final timeParts = values[reminderTimeKey]?.split(':');
    final hour = int.tryParse(timeParts?.first ?? '');
    final minute = timeParts == null || timeParts.length < 2
        ? null
        : int.tryParse(timeParts[1]);
    final validTime =
        hour != null &&
        minute != null &&
        hour >= 0 &&
        hour < 24 &&
        minute >= 0 &&
        minute < 60;
    return ReminderSettings(
      enabled: values[reminderEnabledKey] == '1',
      hour: validTime ? hour : defaults.hour,
      minute: validTime ? minute : defaults.minute,
    );
  }

  Future<void> save(ReminderSettings settings) async {
    final batch = _db.batch()
      ..insert(table, {
        'key': reminderEnabledKey,
        'value': settings.enabled ? '1' : '0',
      }, conflictAlgorithm: ConflictAlgorithm.replace)
      ..insert(table, {
        'key': reminderTimeKey,
        'value': settings.timeLabel,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    await batch.commit(noResult: true);
  }
}
