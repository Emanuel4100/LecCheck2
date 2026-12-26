import 'dart:io';

import 'package:drift/drift.dart' show DriftSqlType;
import 'package:flutter/foundation.dart';
import 'package:sqlite3/common.dart' show CommonDatabase;
import 'package:sqlite3/sqlite3.dart';

import 'app_database.dart';

/// A copy of the database from just before a LecCheck changed its schema.
class UpgradeCopy {
  const UpgradeCopy(this.file, this.version, this.takenAt);

  final File file;

  /// The schema version of the data in it.
  final int version;
  final DateTime takenAt;
}

/// Copies the database before every schema upgrade, and reads data that's
/// still at an older schema. No good copy, no upgrade.
abstract final class UpgradeCopies {
  /// Where the copies go, beside the database.
  static const folder = 'before-update';

  /// The newest copies kept.
  static const keep = 2;

  static final _name = RegExp(
    r'^leccheck-v(\d+)-(\d{8}T\d{6})(?:-\d+)?\.sqlite$',
  );

  /// Drift's `setup`: runs on whichever isolate opens the file (the app, a
  /// notification's button, the widget), before drift reads its version.
  /// Throwing here leaves the file as it was, and the database doesn't open.
  static void beforeOpen(CommonDatabase db) {
    final from = db.userVersion;
    // 0: a new file.
    if (from == 0 || from >= AppDatabase.currentVersion) return;
    final path = db
        .select('PRAGMA database_list')
        .firstWhere((r) => r['name'] == 'main')['file'];
    if (path is! String || path.isEmpty) return;
    _take(db, from, File(path).parent, DateTime.now());
  }

  static void _take(
    CommonDatabase db,
    int from,
    Directory support,
    DateTime now,
  ) {
    final dir = Directory(_join(support.path, folder))
      ..createSync(recursive: true);
    for (final old in dir.listSync().whereType<File>()) {
      // Left by a LecCheck that was stopped while copying.
      if (old.path.endsWith('.part')) old.deleteSync();
    }
    final part = File(_join(dir.path, 'copy.part'));
    try {
      // Everything in the database, journal included, read row by row: it
      // fails when a row can't be read.
      db.execute('VACUUM INTO ?', [part.path]);
      _verify(part, from);
      final raf = part.openSync(mode: FileMode.append);
      try {
        raf.flushSync();
      } finally {
        raf.closeSync();
      }
      final newest = list(support).firstOrNull;
      // An upgrade that failed is tried again at every start: its data hasn't
      // changed, and more copies of it would push out the older one.
      if (newest != null &&
          listEquals(newest.file.readAsBytesSync(), part.readAsBytesSync())) {
        return;
      }
      part.renameSync(_freeName(dir, from, now));
    } finally {
      if (part.existsSync()) part.deleteSync();
    }
    for (final old in list(support).skip(keep)) {
      try {
        old.file.deleteSync();
      } on FileSystemException {
        // Next time.
      }
    }
  }

  static void _verify(File copy, int version) {
    final db = sqlite3.open(copy.path, mode: OpenMode.readOnly);
    try {
      final result = db.select('PRAGMA quick_check(1)').first.values.first;
      if (result != 'ok' || db.userVersion != version) {
        throw StateError('The copy before the update is not good: $result');
      }
    } finally {
      db.close();
    }
  }

  /// The copies in [support], newest first.
  static List<UpgradeCopy> list(Directory support) {
    final dir = Directory(_join(support.path, folder));
    if (!dir.existsSync()) return const [];
    final copies = <UpgradeCopy>[];
    for (final file in dir.listSync().whereType<File>()) {
      final match = _name.firstMatch(file.uri.pathSegments.last);
      final at = DateTime.tryParse(match?.group(2) ?? '');
      if (match == null || at == null) continue;
      copies.add(UpgradeCopy(file, int.parse(match.group(1)!), at));
    }
    // By name within one second ("-2" is newer).
    return copies..sort((a, b) {
      final byTime = b.takenAt.compareTo(a.takenAt);
      return byTime != 0 ? byTime : b.file.path.length - a.file.path.length;
    });
  }

  static String _freeName(Directory dir, int version, DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    final base =
        'leccheck-v$version-${t.year}${two(t.month)}${two(t.day)}'
        'T${two(t.hour)}${two(t.minute)}${two(t.second)}';
    var path = _join(dir.path, '$base.sqlite');
    for (var i = 2; File(path).existsSync(); i++) {
      path = _join(dir.path, '$base-$i.sqlite');
    }
    return path;
  }

  static String _join(String a, String b) => '$a${Platform.pathSeparator}$b';
}

/// The columns [OldRows.read] needs of one table: SQL name to JSON key, and
/// whether it's a yes/no.
typedef RowShape = Map<String, ({String key, bool isBool})>;

/// Rows of a database at an older schema, as the app's JSON, without
/// upgrading the file.
abstract final class OldRows {
  /// The shape of every synced table and the outbox. Plain data, so it can
  /// go to another isolate.
  static Map<String, RowShape> shapes(AppDatabase db) => {
    for (final table in [...db.syncedTables.values, db.outbox])
      table.actualTableName: {
        for (final c in table.$columns)
          c.name: (key: _camel(c.name), isBool: c.type == DriftSqlType.bool),
      },
  };

  /// Every row of the file at [path] by table; null unless it's at an older
  /// schema with some data in it. Throws when a row can't be read.
  static Map<String, List<Map<String, Object?>>>? read(
    String path,
    Map<String, RowShape> shapes,
  ) {
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      final version = db.userVersion;
      if (version == 0 || version >= AppDatabase.currentVersion) return null;
      final existing = {
        for (final r in db.select(
          "SELECT name FROM sqlite_master WHERE type = 'table'",
        ))
          r['name'],
      };
      return {
        for (final MapEntry(key: table, value: shape) in shapes.entries)
          // A table a later schema adds isn't there yet.
          if (existing.contains(table))
            table: [
              for (final row in db.select('SELECT * FROM "$table"'))
                {
                  for (final MapEntry(key: name, :value) in row.entries)
                    if (shape[name] case final column?)
                      column.key: column.isBool && value != null
                          ? value != 0
                          : value,
                },
            ],
      };
    } finally {
      db.close();
    }
  }

  static String _camel(String sql) => sql.replaceAllMapped(
    RegExp('_([a-z0-9])'),
    (m) => m.group(1)!.toUpperCase(),
  );
}
