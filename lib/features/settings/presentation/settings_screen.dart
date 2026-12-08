import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/export/data_export.dart';
import '../../../core/settings/reminder_settings.dart';
import '../../../core/state/app_store.dart';
import '../../planner/presentation/today_dashboard_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final reminder = store.reminder;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        children: [
          const _SectionHeader('Çalışma'),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Günlük çalışma süresi'),
            subtitle: Text('${store.dailyAvailableMinutes} dakika'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showDailyCapacityDialog(
              context,
              initialMinutes: store.dailyAvailableMinutes,
              onSave: store.setDailyAvailableMinutes,
            ),
          ),
          const _SectionHeader('Hatırlatma'),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_outlined),
            title: const Text('Günlük hatırlatma'),
            subtitle: Text(
              reminder.enabled
                  ? 'Her gün ${reminder.timeLabel} saatinde bildirim gönderilir'
                  : 'Kapalı',
            ),
            value: reminder.enabled,
            onChanged: (enabled) => _updateReminder(
              context,
              store,
              reminder.copyWith(enabled: enabled),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Hatırlatma saati'),
            subtitle: Text(reminder.timeLabel),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: reminder.hour,
                  minute: reminder.minute,
                ),
              );
              if (picked != null && context.mounted) {
                await _updateReminder(
                  context,
                  store,
                  reminder.copyWith(hour: picked.hour, minute: picked.minute),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.notification_add_outlined),
            title: const Text('Test bildirimi gönder'),
            subtitle: const Text('Bildirimlerin çalıştığını hemen kontrol et'),
            onTap: () => _sendTestReminder(context, store),
          ),
          const _SectionHeader('Veriler'),
          ListTile(
            leading: const Icon(Icons.ios_share),
            title: const Text('Verileri dışa aktar'),
            subtitle: Text(
              '${store.courses.length} kurs, ${store.sessions.length} oturum '
              '· JSON yedeği olarak paylaş',
            ),
            onTap: () => _exportData(context, store),
          ),
          const _SectionHeader('Hakkında'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Kurs Takip'),
            subtitle: const _VersionText(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Text(
              'Veriler yalnızca bu cihazda, SQLite veritabanında saklanır. '
              'Uygulamanın Udemy ile resmi bir bağlantısı yoktur.',
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updateReminder(
    BuildContext context,
    AppStore store,
    ReminderSettings settings,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final applied = await store.setReminder(settings);
      if (!applied) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Bildirim izni verilmedi. Telefon ayarlarından izin verebilirsin.',
            ),
          ),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Hatırlatma ayarlanamadı.')),
      );
    }
  }

  Future<void> _sendTestReminder(BuildContext context, AppStore store) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await store.sendTestReminder();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Bildirim gönderilemedi.')),
      );
    }
  }

  Future<void> _exportData(BuildContext context, AppStore store) async {
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    try {
      final now = DateTime.now();
      final json = buildExportJson(
        courses: store.courses,
        sessions: store.sessions,
        dailyAvailableMinutes: store.dailyAvailableMinutes,
        reminder: store.reminder,
        exportedAt: now,
      );
      final directory = await getTemporaryDirectory();
      final file = File(p.join(directory.path, exportFileName(now)));
      await file.writeAsString(json);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: 'Kurs Takip yedeği',
          // Required for the share sheet anchor on iPad.
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Veriler dışa aktarılamadı.')),
      );
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _VersionText extends StatefulWidget {
  const _VersionText();

  @override
  State<_VersionText> createState() => _VersionTextState();
}

class _VersionTextState extends State<_VersionText> {
  late final Future<String> _version = _loadVersion();

  static Future<String> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return 'Sürüm ${info.version} (${info.buildNumber})';
    } catch (_) {
      return 'Sürüm bilgisi alınamadı';
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _version,
      builder: (context, snapshot) => Text(snapshot.data ?? ''),
    );
  }
}
