import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/state/app_store.dart';
import '../../courses/data/course_model.dart';
import '../data/study_session_model.dart';

class StudySessionScreen extends ConsumerStatefulWidget {
  const StudySessionScreen({super.key, required this.course});

  final Course course;

  @override
  ConsumerState<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends ConsumerState<StudySessionScreen> {
  Timer? _timer;
  var _seconds = 0;
  var _isRunning = false;
  DateTime? _startedAt;

  /// Elapsed time is derived from the wall clock, so it stays correct even if
  /// timer ticks are paused while the app is in the background.
  int get _elapsedSeconds {
    final startedAt = _startedAt;
    return startedAt == null
        ? 0
        : DateTime.now().difference(startedAt).inSeconds;
  }

  void _startTimer() {
    _startedAt = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _seconds = _elapsedSeconds);
      }
    });
    setState(() => _isRunning = true);
  }

  Future<void> _stopTimer() async {
    _timer?.cancel();
    final now = DateTime.now();
    final elapsedMinutes = _elapsedSeconds ~/ 60;
    final messenger = ScaffoldMessenger.of(context);
    final update = await ref
        .read(appStoreProvider)
        .recordProgress(
          course: widget.course,
          requestedMinutes: elapsedMinutes,
          startedAt: _startedAt ?? now,
          endedAt: now,
          source: StudySessionSource.timer,
        );
    if (update.recordedMinutes == 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            elapsedMinutes == 0
                ? 'Bir dakikadan kısa oturumlar kaydedilmez.'
                : 'Bu kurs zaten tamamlandı.',
          ),
        ),
      );
    }
    if (!mounted) {
      return;
    }
    setState(() => _isRunning = false);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final course = widget.course;
    final total = course.totalDurationMinutes;
    final progress = total > 0
        ? (course.completedMinutes / total).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final remainingHours =
        ((total - course.completedMinutes).clamp(0, total) / 60)
            .toStringAsFixed(1);
    // The ring fills once per minute, since only whole minutes are recorded.
    final minuteProgress = (_seconds % 60) / 60;

    return Scaffold(
      appBar: AppBar(title: const Text('Çalışma oturumu')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Text(
                course.title,
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '%${(progress * 100).round()} tamamlandı · $remainingHours saat kaldı',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              SizedBox.square(
                dimension: 260,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: _isRunning ? minuteProgress : 0,
                      strokeWidth: 14,
                      strokeCap: StrokeCap.round,
                      backgroundColor: colors.primaryContainer,
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatTime(_seconds),
                            style: theme.textTheme.displayMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            _isRunning ? 'çalışılıyor' : 'hazır',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: _isRunning
                    ? FilledButton.tonalIcon(
                        onPressed: _stopTimer,
                        icon: const Icon(Icons.stop_rounded),
                        label: const Text('Bitir ve kaydet'),
                      )
                    : FilledButton.icon(
                        onPressed: _startTimer,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Başla'),
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                'Bir dakikadan kısa oturumlar kaydedilmez.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }
}
