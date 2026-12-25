import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'app_database.dart';

/// What the database file looks like, read without changing it.
enum DatabaseFault {
  /// A newer LecCheck wrote it ([NewerDatabase]).
  newer,

  /// SQLite says the file is damaged, or isn't a database.
  damaged,

  /// Neither: the file itself looks fine, or couldn't be read (a full disk,
  /// permissions, an upgrade that failed).
  other,
}

/// The database file on this device, for when it doesn't open: finding out
/// why, and moving it out of the way of a new one. Nothing here deletes data.
abstract final class DatabaseFile {
  /// SQLite's journals beside the file. They belong to it: left behind, they
  /// would be replayed into the new database.
  static const _companions = ['-wal', '-shm', '-journal'];

  /// SQLITE_CORRUPT and SQLITE_NOTADB.
  static const _damageCodes = {11, 26};

  /// Where damaged files go, in the app-support folder.
  static const keptFolder = 'damaged';

  static Future<File> locate() async => File(
    '${(await getApplicationSupportDirectory()).path}'
    '${Platform.pathSeparator}${AppDatabase.fileName}',
  );

  /// Why the database (by default the app's own) didn't open. Used only
  /// after opening failed: the error that reaches the app from drift's
  /// isolate doesn't keep its type.
  static Future<DatabaseFault> diagnose({File? file}) async {
    try {
      file ??= await locate();
      if (!await file.exists()) return DatabaseFault.other;
      final path = file.path;
      return await Isolate.run(() => _diagnose(path));
    } on Object catch (e) {
      debugPrint('Database file not checked: $e');
      return DatabaseFault.other;
    }
  }

  static DatabaseFault _diagnose(String path) {
    Database? db;
    try {
      db = sqlite3.open(path, mode: OpenMode.readOnly);
      if (db.userVersion > AppDatabase.currentVersion) {
        return DatabaseFault.newer;
      }
      final result = db.select('PRAGMA quick_check(1)');
      return result.first.values.first == 'ok'
          ? DatabaseFault.other
          : DatabaseFault.damaged;
    } on SqliteException catch (e) {
      return _damageCodes.contains(e.resultCode)
          ? DatabaseFault.damaged
          : DatabaseFault.other;
    } finally {
      db?.close();
    }
  }

  /// Moves the closed database [file] and its journals to [keptFolder], so
  /// the next open makes a new one. Returns where it is now; null when there
  /// was no file. Throws, with everything back in place, if it can't.
  static Future<File?> setAside({File? file, DateTime? now}) async {
    file ??= await locate();
    if (!await file.exists()) return null;
    final sep = Platform.pathSeparator;
    final folder = Directory('${file.parent.path}$sep$keptFolder');
    await folder.create(recursive: true);
    final kept = '${folder.path}$sep${_name(now ?? DateTime.now(), folder)}';
    final moved = <(String, String)>[];
    try {
      // The journals first: a database without its journal can still be put
      // back, but a new database must never find an old journal.
      for (final suffix in [..._companions, '']) {
        final from = '${file.path}$suffix';
        if (!await File(from).exists()) continue;
        await _move(from, '$kept$suffix');
        moved.add((from, '$kept$suffix'));
      }
    } on FileSystemException {
      for (final (from, to) in moved.reversed) {
        await File(to).rename(from);
      }
      rethrow;
    }
    return File(kept);
  }

  /// Windows refuses to move a file that's still open, and drift's isolate
  /// lets go of it a moment after the database is closed.
  static Future<void> _move(String from, String to) async {
    for (var attempt = 0; ; attempt++) {
      try {
        await File(from).rename(to);
        return;
      } on FileSystemException {
        if (attempt == 10) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  }

  /// `leccheck-20270120T093000.sqlite`, with a number if that's taken.
  static String _name(DateTime t, Directory folder) {
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${t.year}${two(t.month)}${two(t.day)}'
        'T${two(t.hour)}${two(t.minute)}${two(t.second)}';
    var name = 'leccheck-$stamp.sqlite';
    for (
      var i = 2;
      File('${folder.path}${Platform.pathSeparator}$name').existsSync();
      i++
    ) {
      name = 'leccheck-$stamp-$i.sqlite';
    }
    return name;
  }
}
