// A database that doesn't open used to leave LecCheck on its empty splash.
// Now: the recovery page, and Welcome offering the backups when the file was
// emptied, which looks like a new install.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/app/sync_providers.dart';
import 'package:leccheck/core/backup/snapshot_service.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/features/settings/data_recovery_page.dart';
import 'package:leccheck/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const paths = MethodChannel('plugins.flutter.io/path_provider');

  Future<void> settle(WidgetTester tester, {int rounds = 10}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// The app on a database [damage]d after an automatic backup for [reason].
  Future<ProviderContainer> start(
    WidgetTester tester,
    void Function(File) damage, {
    SnapshotReason reason = SnapshotReason.daily,
    String locale = 'en',
    void Function(Directory snapshots)? backups,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final dir = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('leccheck_recovery_app_'),
    ))!;
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/${AppDatabase.fileName}');
    await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase(file));
      await db
          .into(db.semesters)
          .insert(
            SemestersCompanion.insert(
              id: 'sem',
              name: 'Semester A',
              startDate: '2026-10-18',
              endDate: '2027-01-22',
            ),
          );
      await SnapshotService(
        ScheduleRepository(db),
        () async => Directory('${dir.path}/snapshots'),
      ).take(reason, now: DateTime(2027, 1, 17, 9, 30));
      await db.close();
    });
    damage(file);
    backups?.call(Directory('${dir.path}/snapshots'));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      paths,
      (_) async => dir.path,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        paths,
        null,
      ),
    );
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final prefs = (await tester.runAsync(
      () => SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(),
      ),
    ))!;
    await tester.runAsync(() => prefs.setString('appearance.locale', locale));
    final container = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        // In this isolate, so the test's clock can wait for it.
        databaseProvider.overrideWith((ref) {
          final db = AppDatabase(NativeDatabase(file));
          ref.onDispose(db.close);
          return db;
        }),
        syncConfiguredProvider.overrideWithValue(false),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LecCheckApp(),
      ),
    );
    await settle(tester);
    return container;
  }

  Future<void> stop(WidgetTester tester, ProviderContainer container) async {
    await tester.pumpWidget(const SizedBox.shrink());
    final db = container.read(databaseProvider);
    container.dispose();
    var closed = false;
    unawaited(db.close().whenComplete(() => closed = true));
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    expect(closed, isTrue);
  }

  String location(ProviderContainer c) =>
      c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

  void damageHeader(File f) =>
      f.writeAsBytesSync(f.readAsBytesSync()..fillRange(0, 100, 7));

  /// Garbage in an index: every row can still be read.
  void damageIndex(File f) {
    final raw = sqlite3.open(f.path, mode: OpenMode.readOnly);
    final page =
        raw
                .select(
                  "SELECT rootpage FROM sqlite_master WHERE type = 'index' "
                  "AND tbl_name = 'courses' AND name NOT LIKE 'sqlite_%'",
                )
                .first
                .values
                .first!
            as int;
    final size = raw.select('PRAGMA page_size').first.values.first! as int;
    raw.close();
    f.writeAsBytesSync(
      f.readAsBytesSync()..fillRange((page - 1) * size, page * size, 0x5a),
    );
  }

  testWidgets('a damaged file: the recovery page, and its backup opens the '
      'app again', (tester) async {
    final c = await start(tester, damageHeader);
    expect(find.byType(DataRecoveryPage), findsOneWidget);
    expect(find.text("LecCheck can't open your data"), findsOneWidget);
    expect(find.text('Repair'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Restore the backup'));
    await settle(tester, rounds: 25);
    expect(find.byType(DataRecoveryPage), findsNothing);
    expect(location(c), '/today');
    expect(c.read(semestersProvider).value!.single.name, 'Semester A');
    await stop(tester, c);
  });

  testWidgets('starting without a backup asks first', (tester) async {
    final c = await start(tester, damageHeader);
    await tester.tap(find.text('Start without a backup'));
    await settle(tester);
    expect(find.text('Start without a backup?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.byType(DataRecoveryPage), findsOneWidget);
    await stop(tester, c);
  });

  testWidgets('an emptied file looks like a new install: Welcome offers the '
      'automatic backups', (tester) async {
    final c = await start(tester, (f) => f.writeAsBytesSync([]));
    expect(location(c), '/welcome');
    await tester.tap(find.text('This device has automatic backups'));
    await settle(tester);
    await tester.tap(find.textContaining('9:30'));
    await settle(tester, rounds: 25);
    expect(location(c), '/today');
    await stop(tester, c);
  });

  testWidgets('but not after signing out with "remove"', (tester) async {
    final c = await start(
      tester,
      (f) => f.writeAsBytesSync([]),
      reason: SnapshotReason.beforeSignOut,
    );
    expect(location(c), '/welcome');
    expect(find.text('This device has automatic backups'), findsNothing);
    await stop(tester, c);
  });

  testWidgets('damage that misses the data: Repair comes first, and works', (
    tester,
  ) async {
    final c = await start(tester, damageIndex);
    expect(find.widgetWithText(FilledButton, 'Repair'), findsOneWidget);
    // The backup is still there to choose, but isn't the first offer.
    expect(find.text('Restore the backup'), findsNothing);
    expect(find.text('Choose a backup'), findsOneWidget);

    await tester.tap(find.text('Repair'));
    await settle(tester, rounds: 25);
    expect(location(c), '/today');
    expect(c.read(semestersProvider).value!.single.name, 'Semester A');
    await stop(tester, c);
  });

  testWidgets("the newest backup can't be read: the page says so, and an "
      'older one works', (tester) async {
    final c = await start(
      tester,
      damageHeader,
      backups: (dir) =>
          File('${dir.path}/snapshot-20270118T103000-daily.json.gz')
              .writeAsBytesSync([1, 2, 3]),
    );
    await tester.tap(find.text('Restore the backup'));
    await settle(tester);
    expect(find.byType(DataRecoveryPage), findsOneWidget);
    expect(find.textContaining("That didn't work"), findsOneWidget);

    await tester.tap(find.text('Choose a backup'));
    await settle(tester);
    await tester.tap(find.textContaining('9:30'));
    await settle(tester, rounds: 25);
    expect(location(c), '/today');
    expect(c.read(semestersProvider).value!.single.name, 'Semester A');
    await stop(tester, c);
  });

  testWidgets('no backups: nothing to restore is offered, and starting '
      'without one opens Welcome', (tester) async {
    final c = await start(
      tester,
      damageHeader,
      backups: (dir) => dir.deleteSync(recursive: true),
    );
    expect(find.text('Restore the backup'), findsNothing);
    expect(find.text('Choose a backup'), findsNothing);
    await tester.tap(find.text('Start without a backup'));
    await settle(tester);
    await tester.tap(find.text('Start without a backup').last);
    await settle(tester, rounds: 25);
    expect(location(c), '/welcome');
    expect(find.text('This device has automatic backups'), findsNothing);
    await stop(tester, c);
  });

  testWidgets('an update that failed: the data from before it comes back', (
    tester,
  ) async {
    final c = await start(tester, (f) {
      final raw = sqlite3.open(f.path);
      raw.userVersion = AppDatabase.currentVersion - 1;
      raw.close();
    });
    expect(find.widgetWithText(FilledButton, 'Try again'), findsOneWidget);
    expect(find.text('Restore the backup'), findsNothing);
    expect(find.text('Choose a backup'), findsOneWidget);
    await tester.tap(find.text('Restore the data from before the update'));
    await settle(tester, rounds: 25);
    expect(location(c), '/today');
    expect(c.read(semestersProvider).value!.single.name, 'Semester A');
    await stop(tester, c);
  });

  testWidgets("a sound file that doesn't open: Try again comes first, and "
      "says when it didn't help", (tester) async {
    final c = await start(tester, (f) {
      final raw = sqlite3.open(f.path);
      raw.userVersion = AppDatabase.currentVersion - 1;
      raw.close();
    });
    expect(find.byType(DataRecoveryPage), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Try again'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await settle(tester, rounds: 25);
    expect(find.byType(DataRecoveryPage), findsOneWidget);
    expect(find.textContaining("That didn't work"), findsOneWidget);
    await stop(tester, c);
  });

  testWidgets('in Hebrew too', (tester) async {
    final c = await start(tester, damageHeader, locale: 'he');
    final context = tester.element(find.byType(DataRecoveryPage));
    expect(Directionality.of(context), TextDirection.rtl);
    await tester.tap(find.text(AppLocalizations.of(context).recoveryRestore));
    await settle(tester, rounds: 25);
    expect(location(c), '/today');
    await stop(tester, c);
  });
}
