import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/state/app_store.dart';
import '../../../core/utils/app_date_format.dart';
import '../../../core/utils/course_progress.dart';
import '../data/course_model.dart';

class AddCourseScreen extends ConsumerStatefulWidget {
  const AddCourseScreen({super.key});

  @override
  ConsumerState<AddCourseScreen> createState() => _AddCourseScreenState();
}

class _AddCourseScreenState extends ConsumerState<AddCourseScreen> {
  final _titleController = TextEditingController();
  final _durationController = TextEditingController();
  final _sectionsController = TextEditingController();
  final _uuid = const Uuid();

  DateTime? _startDate;
  DateTime? _targetDate;

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _pickTargetDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _targetDate = picked);
    }
  }

  Future<void> _saveCourse() async {
    final title = _titleController.text.trim();
    final durationHours = int.tryParse(_durationController.text);
    final sections = int.tryParse(_sectionsController.text);
    final errors = <String>[];

    if (title.isEmpty) {
      errors.add('Kurs adı boş olamaz.');
    }
    if (durationHours == null || durationHours <= 0) {
      errors.add('Toplam süre sıfırdan büyük olmalı.');
    }
    if (sections == null || sections <= 0) {
      errors.add('Bölüm sayısı sıfırdan büyük olmalı.');
    }
    if (_startDate == null) {
      errors.add('Başlangıç tarihi seçin.');
    }
    if (_targetDate == null) {
      errors.add('Hedef bitiş tarihi seçin.');
    }
    if (_startDate != null &&
        _targetDate != null &&
        calendarDayDifference(_startDate!, _targetDate!) < 0) {
      errors.add('Hedef tarih başlangıç tarihinden önce olamaz.');
    }

    if (errors.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(errors.join('\n'))));
      return;
    }

    final validDurationHours = durationHours!;
    final validSections = sections!;
    final validStartDate = _startDate!;
    final validTargetDate = _targetDate!;
    final totalMinutes = validDurationHours * 60;
    final totalDays = calendarDayDifference(
      validStartDate,
      validTargetDate,
    ).clamp(1, 9999).toInt();
    final course = Course(
      id: _uuid.v4(),
      title: title,
      totalDurationMinutes: totalMinutes,
      totalSections: validSections,
      // Legacy per-course field; the global daily capacity drives plans.
      dailyStudyMinutes: 0,
      startDate: validStartDate,
      totalDays: totalDays,
      targetDate: validTargetDate,
    );

    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(appStoreProvider).addCourse(course);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Kurs kaydedilemedi. Tekrar deneyin.')),
      );
      return;
    }
    messenger.showSnackBar(const SnackBar(content: Text('Kurs kaydedildi.')));
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    _sectionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kurs ekle')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Kurs adı'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Toplam süre (saat)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sectionsController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Bölüm sayısı'),
            ),
            const SizedBox(height: 16),
            _DateSelector(
              label: 'Başlangıç tarihi',
              date: _startDate,
              onPressed: _pickStartDate,
            ),
            _DateSelector(
              label: 'Hedef bitiş tarihi',
              date: _targetDate,
              onPressed: _pickTargetDate,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _saveCourse, child: const Text('Kaydet')),
          ],
        ),
      ),
    );
  }
}

class _DateSelector extends StatelessWidget {
  const _DateSelector({
    required this.label,
    required this.date,
    required this.onPressed,
  });

  final String label;
  final DateTime? date;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            date == null ? '$label seçin' : '$label: ${_formatDate(date!)}',
          ),
        ),
        TextButton(onPressed: onPressed, child: const Text('Seç')),
      ],
    );
  }

  String _formatDate(DateTime date) => formatCompactDate(date);
}
