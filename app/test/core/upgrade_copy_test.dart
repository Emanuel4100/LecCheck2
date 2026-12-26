// The copy made before every schema upgrade, and going back to it: through
// the app's own way of opening the database, on throwaway folders.
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/data_recovery.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/sync_providers.dart';
import 'package:leccheck/core/backup/snapshot_service.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/upgrade_copy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:drift_dev/api/migrations_native.dart';

import '../drift/leccheck/generated/schema.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const current = AppDatabase.currentVersion;

  late Directory dir;
  late File file;
  ProviderContainer? container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('leccheck_upgrade_');
    file = File('${dir.path}/${AppDatabase.fileName}');
    messenger.setMockMethodCallHandler(paths, (_) async => dir.path);
  });

  Future<void> stop() async {
    await container?.read(databaseProvider).closeAndRelease();
    container?.dispose();
    container = null;
  }

  tearDown(() async {
    await stop();
    messenger.setMockMethodCallHandler(paths, null);
    await dir.delete(recursive: true);
  });

  /// Opens the app's database, and says how it went.
  Future<DatabaseCheck> start() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    final c = container = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        syncConfiguredProvider.overrideWithValue(false),
        syncEngineProvider.overrideWithValue(null),
      ],
    );
    c.listen(databaseCheckProvider, (_, _) {});
    c.listen(semestersProvider, (_, _) {});
    return c.read(databaseCheckProvider.future);
  }

  T raw<T>(File f, T Function(Database) use) {
    final db = sqlite3.open(f.path);
    try {
      return use(db);
    } finally {
      db.close();
    }
  }

  /// The database as the LecCheck with schema [version] left it.
  Future<void> old(int version) async {
    final schema = await SchemaVerifier(GeneratedHelper()).schemaAt(version);
    final db = schema.rawDatabase
      ..execute(
        'INSERT INTO semesters (id, name, start_date, end_date) '
        "VALUES ('sem', 'סמסטר א׳', '2026-10-18', '2027-01-22')",
      )
      ..execute(
        'INSERT INTO courses (id, semester_id, name, deleted) '
        "VALUES ('calc', 'sem', 'Calculus', 0), ('old', 'sem', 'Old', 1)",
      )
      ..execute(
        'INSERT INTO meetings (id, course_id, weekday, start_min, end_min) '
        "VALUES ('calc-l', 'calc', 7, 600, 720)",
      )
      ..execute(
        'INSERT INTO session_overrides (id, meeting_id, original_date, '
        "status, notes) VALUES ('calc-l_20261025', 'calc-l', '2026-10-25', "
        "'attended', 'a note')",
      )
      ..execute(
        'INSERT INTO requirements (id, course_id, min_percent, '
        "recordings_count) VALUES ('req', 'calc', 80, 1)",
      )
      ..execute("INSERT INTO user_settings (id, use24h) VALUES ('me', 1)")
      ..execute(
        'INSERT INTO outbox (tbl, row_id, patch, hlc) '
        "VALUES ('courses', 'calc', '{\"name\":\"Calculus\"}', 'stamp')",
      )
      ..userVersion = version
      ..execute('VACUUM INTO ?', [file.path]);
    db.close();
  }

  /// Makes the last step fail: its column is already there.
  void breakLastStep() => raw(
    file,
    (db) => db.execute(
      "ALTER TABLE session_overrides ADD COLUMN subject TEXT NOT NULL "
      "DEFAULT ''",
    ),
  );

  List<UpgradeCopy> copies() => UpgradeCopies.list(dir);

  Future<void> expectData() async {
    final db = container!.read(databaseProvider);
    final tables = await container!
        .read(repositoryProvider)
        .exportRows(includeDeleted: true);
    expect(tables['semesters']!.single['name'], 'סמסטר א׳');
    expect(
      {for (final c in tables['courses']!) c['id']: c['deleted']},
      {'calc': false, 'old': true},
    );
    expect(tables['meetings']!.single['startMin'], 600);
    expect(tables['session_overrides']!.single['status'], 'attended');
    expect(tables['session_overrides']!.single['notes'], 'a note');
    expect(tables['requirements']!.single['recordingsCount'], isTrue);
    expect(tables['user_settings']!.single['use24h'], isTrue);
    final waiting = (await db.select(db.outbox).get()).single;
    expect(waiting.hlc, 'stamp');
    expect(waiting.patch, '{"name":"Calculus"}');
    expect(waiting.ifAbsent, isFalse);
  }

  DataRecovery recovery() => container!.read(dataRecoveryProvider.notifier);

  test('a new install and an up-to-date database make no copy', () async {
    expect(await start(), DatabaseCheck.ok);
    await stop();
    expect(await start(), DatabaseCheck.ok);
    expect(copies(), isEmpty);
  });

  for (var from = 1; from < current; from++) {
    test('v$from: copied, then upgraded with everything in it', () async {
      await old(from);
      expect(await start(), DatabaseCheck.ok);
      await expectData();
      final copy = copies().single;
      expect(copy.version, from);
      raw(copy.file, (db) {
        expect(db.userVersion, from);
        expect(
          db.select('SELECT name FROM semesters').single['name'],
          'סמסטר א׳',
        );
        expect(db.select('SELECT * FROM outbox'), hasLength(1));
      });
      await stop();
      expect(await start(), DatabaseCheck.ok);
      expect(copies(), hasLength(1), reason: 'only before an upgrade');
    });

    test('v$from: when the upgrade fails, nothing changes, and the data '
        'from before it comes back', () async {
      await old(from);
      breakLastStep();
      final before = raw(
        file,
        (db) => db.select('SELECT sql FROM sqlite_master').rows,
      );
      expect(await start(), DatabaseCheck.failed);
      raw(file, (db) {
        expect(db.userVersion, from, reason: 'no step was kept');
        expect(db.select('SELECT sql FROM sqlite_master').rows, before);
      });
      expect(await recovery().readable(), isNull);
      final data = await recovery().beforeUpdate();
      expect(data, isNotNull);
      await recovery().repair(data!);
      expect(
        await container!.read(databaseCheckProvider.future),
        DatabaseCheck.ok,
      );
      await expectData();
    });
  }

  test(
    'no copy, no upgrade; Try again upgrades once there can be one',
    () async {
      await old(current - 1);
      final before = file.readAsBytesSync();
      final blocker = File('${dir.path}/${UpgradeCopies.folder}')
        ..writeAsStringSync('in the way');
      expect(await start(), DatabaseCheck.failed);
      expect(file.readAsBytesSync(), before);

      blocker.deleteSync();
      await recovery().tryAgain();
      expect(
        await container!.read(databaseCheckProvider.future),
        DatabaseCheck.ok,
      );
      await expectData();
      expect(copies(), hasLength(1));
    },
  );

  test("a failing upgrade tried again and again doesn't push out the older "
      'copy', () async {
    final folder = Directory('${dir.path}/${UpgradeCopies.folder}')
      ..createSync();
    await old(1);
    file.renameSync('${folder.path}/leccheck-v1-20250101T080000.sqlite');
    await old(current - 1);
    breakLastStep();
    for (var i = 0; i < 4; i++) {
      expect(await start(), DatabaseCheck.failed);
      await stop();
    }
    expect([for (final c in copies()) c.version], [current - 1, 1]);
  });

  test(
    'the last two copies are kept, and a half-made one is removed',
    () async {
      final folder = Directory('${dir.path}/${UpgradeCopies.folder}')
        ..createSync();
      for (var v = 1; v <= 3; v++) {
        File('${folder.path}/leccheck-v$v-2025010${v}T080000.sqlite')
            .writeAsBytesSync([v]);
      }
      File('${folder.path}/copy.part').writeAsBytesSync([1]);
      await old(current - 1);
      expect(await start(), DatabaseCheck.ok);
      expect([for (final c in copies()) c.version], [current - 1, 3]);
      expect(folder.listSync(), hasLength(2));
    },
  );

  group('when the file is damaged after the update', () {
    Future<void> damageAfterUpdate(DateTime? backup) async {
      await old(current - 1);
      expect(await start(), DatabaseCheck.ok);
      if (backup != null) {
        await container!
            .read(snapshotServiceProvider)
            .take(SnapshotReason.daily, now: backup);
      }
      await stop();
      file.writeAsBytesSync(file.readAsBytesSync()..fillRange(0, 100, 7));
      expect(await start(), DatabaseCheck.damaged);
    }

    test('the copy is offered if no backup is newer', () async {
      await damageAfterUpdate(DateTime(2025));
      await recovery().repair((await recovery().beforeUpdate())!);
      await expectData();
    });

    test('a newer backup is offered instead', () async {
      await damageAfterUpdate(DateTime.now().add(const Duration(days: 1)));
      expect(await recovery().beforeUpdate(), isNull);
    });

    test('a damaged copy is not offered', () async {
      await damageAfterUpdate(null);
      copies().single.file.writeAsBytesSync([1, 2, 3]);
      expect(await recovery().beforeUpdate(), isNull);
    });
  });
}
