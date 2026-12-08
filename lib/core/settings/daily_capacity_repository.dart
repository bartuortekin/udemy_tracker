import 'package:sqflite/sqflite.dart';

const dailyAvailableMinutesKey = 'dailyAvailableMinutes';
const defaultDailyAvailableMinutes = 60;

/// Reads and writes the learner's daily study capacity in `settings`.
class DailyCapacityRepository {
  DailyCapacityRepository(this._db);

  static const table = 'settings';

  final DatabaseExecutor _db;

  Future<int> getDailyAvailableMinutes() async {
    final rows = await _db.query(
      table,
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [dailyAvailableMinutesKey],
    );
    final storedValue = rows.isEmpty
        ? null
        : int.tryParse(rows.single['value']! as String);
    return storedValue == null || storedValue <= 0
        ? defaultDailyAvailableMinutes
        : storedValue;
  }

  Future<void> setDailyAvailableMinutes(int minutes) async {
    if (minutes <= 0) {
      throw ArgumentError.value(
        minutes,
        'minutes',
        'Daily available minutes must be greater than zero.',
      );
    }
    await _db.insert(table, {
      'key': dailyAvailableMinutesKey,
      'value': '$minutes',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
