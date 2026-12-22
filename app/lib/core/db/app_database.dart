import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'app_database.steps.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The database file was last written by a newer LecCheck (an older build
/// installed over a newer one: a downgraded APK, an older Flatpak, the
/// Windows setup of an older version). Opening it stops here, before
/// anything is written: the file keeps its data and its version, so the
/// newer LecCheck opens it as it left it.
class NewerDatabase implements Exception {
  const NewerDatabase(this.version, this.supported);

  /// The file's schema version.
  final int version;

  /// The newest schema this LecCheck knows.
  final int supported;

  @override
  String toString() =>
      'NewerDatabase: the data is at schema v$version, this LecCheck knows '
      'up to v$supported';
}

@DriftDatabase(
  tables: [
    Semesters,
    Courses,
    Meetings,
    SessionOverrides,
    NoClassRanges,
    Requirements,
    UserSettings,
    Outbox,
    SyncMeta,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _open());

  /// The newest schema this LecCheck knows.
  static const currentVersion = 7;

  @override
  int get schemaVersion => currentVersion;

  /// The file's name in the app-support folder (drift_flutter adds
  /// `.sqlite` to the name given in [_open]).
  static const fileName = 'leccheck.sqlite';

  /// Runs on drift's background isolate. `shareAcrossIsolates` lets
  /// notification-action and home-widget callbacks (separate isolates) write
  /// to the same database with working stream updates.
  static QueryExecutor _open() => driftDatabase(
    name: 'leccheck',
    native: const DriftNativeOptions(
      shareAcrossIsolates: true,
      databaseDirectory: getApplicationSupportDirectory,
    ),
  );

  /// The schema version stored in the database file at [path] (by default
  /// the app's own), read through a read-only connection on another
  /// isolate; null when there's no file or it can't be read. Used only
  /// after opening failed, to tell a [NewerDatabase] from other failures:
  /// the error that reaches the app from drift's isolate doesn't keep its
  /// type.
  static Future<int?> storedVersion({String? path}) async {
    try {
      path ??=
          '${(await getApplicationSupportDirectory()).path}'
          '${Platform.pathSeparator}$fileName';
      if (!await File(path).exists()) return null;
      final file = path;
      return await Isolate.run(() {
        final db = sqlite3.open(file, mode: OpenMode.readOnly);
        try {
          return db.userVersion;
        } finally {
          db.close();
        }
      });
    } on Object {
      return null;
    }
  }

  /// Each step uses the schema as it was at that version
  /// (`app_database.steps.dart`, from `dart run drift_dev make-migrations`),
  /// and test/drift checks every upgrade path against the saved schemas.
  /// A file from a newer LecCheck is refused before any step runs
  /// ([NewerDatabase]): drift then leaves its version as it was.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from > to) throw NewerDatabase(from, to);
      await _upgrade(m, from, to);
    },
  );

  static final OnUpgrade _upgrade = stepByStep(
    from1To2: (m, schema) async {
      await m.addColumn(schema.outbox, schema.outbox.ifAbsent);
      await m.addColumn(schema.outbox, schema.outbox.rejected);
    },
    from2To3: (m, schema) async {
      await m.addColumn(schema.courses, schema.courses.shortName);
    },
    from3To4: (m, schema) async {
      await m.addColumn(
        schema.sessionOverrides,
        schema.sessionOverrides.excluded,
      );
    },
    from4To5: (m, schema) async {
      await m.addColumn(schema.courses, schema.courses.contacts);
    },
    from5To6: (m, schema) async {
      await m.addColumn(schema.courses, schema.courses.panoptoFolders);
      await m.addColumn(schema.meetings, schema.meetings.panoptoGroup);
      await m.addColumn(
        schema.sessionOverrides,
        schema.sessionOverrides.recordingFound,
      );
    },
    from6To7: (m, schema) async {
      await m.addColumn(
        schema.sessionOverrides,
        schema.sessionOverrides.subject,
      );
    },
  );

  /// Every synced table, keyed by its SQL name (the `tbl` used in the outbox
  /// and the sync protocol).
  Map<String, TableInfo<Table, Object?>> get syncedTables => {
    semesters.actualTableName: semesters,
    courses.actualTableName: courses,
    meetings.actualTableName: meetings,
    sessionOverrides.actualTableName: sessionOverrides,
    noClassRanges.actualTableName: noClassRanges,
    requirements.actualTableName: requirements,
    userSettings.actualTableName: userSettings,
  };
}
