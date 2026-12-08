import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/state/app_store.dart';
import '../../courses/data/course_model.dart';
import '../../study/data/study_session_model.dart';
import '../../study/data/study_session_statistics.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('İstatistikler')),
      body: StatisticsContent(
        courses: store.courses,
        sessions: store.sessions,
        now: DateTime.now(),
      ),
    );
  }
}

class StatisticsContent extends StatelessWidget {
  const StatisticsContent({
    super.key,
    required this.courses,
    required this.sessions,
    required this.now,
  });

  final List<Course> courses;
  final List<StudySession> sessions;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final totalMinutes = totalStudyMinutes(sessions);
    final todayMinutes = studyMinutesToday(sessions, now);
    final last7DaysMinutes = studyMinutesInLast7CalendarDays(sessions, now);
    final streak = currentStudyStreak(sessions, now);
    final mostStudiedCourse = _mostStudiedCourse();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Genel bakış', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final useTwoColumns = constraints.maxWidth >= 560;
            final itemWidth = useTwoColumns
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: itemWidth,
                  child: _MetricCard(
                    label: 'Toplam çalışma',
                    value: _formatHours(totalMinutes),
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _MetricCard(label: 'Bugün', value: '$todayMinutes dk'),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _MetricCard(
                    label: 'Son 7 gün',
                    value: '$last7DaysMinutes dk',
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _MetricCard(
                    label: 'Güncel seri',
                    value: '$streak gün',
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),
        Text('Son 7 gün', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        _WeeklyChart(days: dailyStudyMinutes(sessions, now)),
        const SizedBox(height: 28),
        Text('En çok çalışılan', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              mostStudiedCourse?.title ?? 'Henüz çalışma oturumu yok',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text('Kurs ilerlemesi', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (courses.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('İlerlemeni takip etmek için bir kurs ekle.'),
            ),
          ),
        ...courses.map((course) => _CourseProgressCard(course: course)),
      ],
    );
  }

  Course? _mostStudiedCourse() {
    final minutesByCourseId = <String, int>{};
    for (final session in sessions) {
      minutesByCourseId.update(
        session.courseId,
        (minutes) => minutes + session.durationMinutes,
        ifAbsent: () => session.durationMinutes,
      );
    }
    if (minutesByCourseId.isEmpty) {
      return null;
    }
    final mostStudiedId = minutesByCourseId.entries
        .reduce((current, next) => next.value > current.value ? next : current)
        .key;
    for (final course in courses) {
      if (course.id == mostStudiedId) {
        return course;
      }
    }
    return null;
  }

  String _formatHours(int minutes) => '${(minutes / 60).toStringAsFixed(1)} sa';
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 6),
            Text(value, style: theme.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}

class _CourseProgressCard extends StatelessWidget {
  const _CourseProgressCard({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final total = course.totalDurationMinutes;
    final progress = total > 0
        ? (course.completedMinutes / total).clamp(0.0, 1.0).toDouble()
        : 0.0;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    course.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text('%${(progress * 100).toStringAsFixed(0)}'),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(value: progress),
          ],
        ),
      ),
    );
  }
}

const _weekdayLabels = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.days});

  final List<({DateTime day, int minutes})> days;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final maxMinutes = days.fold(
      0,
      (max, d) => d.minutes > max ? d.minutes : max,
    );
    // Leave headroom above the tallest bar; keep an empty week readable.
    // Four gridlines on round 15-minute steps, with headroom above the
    // tallest bar; an empty week still shows a readable 0–60 axis.
    final step = maxMinutes == 0
        ? 15
        : ((maxMinutes * 1.1) / 4 / 15).ceil() * 15;
    final interval = step.toDouble();
    final maxY = interval * 4;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 16, 8),
        child: SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              alignment: BarChartAlignment.spaceAround,
              gridData: FlGridData(
                drawVerticalLine: false,
                horizontalInterval: interval,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    interval: interval,
                    getTitlesWidget: (value, meta) => Text(
                      value == meta.max ? '' : '${value.round()}',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= days.length) {
                        return const SizedBox.shrink();
                      }
                      final isToday = index == days.length - 1;
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          isToday
                              ? 'Bugün'
                              : _weekdayLabels[days[index].day.weekday - 1],
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: isToday ? FontWeight.bold : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (_) => colors.inverseSurface,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                      BarTooltipItem(
                        '${rod.toY.round()} dk',
                        TextStyle(color: colors.onInverseSurface),
                      ),
                ),
              ),
              barGroups: [
                for (var i = 0; i < days.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: days[i].minutes.toDouble(),
                        width: 18,
                        color: i == days.length - 1
                            ? colors.primary
                            : colors.primary.withValues(alpha: 0.55),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
