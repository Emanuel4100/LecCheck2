import 'dart:async';
import 'dart:ui' show IsolateNameServer;

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'app_database.steps.dart';
import 'tables.dart';
import 'upgrade_copy.dart';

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
  static const currentVersion = 8;

  @override
  int get schemaVersion => currentVersion;

  /// The file's name in the app-support folder (drift_flutter adds
  /// `.sqlite` to the name given in [_open]).
  static const fileName = '$_name.sqlite';
  static const _name = 'leccheck';

  /// Runs on drift's background isolate. `shareAcrossIsolates` lets
  /// notification-action and home-widget callbacks (separate isolates) write
  /// to the same database with working stream updates.
  static QueryExecutor _open() => driftDatabase(
    name: _name,
    native: const DriftNativeOptions(
      shareAcrossIsolates: true,
      databaseDirectory: getApplicationSupportDirectory,
      setup: UpgradeCopies.beforeOpen,
    ),
  );

  Future<void>? _closing;

  /// Closes once: a second call (the provider's, after [closeAndRelease])
  /// waits for the first.
  @override
  Future<void> close() => _closing ??= super.close();

  /// Closes the database, and waits (up to 3 s) until drift's shared isolate
  /// let go of the file. Right after a plain [close] it still runs, and a
  /// database opened then would join it, with its open file and its memory
  /// of a failed opening. It goes on running if another isolate (a
  /// notification's button) is using the database too.
  ///
  /// [close] alone can wait forever: it waits for every stream's listener to
  /// hear about it, and Riverpod pauses the streams nobody watches.
  Future<void> closeAndRelease() async {
    unawaited(close());
    await executor.close();
    // drift_flutter's name for the isolate (its `portName`).
    const port = 'drift-db/$_name';
    for (var i = 0; i < 60; i++) {
      if (IsolateNameServer.lookupPortByName(port) == null) return;
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  /// Each step uses the schema as it was at that version
  /// (`app_database.steps.dart`, from `dart run drift_dev make-migrations`),
  /// and test/drift checks every upgrade path against the saved schemas.
  /// A file from a newer LecCheck is refused before any step runs
  /// ([NewerDatabase]): drift then leaves its version as it was.
  ///
  /// All steps or none: drift saves the version after each one, so a later
  /// step failing would leave a file between two versions.
  /// [UpgradeCopies.beforeOpen] copied the file before this.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from > to) throw NewerDatabase(from, to);
      await transaction(() => _upgrade(m, from, to));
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
    from7To8: (m, schema) async {
      await m.addColumn(schema.meetings, schema.meetings.notRecorded);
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
