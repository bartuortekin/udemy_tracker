import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/state/app_store.dart';
import '../../../core/utils/app_date_format.dart';
import '../../planner/domain/daily_planner_service.dart';
import '../../study/data/study_session_model.dart';
import '../../study/presentation/study_session_screen.dart';
import 'add_course_screen.dart';
import 'edit_course_screen.dart';

class CourseListScreen extends ConsumerWidget {
  const CourseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final courses = store.courses;
    const planner = DailyPlannerService();

    return Scaffold(
      appBar: AppBar(title: const Text('Kurslarım')),
      body: Builder(
        builder: (context) {
          if (courses.isEmpty) {
            return const Center(child: Text('Henüz kurs eklenmedi.'));
          }

          return ListView(
            padding: const EdgeInsets.all(8),
            children: courses.map((course) {
              final total = course.totalDurationMinutes;
              final completed = course.completedMinutes;
              final progress = total > 0
                  ? (completed / total).clamp(0.0, 1.0).toDouble()
                  : 0.0;
              final remainingMinutes = (total - completed).clamp(0, total);
              final remainingHours = (remainingMinutes / 60).toStringAsFixed(1);
              final snapshot = planner.snapshotFor(course, DateTime.now());

              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(value: progress),
                      const SizedBox(height: 8),
                      Text('%${(progress * 100).toInt()} tamamlandı'),
                      Text('Kalan: $remainingHours saat'),
                      Text(_targetText(snapshot.targetDate)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      StudySessionScreen(course: course),
                                ),
                              );
                            },
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Çalış'),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.edit),
                            tooltip: 'Kursu düzenle',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      EditCourseScreen(course: course),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.add),
                            tooltip: '30 dakika ekle',
                            onPressed: () async {
                              final now = DateTime.now();
                              await store.recordProgress(
                                course: course,
                                requestedMinutes: 30,
                                startedAt: now,
                                endedAt: now,
                                source: StudySessionSource.quickAdd,
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddCourseScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  String _targetText(DateTime? targetDate) {
    if (targetDate == null) {
      return 'Hedef tarih yok';
    }
    return 'Hedef: ${formatCompactDate(targetDate)}';
  }
}
