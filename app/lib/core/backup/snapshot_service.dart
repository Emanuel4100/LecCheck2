import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import '../db/schedule_repository.dart';
import 'backup_service.dart';

/// Why a snapshot was taken. The key is part of the file name.
enum SnapshotReason {
  daily('daily'),
  beforeImport('import'),
  beforeRestore('restore'),
  beforeSignOut('signout'),
  beforeAccountSwitch('switch'),
  beforeSignIn('signin');

  const SnapshotReason(this.key);
  final String key;

  static SnapshotReason? fromKey(String key) =>
      values.where((r) => r.key == key).firstOrNull;
}

class Snapshot {
  const Snapshot(this.file, this.takenAt, this.reason);

  final File file;
  final DateTime takenAt;
  final SnapshotReason reason;
}

/// Automatic local backups: a daily one, and one before anything that
/// replaces or removes data (imports, restores, signing out with "remove",
/// switching accounts). Each is a v3 backup with deleted rows included, so a
/// restore brings back exactly that state. Files are gzipped (about a tenth
/// of the size), which keeps the folder well inside Android's 25 MB backup
/// allowance per app as the years of data grow.
///
/// Kept: the last [keepDaily] daily snapshots, one per week for
/// [keepWeekly] weeks before that, and the last [keepEvents] others.
class SnapshotService {
  SnapshotService(this.repo, this._directory);

  final ScheduleRepository repo;
  final Future<Directory> Function() _directory;

  /// Snapshots are taken (and pruned) one at a time: the daily one is
  /// asked for at startup and again on resume, which on Linux comes a
  /// moment later, and two at once wrote the same file.
  Future<void> _queue = Future.value();

  Future<T> _serial<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  static const keepDaily = 7;
  static const keepWeekly = 4;
  static const keepEvents = 10;

  static final _name = RegExp(r'^snapshot-(\d{8}T\d{6})-([a-z]+)\.json\.gz$');

  /// Saves the current data. Returns null when there's nothing to save.
  Future<Snapshot?> take(SnapshotReason reason, {DateTime? now}) =>
      _serial(() => _take(reason, now: now));

  Future<Snapshot?> _take(SnapshotReason reason, {DateTime? now}) async {
    final tables = await repo.exportRows(includeDeleted: true);
    if (tables.values.every((rows) => rows.isEmpty)) return null;
    final at = now ?? DateTime.now();
    final dir = await _directory();
    await dir.create(recursive: true);
    final file = File(
      '${dir.path}/snapshot-${_stamp(at)}-${reason.key}.json.gz',
    );
    // Encoded and compressed on another isolate: years of data take long
    // enough to drop frames, and the daily one comes right after startup.
    final bytes = await Isolate.run(
      () => _encode(BackupService.document(tables)),
    );
    // Write then rename, so a crash never leaves a half-written snapshot.
    // (Unique, in case another process writes one in the same second.)
    final partial = File(
      '${file.path}.${DateTime.now().microsecondsSinceEpoch}.part',
    );
    await partial.writeAsBytes(bytes, flush: true);
    await partial.rename(file.path);
    await _prune();
    return Snapshot(file, at, reason);
  }

  /// Takes the daily snapshot unless today's exists.
  Future<void> takeDailyIfDue({DateTime? now}) => _serial(() async {
    final at = now ?? DateTime.now();
    final today = _stamp(at).substring(0, 8);
    final taken = (await list()).any(
      (s) =>
          s.reason == SnapshotReason.daily &&
          _stamp(s.takenAt).startsWith(today),
    );
    if (!taken) await _take(SnapshotReason.daily, now: at);
  });

  /// Newest first.
  Future<List<Snapshot>> list() async {
    final dir = await _directory();
    if (!await dir.exists()) return const [];
    final snapshots = <Snapshot>[];
    await for (final entry in dir.list()) {
      if (entry is! File) continue;
      final match = _name.firstMatch(entry.uri.pathSegments.last);
      final reason = SnapshotReason.fromKey(match?.group(2) ?? '');
      final at = match == null ? null : _parseStamp(match.group(1)!);
      if (reason == null || at == null) continue;
      snapshots.add(Snapshot(entry, at, reason));
    }
    return snapshots..sort((a, b) => b.takenAt.compareTo(a.takenAt));
  }

  /// The data in [snapshot]. Throws if the file can't be read.
  static Future<ParsedBackup> read(Snapshot snapshot) async =>
      BackupService.parse(
        utf8.decode(gzip.decode(await snapshot.file.readAsBytes())),
      );

  /// Makes the data what it was in [snapshot], after saving the current
  /// state as a snapshot of its own (so the restore can be undone).
  Future<void> restore(Snapshot snapshot) async {
    final backup = await read(snapshot);
    await _serial(() => _take(SnapshotReason.beforeRestore));
    await repo.restoreAll(backup.tables);
  }

  Future<void> _prune() async {
    final all = await list();
    final daily = [
      for (final s in all)
        if (s.reason == SnapshotReason.daily) s,
    ];
    final keep = <Snapshot>{...daily.take(keepDaily)};
    final weeks = <DateTime>{};
    for (final s in daily.skip(keepDaily)) {
      final day = DateTime(s.takenAt.year, s.takenAt.month, s.takenAt.day);
      final week = day.subtract(Duration(days: day.weekday - 1));
      if (weeks.length < keepWeekly && weeks.add(week)) keep.add(s);
    }
    keep.addAll(
      all.where((s) => s.reason != SnapshotReason.daily).take(keepEvents),
    );
    for (final s in all) {
      if (keep.contains(s)) continue;
      try {
        await s.file.delete();
      } on FileSystemException {
        // Already gone.
      }
    }
  }

  /// A snapshot file's bytes: compact JSON (it's only read back by the
  /// app), gzipped. Static, so the isolate gets only the data.
  static List<int> _encode(Map<String, Object?> document) =>
      gzip.encode(utf8.encode(jsonEncode(document)));

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _stamp(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}${_two(t.month)}${_two(t.day)}'
      'T${_two(t.hour)}${_two(t.minute)}${_two(t.second)}';

  static DateTime? _parseStamp(String s) => DateTime.tryParse(s);
}
