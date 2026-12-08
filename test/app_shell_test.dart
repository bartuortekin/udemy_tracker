import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:udemy_tracker/core/database/app_database.dart';
import 'package:udemy_tracker/core/state/app_store.dart';
import 'package:udemy_tracker/main.dart';

/// Guards against the app entry point losing the Today/Courses/Stats shell.
void main() {
  sqfliteFfiInit();

  testWidgets('app starts on Today and reaches every tab', (tester) async {
    final (db, store) = (await tester.runAsync(() async {
      final db = await AppDatabase.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
      );
      return (db, await AppStore.load(db));
    }))!;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appStoreProvider.overrideWith((ref) => store)],
        child: const MyApp(),
      ),
    );

    expect(find.text("Today's plan"), findsOneWidget);

    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    expect(find.text('No courses yet.'), findsOneWidget);

    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('Overview'), findsOneWidget);

    await tester.runAsync(db.close);
  });
}
