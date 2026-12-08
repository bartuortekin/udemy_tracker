import 'package:sqflite/sqflite.dart';
import 'course_model.dart';

class CourseRepository {
  CourseRepository(this._db);

  static const table = 'courses';

  final DatabaseExecutor _db;

  /// Courses in the order they were added.
  Future<List<Course>> getAll() async {
    final rows = await _db.query(table, orderBy: 'rowid');
    return rows.map(Course.fromMap).toList();
  }

  Future<void> insert(Course course) => _db.insert(
    table,
    course.toMap(),
    conflictAlgorithm: ConflictAlgorithm.abort,
  );

  Future<void> update(Course course) => _db.update(
    table,
    course.toMap(),
    where: 'id = ?',
    whereArgs: [course.id],
  );

  /// Study sessions of the course are removed by the foreign key cascade.
  Future<void> delete(String id) =>
      _db.delete(table, where: 'id = ?', whereArgs: [id]);
}
