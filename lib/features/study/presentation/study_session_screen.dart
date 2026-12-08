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
                ? 'Sessions shorter than one minute are not recorded.'
                : 'This course is already complete.',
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
    return Scaffold(
      appBar: AppBar(title: Text(widget.course.title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _formatTime(_seconds),
              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            if (!_isRunning)
              ElevatedButton(
                onPressed: _startTimer,
                child: const Text('Start'),
              ),
            if (_isRunning)
              ElevatedButton(
                onPressed: _stopTimer,
                child: const Text('Finish'),
              ),
          ],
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
