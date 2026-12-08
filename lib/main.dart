import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:sqflite/sqflite.dart';
import 'app_shell.dart';
import 'core/database/app_database.dart';
import 'core/database/legacy_hive_migration.dart';
import 'core/notifications/reminder_scheduler.dart';
import 'core/state/app_store.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = await AppDatabase.open();
  await _importLegacyHiveData(db);
  final store = await AppStore.load(
    db,
    reminderScheduler: LocalNotificationReminderScheduler(),
  );
  // Scheduled notifications survive restarts; re-sync in case the time zone
  // or app version changed. Never block startup on it.
  store.syncReminder().catchError(
    (Object error) => debugPrint('Reminder sync failed: $error'),
  );

  runApp(
    ProviderScope(
      overrides: [appStoreProvider.overrideWith((ref) => store)],
      child: const MyApp(),
    ),
  );
}

/// Older builds stored data with Hive. Import it once; never block startup.
Future<void> _importLegacyHiveData(Database db) async {
  final migration = LegacyHiveMigration(db);
  try {
    if (await migration.isDone) {
      return;
    }
    await Hive.initFlutter();
    final result = await migration.run();
    debugPrint(
      'Hive -> SQLite: ${result.courses} courses, '
      '${result.sessions} sessions imported.',
    );
  } catch (error, stackTrace) {
    debugPrint('Legacy Hive import failed: $error\n$stackTrace');
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kurs Takip',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const AppShell(),
    );
  }
}
