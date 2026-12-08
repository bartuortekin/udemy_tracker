import '../../../core/utils/course_progress.dart';

List<String> validateCourseEdit({
  required String title,
  required int? totalDurationMinutes,
  required int? totalSections,
  required int completedMinutes,
  required DateTime startDate,
  required DateTime? targetDate,
}) {
  final errors = <String>[];
  if (title.trim().isEmpty) {
    errors.add('Kurs adı boş olamaz.');
  }
  if (totalDurationMinutes == null || totalDurationMinutes <= 0) {
    errors.add('Toplam süre sıfırdan büyük olmalı.');
  } else if (totalDurationMinutes < completedMinutes) {
    errors.add('Toplam süre tamamlanan süreden az olamaz.');
  }
  if (totalSections == null || totalSections <= 0) {
    errors.add('Bölüm sayısı sıfırdan büyük olmalı.');
  }
  if (targetDate != null && calendarDayDifference(startDate, targetDate) < 0) {
    errors.add('Hedef tarih başlangıç tarihinden önce olamaz.');
  }
  return errors;
}
