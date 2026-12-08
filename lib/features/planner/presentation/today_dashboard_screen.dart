import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/state/app_store.dart';
import '../../../core/utils/app_date_format.dart';
import '../../courses/data/course_model.dart';
import '../../study/data/study_session_statistics.dart';
import '../../courses/presentation/add_course_screen.dart';
import '../../study/presentation/study_session_screen.dart';
import '../domain/daily_planner_service.dart';

class TodayDashboardScreen extends ConsumerWidget {
  const TodayDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final now = DateTime.now();
    final completedToday = studyMinutesToday(store.sessions, now);
    final plan = const DailyPlannerService().createPlan(
      courses: store.courses,
      dailyAvailableMinutes: store.dailyAvailableMinutes,
      completedMinutesToday: completedToday,
      date: now,
    );
    final coursesById = {for (final course in store.courses) course.id: course};
    final streak = currentStudyStreak(store.sessions, now);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bugün'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Günlük çalışma süresini düzenle',
            onPressed: () => showDailyCapacityDialog(
              context,
              initialMinutes: store.dailyAvailableMinutes,
              onSave: store.setDailyAvailableMinutes,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _TodayProgressCard(plan: plan, streak: streak),
          const SizedBox(height: 28),
          Text('Bugünün planı', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (store.courses.isEmpty)
            const _NoCoursesCard()
          else if (plan.items.isEmpty)
            const _EmptyPlanCard(),
          ...plan.items.map((item) {
            final course = coursesById[item.courseId];
            if (course == null) {
              return const SizedBox.shrink();
            }
            return _PlanCourseCard(course: course, item: item, date: now);
          }),
        ],
      ),
    );
  }
}

Future<void> showDailyCapacityDialog(
  BuildContext context, {
  required int initialMinutes,
  required Future<void> Function(int minutes) onSave,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) =>
        DailyCapacityDialog(initialMinutes: initialMinutes, onSave: onSave),
  );
}

class DailyCapacityDialog extends StatefulWidget {
  const DailyCapacityDialog({
    super.key,
    required this.initialMinutes,
    required this.onSave,
  });

  final int initialMinutes;
  final Future<void> Function(int minutes) onSave;

  @override
  State<DailyCapacityDialog> createState() => _DailyCapacityDialogState();
}

class _DailyCapacityDialogState extends State<DailyCapacityDialog> {
  late final TextEditingController _controller;
  String? _errorText;
  var _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialMinutes.toString());
  }

  Future<void> _save() async {
    final minutes = int.tryParse(_controller.text.trim());
    if (minutes == null || minutes <= 0) {
      setState(() => _errorText = 'Pozitif bir tam sayı girin.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorText = null;
    });
    try {
      await widget.onSave(minutes);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorText = 'Günlük süre kaydedilemedi. Tekrar deneyin.';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Günlük çalışma süresi'),
      content: TextField(
        controller: _controller,
        enabled: !_isSaving,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Her gün ayırabileceğin dakika',
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

class _TodayProgressCard extends StatelessWidget {
  const _TodayProgressCard({required this.plan, required this.streak});

  final DailyPlan plan;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final progress = plan.dailyAvailableMinutes == 0
        ? 0.0
        : (plan.completedMinutesToday / plan.dailyAvailableMinutes)
              .clamp(0.0, 1.0)
              .toDouble();
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Bugünkü ilerleme',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (streak > 0)
                  Chip(
                    avatar: const Text('🔥'),
                    label: Text('$streak günlük seri'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${plan.completedMinutesToday} / ${plan.dailyAvailableMinutes} dk',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress, minHeight: 8),
            const SizedBox(height: 12),
            Text(
              progress >= 1
                  ? 'Günlük hedefini tamamladın, tebrikler! 🎉'
                  : 'Bugün ${plan.remainingAvailableMinutes} dk kaldı',
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoCoursesCard extends StatelessWidget {
  const _NoCoursesCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.school_outlined,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text('Henüz kurs yok', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'İlk kursunu ekle; günlük planın otomatik oluşturulsun.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddCourseScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Kurs ekle'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPlanCard extends StatelessWidget {
  const _EmptyPlanCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text('Bugünün geri kalanı için planlanmış çalışma yok.'),
      ),
    );
  }
}

class _PlanCourseCard extends StatelessWidget {
  const _PlanCourseCard({
    required this.course,
    required this.item,
    required this.date,
  });

  final Course course;
  final DailyPlanItem item;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showEstimate =
        item.forecastDifferenceDays != null && item.forecastDifferenceDays != 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(course.title, style: theme.textTheme.titleMedium),
                ),
                Text(
                  '${item.recommendedMinutes} dk',
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 8),
            _StatusChip(status: item.status),
            const SizedBox(height: 12),
            if (item.targetDate != null)
              Text('Hedef: ${formatCompactDate(item.targetDate!, date)}'),
            if (showEstimate && item.estimatedCompletionDate != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Tahmini: ${formatCompactDate(item.estimatedCompletionDate!, date)} - ${_forecastText(item.forecastDifferenceDays!)}',
                ),
              ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StudySessionScreen(course: course),
                    ),
                  );
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Oturum başlat'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _forecastText(int differenceDays) {
    if (differenceDays > 0) {
      return '$differenceDays gün geride';
    }
    return '${-differenceDays} gün önde';
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final CourseScheduleStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      CourseScheduleStatus.ahead => Colors.green,
      CourseScheduleStatus.onTrack => Colors.blue,
      CourseScheduleStatus.behind => Colors.orange,
      CourseScheduleStatus.overdue => Colors.red,
      CourseScheduleStatus.noDeadline => Colors.grey,
    };
    final label = switch (status) {
      CourseScheduleStatus.ahead => 'Önde',
      CourseScheduleStatus.onTrack => 'Planda',
      CourseScheduleStatus.behind => 'Geride',
      CourseScheduleStatus.overdue => 'Süresi geçti',
      CourseScheduleStatus.noDeadline => 'Hedef yok',
    };
    return Chip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color.withValues(alpha: 0.4)),
    );
  }
}
