import 'package:drift/drift.dart';

/// Columns shared by every table that syncs between devices.
///
/// Rows are never hard-deleted: [deleted] is a tombstone so the deletion can
/// sync. Dates are `yyyy-MM-dd` text, times are minutes after midnight, enums
/// are stable keys (see `domain/schedule_types.dart`).
mixin SyncedRow on Table {
  /// UUIDv7, or a deterministic id for session overrides.
  TextColumn get id => text()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// Local wall-clock ms of the last change. Diagnostics only; sync ordering
  /// uses hybrid logical clocks in the outbox.
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SemesterRow')
class Semesters extends Table with SyncedRow {
  TextColumn get name => text()();
  TextColumn get startDate => text()();
  TextColumn get endDate => text()();
  IntColumn get weekStart => integer().withDefault(const Constant(7))();

  /// Bit (weekday - 1) set for every visible ISO weekday.
  IntColumn get visibleDays => integer().withDefault(const Constant(0x7F))();
}

@DataClassName('CourseRow')
@TableIndex(name: 'courses_semester', columns: {#semesterId})
class Courses extends Table with SyncedRow {
  TextColumn get semesterId => text()();
  TextColumn get name => text()();
  TextColumn get code => text().withDefault(const Constant(''))();
  TextColumn get lecturer => text().withDefault(const Constant(''))();
  TextColumn get colorKey => text().withDefault(const Constant('ocean'))();
  TextColumn get website => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();

  /// JSON list of `{title, url}`.
  TextColumn get links => text().withDefault(const Constant('[]'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Optional, for the week grid when [name] doesn't fit (schema v3). Last,
  /// so new and upgraded databases have the same column order.
  TextColumn get shortName => text().withDefault(const Constant(''))();

  /// JSON list of `{name, role, email}` (schema v5). [lecturer] holds the
  /// lecturers' names from it, for lists and older app versions.
  TextColumn get contacts => text().withDefault(const Constant('[]'))();

  /// Panopto folders with this course's recordings (schema v6): `''` = not
  /// chosen yet (found by the course number), or a JSON list of
  /// `{id, name}` (`[]` = none). Only [ScheduleRepository.setPanoptoFolders]
  /// changes it: course edits leave it alone.
  TextColumn get panoptoFolders => text().withDefault(const Constant(''))();
}

@DataClassName('MeetingRow')
@TableIndex(name: 'meetings_course', columns: {#courseId})
class Meetings extends Table with SyncedRow {
  TextColumn get courseId => text()();
  TextColumn get type => text().withDefault(const Constant('lecture'))();
  TextColumn get kind => text().withDefault(const Constant('weekly'))();
  IntColumn get weekday => integer().nullable()();
  TextColumn get date => text().nullable()();
  IntColumn get startMin => integer()();
  IntColumn get endMin => integer()();
  TextColumn get location => text().withDefault(const Constant(''))();
  IntColumn get intervalWeeks => integer().withDefault(const Constant(1))();
  TextColumn get validFrom => text().nullable()();
  TextColumn get validUntil => text().nullable()();
  TextColumn get links => text().withDefault(const Constant('[]'))();

  /// The Panopto group whose recordings are this meeting's, e.g. `ו`, when
  /// several groups are recorded at its time (schema v6); `''` = not asked.
  /// Only [ScheduleRepository.setPanoptoGroup] changes it.
  TextColumn get panoptoGroup => text().withDefault(const Constant(''))();

  /// Never recorded: Panopto isn't searched for its classes (schema v8).
  BoolColumn get notRecorded => boolean().withDefault(const Constant(false))();
}

/// Per-session state, id = `{meetingId}_{yyyymmdd}` of the original date.
@DataClassName('SessionOverrideRow')
@TableIndex(name: 'overrides_meeting', columns: {#meetingId})
class SessionOverrides extends Table with SyncedRow {
  TextColumn get meetingId => text()();
  TextColumn get originalDate => text()();
  TextColumn get status => text().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get recordingUrl => text().nullable()();
  TextColumn get movedDate => text().nullable()();
  IntColumn get movedStartMin => integer().nullable()();
  IntColumn get movedEndMin => integer().nullable()();
  TextColumn get movedLocation => text().nullable()();

  /// Left out of attendance: percentages, streaks and requirements (schema
  /// v4), whatever its status.
  BoolColumn get excluded => boolean().withDefault(const Constant(false))();

  /// A recording link found in Panopto (schema v6). [recordingUrl] is the
  /// user's own and wins: the session shows [recordingFound] only while
  /// [recordingUrl] is null (`''` = the user removed the link). Separate
  /// columns, so a found link never overwrites a pasted one in sync, even
  /// when the paste reaches the server later.
  TextColumn get recordingFound => text().nullable()();

  /// What the class was about, one line ("Chapter 3"; schema v7).
  TextColumn get subject => text().withDefault(const Constant(''))();
}

@DataClassName('NoClassRangeRow')
@TableIndex(name: 'noclass_semester', columns: {#semesterId})
class NoClassRanges extends Table with SyncedRow {
  TextColumn get semesterId => text()();
  TextColumn get startDate => text()();
  TextColumn get endDate => text()();
  TextColumn get label => text().withDefault(const Constant(''))();
}

@DataClassName('RequirementRow')
@TableIndex(name: 'requirements_course', columns: {#courseId})
class Requirements extends Table with SyncedRow {
  TextColumn get courseId => text()();

  /// Session type key, or null for "all types".
  TextColumn get type => text().nullable()();
  IntColumn get minPercent => integer()();
  BoolColumn get recordingsCount =>
      boolean().withDefault(const Constant(false))();
}

/// Single row (id `me`) of settings that follow the account.
@DataClassName('UserSettingsRow')
class UserSettings extends Table with SyncedRow {
  /// Null = follow the device's 24-hour setting.
  BoolColumn get use24h => boolean().nullable()();
  BoolColumn get meetingNumbers =>
      boolean().withDefault(const Constant(true))();
}

/// Local changes waiting to be pushed (only written while sync is enabled).
@DataClassName('OutboxEntry')
class Outbox extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get tbl => text()();
  TextColumn get rowId => text()();

  /// JSON object with only the changed fields.
  TextColumn get patch => text()();
  TextColumn get hlc => text()();

  /// The server only fills fields it doesn't have yet (data joining an
  /// account, merged backups), so this can't overwrite newer edits.
  BoolColumn get ifAbsent => boolean().withDefault(const Constant(false))();

  /// Why the server refused this change. Kept (not pushed) until retried, so
  /// the edit is never silently dropped.
  TextColumn get rejected => text().nullable()();
}

@DataClassName('SyncMetaEntry')
class SyncMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
