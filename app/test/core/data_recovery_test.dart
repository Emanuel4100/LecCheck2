// A database that doesn't open, and getting the data back: through the app's
// own way of opening it (drift's shared isolate), on throwaway folders.
import 'dart:io';

import 'package:drift/drift.dart' show OrderingTerm, Value, driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/data_recovery.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/sync_providers.dart';
import 'package:leccheck/core/backup/snapshot_service.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/database_file.dart';
import 'package:leccheck/core/sync/sync_recorder.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late Directory dir;
  late File file;
  late ProviderContainer container;

  Future<ProviderContainer> start({bool account = false}) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    if (account) await prefs.setString(SyncRecorder.attachedAccountKey, 'g:1');
    final container = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        syncConfiguredProvider.overrideWithValue(account),
        syncEngineProvider.overrideWithValue(null),
      ],
    );
    // As in the app: the router listens to these two...
    container.listen(databaseCheckProvider, (_, _) {});
    container.listen(semestersProvider, (_, _) {});
    // ...and a stream nobody watches is paused.
    container.read(recentlyDeletedProvider);
    return container;
  }

  Future<void> addSemester(AppDatabase db, String id) => db
      .into(db.semesters)
      .insert(
        SemestersCompanion.insert(
          id: id,
          name: id,
          startDate: '2026-10-18',
          endDate: '2027-01-22',
        ),
      );

  Future<Set<String>> semesters() async => {
    for (final s in await container.read(repositoryProvider).semesters()) s.id,
  };

  Future<DatabaseCheck> check() => container.read(databaseCheckProvider.future);

  DataRecovery recovery() => container.read(dataRecoveryProvider.notifier);

  List<File> kept() {
    final folder = Directory('${dir.path}/${DatabaseFile.keptFolder}');
    return folder.existsSync()
        ? folder.listSync().whereType<File>().toList()
        : const [];
  }

  /// "backed up" is in the automatic backup and the database, "later" only
  /// in the database.
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('leccheck_recovery_');
    file = File('${dir.path}/${AppDatabase.fileName}');
    messenger.setMockMethodCallHandler(paths, (_) async => dir.path);
    container = await start();
    expect(await check(), DatabaseCheck.ok);
    final db = container.read(databaseProvider);
    await addSemester(db, 'backed up');
    await container
        .read(snapshotServiceProvider)
        .take(SnapshotReason.daily, now: DateTime(2027, 1, 17, 9, 30));
    await addSemester(db, 'later');
    await db
        .into(db.outbox)
        .insert(
          OutboxCompanion.insert(
            tbl: 'semesters',
            rowId: 'later',
            patch: '{"name":"later"}',
            hlc: 'stamp',
          ),
        );
    await db.closeAndRelease();
    container.dispose();
  });

  tearDown(() async {
    await container.read(databaseProvider).closeAndRelease();
    container.dispose();
    messenger.setMockMethodCallHandler(paths, null);
    await dir.delete(recursive: true);
  });

  void damageHeader() {
    final bytes = file.readAsBytesSync()..fillRange(0, 100, 7);
    file.writeAsBytesSync(bytes);
  }

  /// Garbage in an index: SQLite reports the file, the rows are all there.
  void damageIndex() {
    final raw = sqlite3.open(file.path, mode: OpenMode.readOnly);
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
    final bytes = file.readAsBytesSync()
      ..fillRange((page - 1) * size, page * size, 0x5a);
    file.writeAsBytesSync(bytes);
  }

  Future<Snapshot> backup() async =>
      (await container.read(snapshotServiceProvider).list()).first;

  test('a damaged file: the backup goes into a new database, and the old '
      'file is kept as it was', () async {
    damageHeader();
    final before = file.readAsBytesSync();
    container = await start();
    expect(await check(), DatabaseCheck.damaged);
    expect(await recovery().readable(), isNull);

    await recovery().startFrom(await backup());
    expect(await check(), DatabaseCheck.ok);
    expect(await semesters(), {'backed up'});
    expect(kept().single.readAsBytesSync(), before);
    expect(container.read(dataRecoveryProvider), isFalse);
  });

  test('a file cut in half is damaged too', () async {
    final bytes = file.readAsBytesSync();
    file.writeAsBytesSync(Uint8List.sublistView(bytes, 0, bytes.length ~/ 2));
    container = await start();
    expect(await check(), DatabaseCheck.damaged);
    await recovery().startFrom(await backup());
    expect(await semesters(), {'backed up'});
  });

  test('damage that misses the data: the repair keeps every row, and the '
      'changes waiting to sync', () async {
    damageIndex();
    container = await start();
    expect(await check(), DatabaseCheck.damaged);
    final readable = await recovery().readable();
    expect(readable, isNotNull);

    await recovery().repair(readable!);
    expect(await check(), DatabaseCheck.ok);
    expect(await semesters(), {'backed up', 'later'});
    final db = container.read(databaseProvider);
    final waiting = await db.select(db.outbox).get();
    expect(waiting.single.hlc, 'stamp');
    expect(waiting.single.patch, '{"name":"later"}');
    expect(kept(), hasLength(1));
  });

  test('with an account, the backup only fills what the account is missing: '
      'it is older', () async {
    damageHeader();
    container = await start(account: true);
    expect(await check(), DatabaseCheck.damaged);
    await recovery().startFrom(await backup());
    final db = container.read(databaseProvider);
    final offered = await db.select(db.outbox).get();
    expect(offered, isNotEmpty);
    expect(offered.every((e) => e.ifAbsent), isTrue);
  });

  test("a backup that can't be read changes nothing", () async {
    damageHeader();
    final before = file.readAsBytesSync();
    container = await start();
    await check();
    final snapshot = await backup();
    snapshot.file.writeAsBytesSync([1, 2, 3]);
    await expectLater(recovery().startFrom(snapshot), throwsA(anything));
    expect(file.readAsBytesSync(), before);
    expect(kept(), isEmpty);
    expect(container.read(dataRecoveryProvider), isFalse);
  });

  test('a failed upgrade of a sound file: not called damaged, and Try again '
      'opens it once the cause is gone', () async {
    void version(int v) {
      final raw = sqlite3.open(file.path);
      raw.userVersion = v;
      raw.close();
    }

    // The upgrade adds a column that's already there, and fails.
    version(AppDatabase.currentVersion - 1);
    container = await start();
    expect(await check(), DatabaseCheck.failed);
    await recovery().tryAgain();
    expect(await check(), DatabaseCheck.failed);

    version(AppDatabase.currentVersion);
    await recovery().tryAgain();
    expect(await check(), DatabaseCheck.ok);
    expect(await semesters(), {'backed up', 'later'});
    expect(kept(), isEmpty);
  });

  test(
    'starting without a backup keeps the old file and the backups',
    () async {
      damageHeader();
      container = await start();
      await check();
      await recovery().startFrom(null);
      expect(await check(), DatabaseCheck.ok);
      expect(await semesters(), isEmpty);
      expect(kept(), hasLength(1));
      // Welcome offers the backups; this is what its Restore does.
      await recovery().fillFrom(await backup());
      expect(await semesters(), {'backed up'});
    },
  );

  test('the journals move with the file', () async {
    container = await start();
    await check();
    await container.read(databaseProvider).closeAndRelease();
    File('${file.path}-journal').writeAsStringSync('journal');
    final moved = await DatabaseFile.setAside(
      file: file,
      now: DateTime(2027, 1, 20, 9, 30),
    );
    expect(moved!.path, endsWith('leccheck-20270120T093000.sqlite'));
    expect(File('${moved.path}-journal').readAsStringSync(), 'journal');
    expect(file.existsSync(), isFalse);
    expect(File('${file.path}-journal').existsSync(), isFalse);
  });

  /// A row of every synced kind, with a deleted one, empty fields and text
  /// that needs care.
  Future<void> addEveryKind(AppDatabase db) async {
    await db.batch((b) {
      b
        ..insert(
          db.courses,
          CoursesCompanion.insert(
            id: 'calc',
            semesterId: 'later',
            name: 'חדו"א א׳ 📐',
            notes: const Value("line 1\nline 2 'quoted' \\ end"),
            links: const Value('[{"title":"אתר","url":"https://example.com"}]'),
            panoptoFolders: const Value('[]'),
          ),
        )
        ..insert(
          db.courses,
          CoursesCompanion.insert(
            id: 'dropped',
            semesterId: 'later',
            name: 'Dropped',
            deleted: const Value(true),
          ),
        )
        ..insert(
          db.meetings,
          MeetingsCompanion.insert(
            id: 'calc-l',
            courseId: 'calc',
            weekday: const Value(7),
            startMin: 600,
            endMin: 720,
          ),
        )
        ..insertAll(db.sessionOverrides, [
          for (var i = 0; i < 60; i++)
            SessionOverridesCompanion.insert(
              id: 'calc-l_$i',
              meetingId: 'calc-l',
              originalDate:
                  '2026-11-${(i % 30 + 1).toString().padLeft(2, '0')}',
              status: Value(i.isEven ? 'attended' : null),
              notes: Value('note $i ' * 20),
              excluded: Value(i % 7 == 0),
            ),
        ])
        ..insert(
          db.noClassRanges,
          NoClassRangesCompanion.insert(
            id: 'off',
            semesterId: 'later',
            startDate: '2026-12-10',
            endDate: '2026-12-11',
          ),
        )
        ..insert(
          db.requirements,
          RequirementsCompanion.insert(
            id: 'req',
            courseId: 'calc',
            minPercent: 80,
          ),
        )
        ..insert(
          db.userSettings,
          UserSettingsCompanion.insert(
            id: 'me',
            meetingNumbers: const Value(false),
          ),
        );
    });
  }

  /// Every row in the open database by table and id, deleted ones too.
  Future<Map<String, Map<Object?, Map<String, Object?>>>> everything() async {
    final tables = await container
        .read(repositoryProvider)
        .exportRows(includeDeleted: true);
    return {
      for (final MapEntry(:key, :value) in tables.entries)
        key: {for (final row in value) row['id']: row},
    };
  }

  /// Adds [addEveryKind] and a backup of it, closes, and returns all of it.
  Future<Map<String, Map<Object?, Map<String, Object?>>>> fill() async {
    container = await start();
    await check();
    await addEveryKind(container.read(databaseProvider));
    await container
        .read(snapshotServiceProvider)
        .take(SnapshotReason.daily, now: DateTime(2027, 1, 18, 9, 30));
    final all = await everything();
    expect(all.values.every((rows) => rows.isNotEmpty), isTrue);
    await container.read(databaseProvider).closeAndRelease();
    container.dispose();
    return all;
  }

  test('the repair brings back every kind of row exactly, and they are still '
      'there after a restart', () async {
    final all = await fill();
    damageIndex();
    container = await start();
    expect(await check(), DatabaseCheck.damaged);
    await recovery().repair((await recovery().readable())!);
    expect(await everything(), all);

    await container.read(databaseProvider).closeAndRelease();
    container.dispose();
    container = await start();
    expect(await check(), DatabaseCheck.ok);
    expect(await everything(), all);
  });

  test('so does the backup', () async {
    final all = await fill();
    damageHeader();
    container = await start();
    expect(await check(), DatabaseCheck.damaged);
    await recovery().startFrom(await backup());
    expect(await check(), DatabaseCheck.ok);
    expect(await everything(), all);
  });

  for (final (name, garbage) in [('zeros', 0), ('garbage', 0x5a)]) {
    test('$name in any one page of the file: a repair is offered only when '
        'every row is there', () async {
      final all = await fill();
      final good = file.readAsBytesSync();
      final raw = sqlite3.open(file.path, mode: OpenMode.readOnly);
      final size = raw.select('PRAGMA page_size').first.values.first! as int;
      raw.close();
      var repairs = 0;
      var refusals = 0;
      for (var page = 0; page < good.length ~/ size; page++) {
        for (final suffix in const ['-wal', '-shm', '-journal']) {
          final journal = File('${file.path}$suffix');
          if (journal.existsSync()) journal.deleteSync();
        }
        file.writeAsBytesSync(
          Uint8List.fromList(good)
            ..fillRange(page * size, (page + 1) * size, garbage),
        );
        container = await start();
        final result = await check();
        if (result == DatabaseCheck.ok) {
          expect(await everything(), all, reason: 'page ${page + 1}: ok');
        } else {
          expect(result, DatabaseCheck.damaged, reason: 'page ${page + 1}');
          final readable = await recovery().readable();
          if (readable == null) {
            refusals++;
          } else {
            repairs++;
            await recovery().repair(readable);
            expect(await everything(), all, reason: 'page ${page + 1}: repair');
          }
        }
        await container.read(databaseProvider).closeAndRelease();
        container.dispose();
      }
      // Both ways were really tried.
      expect(repairs, greaterThan(0));
      expect(refusals, greaterThan(0));
      container = await start();
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('with an account, a repair sends the edits that were waiting as '
      'edits, after offering the rest', () async {
    damageIndex();
    container = await start(account: true);
    expect(await check(), DatabaseCheck.damaged);
    await recovery().repair((await recovery().readable())!);
    final db = container.read(databaseProvider);
    final waiting = await (db.select(
      db.outbox,
    )..orderBy([(o) => OrderingTerm(expression: o.seq)])).get();
    expect(waiting.last.hlc, 'stamp');
    expect(waiting.last.ifAbsent, isFalse);
    expect(waiting.length, greaterThan(1));
    expect(waiting.take(waiting.length - 1).every((e) => e.ifAbsent), isTrue);
  });

  test("when the old file can't be moved, nothing changes, and the repair "
      'works once it can', () async {
    damageIndex();
    final before = file.readAsBytesSync();
    // A file where the folder should go.
    final blocker = File('${dir.path}/${DatabaseFile.keptFolder}')
      ..writeAsStringSync('in the way');
    container = await start();
    await check();
    final readable = (await recovery().readable())!;
    await expectLater(recovery().repair(readable), throwsA(anything));
    expect(file.readAsBytesSync(), before);
    expect(container.read(dataRecoveryProvider), isFalse);

    blocker.deleteSync();
    // What the page does after a failure: reads again what can be read.
    final again = await recovery().readable();
    expect(again, isNotNull, reason: 'Repair is still offered');
    await recovery().repair(again!);
    expect(await semesters(), {'backed up', 'later'});
  });

  test('a move that fails halfway puts the journal back', () async {
    container = await start();
    await check();
    await container.read(databaseProvider).closeAndRelease();
    final before = file.readAsBytesSync();
    final journal = File('${file.path}-journal')..writeAsStringSync('journal');
    // A folder with the kept file's name: the journal moves, the file can't.
    final now = DateTime(2027, 1, 20, 9, 30);
    await Directory(
      '${dir.path}/${DatabaseFile.keptFolder}'
      '/leccheck-20270120T093000.sqlite/full',
    ).create(recursive: true);
    await expectLater(
      DatabaseFile.setAside(file: file, now: now),
      throwsA(isA<FileSystemException>()),
    );
    expect(file.readAsBytesSync(), before);
    expect(journal.readAsStringSync(), 'journal');
    journal.deleteSync();
  });

  test('damaged twice: both old files are kept', () async {
    for (var i = 1; i <= 2; i++) {
      damageHeader();
      container = await start();
      expect(await check(), DatabaseCheck.damaged);
      await recovery().startFrom(await backup());
      expect(await semesters(), {'backed up'});
      expect(kept(), hasLength(i));
      await container.read(databaseProvider).closeAndRelease();
      container.dispose();
    }
    container = await start();
    expect(await check(), DatabaseCheck.ok);
  });

  test('two taps recover once', () async {
    damageHeader();
    container = await start();
    await check();
    final snapshot = await backup();
    await Future.wait([
      recovery().startFrom(snapshot),
      recovery().startFrom(snapshot),
    ]);
    expect(await semesters(), {'backed up'});
    expect(kept(), hasLength(1));
  });
}
