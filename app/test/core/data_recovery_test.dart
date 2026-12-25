// A database that doesn't open, and getting the data back: through the app's
// own way of opening it (drift's shared isolate), on throwaway folders.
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
}
