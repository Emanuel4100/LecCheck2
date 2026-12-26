import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/backup/snapshot_service.dart';
import '../core/db/app_database.dart';
import '../core/db/database_file.dart';
import '../core/db/schedule_repository.dart';
import '../core/db/upgrade_copy.dart';
import 'providers.dart';

/// Everything a damaged database still gives: its rows, and the changes that
/// haven't synced.
class ReadableData {
  const ReadableData(this.tables, this.outbox);

  final Map<String, List<Map<String, Object?>>> tables;
  final List<OutboxEntry> outbox;
}

/// Gets LecCheck going again when its database doesn't open
/// ([DatabaseCheck.damaged], [DatabaseCheck.failed]). The state is whether
/// it's working on it: the router stays on the recovery page meanwhile.
///
/// The old file is always moved aside, never deleted
/// ([DatabaseFile.setAside]).
class DataRecovery extends Notifier<bool> {
  @override
  bool build() => false;

  /// Opens the same file again (e.g. after freeing space).
  Future<void> tryAgain() => _working(_reopen);

  /// What can still be read, if that's *everything*: damage often misses the
  /// data itself. Null otherwise, so a repair never quietly drops rows.
  Future<ReadableData?> readable() async {
    try {
      final db = ref.read(databaseProvider);
      final tables = await ref
          .read(repositoryProvider)
          .exportRows(includeDeleted: true);
      if (tables.values.every((rows) => rows.isEmpty)) return null;
      return ReadableData(tables, await db.select(db.outbox).get());
    } on Object catch (e) {
      debugPrint('Damaged database not readable: $e');
      return null;
    }
  }

  /// The data from before an update that couldn't change the database: the
  /// file itself, which a failed upgrade leaves as it was, or else the copy
  /// made before the upgrade, unless an automatic backup is newer. Goes back
  /// with [repair]. Null when there's neither.
  Future<ReadableData?> beforeUpdate() async {
    final file = await DatabaseFile.locate();
    final db = ref.read(databaseProvider);
    final current = await _readOld(file, db);
    if (current != null) return current;
    try {
      final copy = UpgradeCopies.list(file.parent).firstOrNull;
      if (copy == null) return null;
      final backups = await ref.read(snapshotServiceProvider).list();
      if (backups.isNotEmpty && !copy.takenAt.isAfter(backups.first.takenAt)) {
        return null;
      }
      return await _readOld(copy.file, db);
    } on Object catch (e) {
      debugPrint('Copies from before updates not read: $e');
      return null;
    }
  }

  static Future<ReadableData?> _readOld(File file, AppDatabase db) async {
    try {
      if (!await file.exists()) return null;
      final tables = await _readOldRows(file.path, OldRows.shapes(db));
      if (tables == null) return null;
      final outbox = tables.remove(db.outbox.actualTableName) ?? const [];
      if (tables.values.every((rows) => rows.isEmpty)) return null;
      return ReadableData(tables, [
        for (final row in outbox)
          // Columns the first schema didn't have.
          OutboxEntry.fromJson({'ifAbsent': false, 'rejected': null, ...row}),
      ]);
    } on Object catch (e) {
      debugPrint('Data from before the update not readable: $e');
      return null;
    }
  }

  // On its own, so the isolate gets only the path and the shapes.
  static Future<Map<String, List<Map<String, Object?>>>?> _readOldRows(
    String path,
    Map<String, RowShape> shapes,
  ) => Isolate.run(() => OldRows.read(path, shapes));

  /// Writes [data] into a new database. Nothing in it is lost.
  Future<void> repair(ReadableData data) => _working(() async {
    await _startNew();
    await _fill(data.tables);
    final db = ref.read(databaseProvider);
    await db.batch(
      (b) => b.insertAll(db.outbox, [
        for (final e in data.outbox)
          e.toCompanion(false).copyWith(seq: const Value.absent()),
      ]),
    );
  });

  /// A new database with [snapshot]'s data, or an empty one without it.
  Future<void> startFrom(Snapshot? snapshot) => _working(() async {
    // Read first: a backup that can't be read changes nothing.
    final backup = snapshot == null
        ? null
        : await SnapshotService.read(snapshot);
    await _startNew();
    if (backup != null) await _fill(backup.tables);
  });

  /// Puts [snapshot]'s data in the empty database that's open (Welcome).
  Future<void> fillFrom(Snapshot snapshot) => _working(
    () async => _fill((await SnapshotService.read(snapshot)).tables),
  );

  /// Unlike Settings' Restore, this only adds what's missing, here and in
  /// the account ([ImportMode.merge]): after damage, the account's copy is
  /// newer than the backup, and must win.
  Future<void> _fill(Map<String, List<Map<String, Object?>>> tables) async {
    final repo = ref.read(repositoryProvider);
    await repo.importRows(tables);
    if ((await repo.semesters()).isEmpty) return;
    // Until the screens have it too, or Welcome would flash by.
    for (var i = 0; i < 40; i++) {
      if (ref.read(semestersProvider).value?.isNotEmpty ?? false) return;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  Future<void> _startNew() async {
    await ref.read(databaseProvider).closeAndRelease();
    final File? kept;
    try {
      kept = await DatabaseFile.setAside();
    } on Object {
      // The old file is still in place: opened again, or the page couldn't
      // read it any more and would offer an older backup, not the repair.
      await _reopen();
      rethrow;
    }
    debugPrint('Database moved to ${kept?.path}; making a new one');
    await _reopen();
    final check = await ref.read(databaseCheckProvider.future);
    if (check != DatabaseCheck.ok) {
      throw StateError('The new database did not open: $check');
    }
  }

  Future<void> _reopen() async {
    // Closed before a new one opens: they'd share drift's isolate, which
    // remembers that opening failed.
    await ref.read(databaseProvider).closeAndRelease();
    ref.invalidate(databaseProvider);
    await ref.read(databaseCheckProvider.future);
  }

  Future<void> _working(Future<void> Function() task) async {
    if (state) return;
    state = true;
    try {
      await task();
    } finally {
      state = false;
    }
  }
}

final dataRecoveryProvider = NotifierProvider<DataRecovery, bool>(
  DataRecovery.new,
);
