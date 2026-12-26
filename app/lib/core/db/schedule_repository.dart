import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:uuid/uuid.dart';

import '../../domain/holidays/jewish_holidays.dart';
import '../../domain/local_date.dart';
import '../../domain/occurrence.dart';
import '../../domain/occurrence_engine.dart';
import '../../domain/recording_match.dart';
import '../../domain/schedule_types.dart';
import '../../domain/semester_calendar.dart';
import '../../domain/semester_data.dart';
import '../dev/dev_log.dart';
import 'app_database.dart';
import 'backup_changes.dart';
import 'mappers.dart';
import 'tables.dart';

/// Receives every local change so it can be synced. Installed by the sync
/// engine while signed in; called inside the write transaction.
abstract interface class ChangeRecorder {
  /// [ifAbsent]: the server only takes fields it doesn't have yet, so an old
  /// copy (a backup, data joining an account) never overwrites newer edits.
  Future<void> record(
    String table,
    String rowId,
    Map<String, Object?> patch, {
    bool ifAbsent = false,
  });
}

/// How a backup is imported.
enum ImportMode {
  /// Only adds rows this device doesn't have; nothing existing changes.
  merge,

  /// Rows in the backup replace the ones here (and on synced devices).
  replace,
}

/// What a course editor loaded, so saving only writes what the user changed
/// and can't revert edits that synced in while the editor was open.
class CourseBase {
  const CourseBase({
    required this.course,
    required this.meetings,
    required this.requirements,
  });

  final CourseInfo course;
  final List<MeetingRule> meetings;
  final List<AttendanceRequirement> requirements;
}

/// A weekly meeting's sessions moving to another weekday (the course editor
/// changed its day), so their marks, notes and moves stay with them.
/// Sessions are keyed by their original date, so without this they would
/// be left behind on the old day, out of sight.
class HistoryMove {
  const HistoryMove({
    required this.fromMeetingId,
    required this.toMeetingId,
    required this.toWeekday,
    required this.weekStart,
    this.from,
  });

  final String fromMeetingId;

  /// The same meeting ("all weeks"), or the one that continues it ("from
  /// this week on").
  final String toMeetingId;

  /// ISO weekday each session moves to, within its own week.
  final int toWeekday;

  /// The semester's first day of the week.
  final int weekStart;

  /// Only sessions from this date on (null: all of them).
  final LocalDate? from;
}

/// The sessions of every semester that runs between two dates, merged:
/// what reminders and the home-screen widget work from, whichever semester
/// the app happens to show.
class ScheduleWindow {
  const ScheduleWindow({
    required this.index,
    required this.courses,
    required this.meetings,
    required this.semesters,
  });

  final OccurrenceIndex index;
  final Map<String, CourseInfo> courses;
  final Map<String, MeetingRule> meetings;

  /// The semesters in the window, newest first.
  final List<SemesterData> semesters;

  /// The semester running on [date], if any.
  SemesterInfo? semesterOn(LocalDate date) => semesters
      .map((d) => d.semester)
      .where((s) => date.isWithin(s.start, s.end))
      .firstOrNull;
}

/// A deleted semester or course that can still be restored.
class DeletedItem {
  const DeletedItem({
    required this.table,
    required this.id,
    required this.name,
    required this.deletedAt,
  });

  /// `semesters` or `courses`.
  final String table;
  final String id;
  final String name;
  final DateTime deletedAt;

  bool get isSemester => table == 'semesters';

  @override
  bool operator ==(Object other) =>
      other is DeletedItem &&
      other.table == table &&
      other.id == id &&
      other.name == name &&
      other.deletedAt == deletedAt;

  @override
  int get hashCode => Object.hash(table, id, name, deletedAt);
}

/// Settings that follow the account.
class UserPrefs {
  const UserPrefs({this.use24h, this.meetingNumbers = true});

  /// Null = follow the device setting.
  final bool? use24h;
  final bool meetingNumbers;

  @override
  bool operator ==(Object other) =>
      other is UserPrefs &&
      other.use24h == use24h &&
      other.meetingNumbers == meetingNumbers;

  @override
  int get hashCode => Object.hash(use24h, meetingNumbers);
}

/// Rows tombstoned by one delete, so the delete can be undone.
class DeletionReceipt {
  DeletionReceipt._();
  final List<(String table, String id)> _rows = [];
  bool get isEmpty => _rows.isEmpty;
}

class _Adapter<D extends DataClass> {
  const _Adapter(
    this.table,
    this.fromJson, {
    this.added = const {},
    this.own = const {},
    this.check,
  });
  final TableInfo<Table, D> table;
  final D Function(Map<String, dynamic> json) fromJson;

  /// Defaults of columns added after the first release. Rows written by
  /// older app versions (synced rows, backups, snapshots) don't have them,
  /// and must still load.
  final Map<String, Object?> added;

  /// Columns only their own setters change (the Panopto ones): the app's
  /// domain types don't carry them, so a course or meeting saved from an
  /// editor leaves them as they are. Backups and snapshots still restore
  /// them.
  final Set<String> own;

  /// Throws if the app couldn't use the row (e.g. a date that doesn't
  /// exist), so files with such rows are refused row by row.
  final void Function(D row)? check;
  String get name => table.actualTableName;

  /// A row from JSON, with [added] columns filled in when missing.
  D parse(Map<String, dynamic> json) => fromJson({...added, ...json});

  /// [parse], and [check]ed.
  D readable(Map<String, dynamic> json) {
    final row = parse(json);
    check?.call(row);
    return row;
  }

  /// Upserts a full row. Lives here so [D] is the real row type even when
  /// the adapter is reached through a `_Adapter<DataClass>` reference.
  Future<void> upsert(GeneratedDatabase db, Map<String, dynamic> json) {
    final row = parse(json) as Insertable<D>;
    // toColumns(false) keeps nulls as real values: a data class used directly
    // treats null as "absent", and the upsert would never clear a column.
    return db
        .into(table)
        .insertOnConflictUpdate(RawValuesInsertable<D>(row.toColumns(false)));
  }
}

/// The only way the app reads and writes schedule data.
///
/// Writes are local and transactional; each changed field is also handed to
/// the [recorder] (when sync is on) as a patch for the outbox.
class ScheduleRepository {
  ScheduleRepository(this.db);

  final AppDatabase db;
  ChangeRecorder? recorder;

  static const _uuid = Uuid();
  static const _settingsId = 'me';

  /// Time-ordered UUIDv7.
  static String newId() => _uuid.v7();

  late final _semesters = _Adapter<SemesterRow>(
    db.semesters,
    SemesterRow.fromJson,
    check: (r) => r.toDomain(),
  );
  late final _courses = _Adapter<CourseRow>(
    db.courses,
    CourseRow.fromJson,
    added: const {'shortName': '', 'contacts': '[]', 'panoptoFolders': ''},
    own: const {'panoptoFolders'},
  );
  late final _meetings = _Adapter<MeetingRow>(
    db.meetings,
    MeetingRow.fromJson,
    added: const {'panoptoGroup': '', 'notRecorded': false},
    own: const {'panoptoGroup'},
  );
  late final _overrides = _Adapter<SessionOverrideRow>(
    db.sessionOverrides,
    SessionOverrideRow.fromJson,
    added: const {'excluded': false, 'subject': ''},
    check: (r) => r.toDomain(),
  );
  late final _noClass = _Adapter<NoClassRangeRow>(
    db.noClassRanges,
    NoClassRangeRow.fromJson,
    check: (r) => r.toDomain(),
  );
  late final _requirements = _Adapter<RequirementRow>(
    db.requirements,
    RequirementRow.fromJson,
  );
  late final _settings = _Adapter<UserSettingsRow>(
    db.userSettings,
    UserSettingsRow.fromJson,
  );

  late final Map<String, _Adapter<DataClass>> _byName = {
    for (final a in <_Adapter<DataClass>>[
      _semesters,
      _courses,
      _meetings,
      _overrides,
      _noClass,
      _requirements,
      _settings,
    ])
      a.name: a,
  };

  // ---------------------------------------------------------------- reads --

  Stream<List<SemesterInfo>> watchSemesters() =>
      (db.select(db.semesters)
            ..where((s) => s.deleted.equals(false))
            ..orderBy([(s) => OrderingTerm.desc(s.startDate)]))
          .watch()
          .map((rows) => _readable(rows, (r) => r.toDomain()));

  Future<List<SemesterInfo>> semesters() => watchSemesters().first;

  /// Re-emits whenever any schedule table changes (once per transaction).
  Stream<SemesterData?> watchSemesterData(String semesterId) => db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          db.semesters,
          db.courses,
          db.meetings,
          db.sessionOverrides,
          db.noClassRanges,
          db.requirements,
        },
      )
      .watch()
      .asyncMap((_) => loadSemesterData(semesterId));

  /// The semester the app shows ([chosenId] if it still exists, otherwise
  /// the most recent), for background work without providers.
  Future<SemesterData?> loadShownSemester(String? chosenId) async {
    final all = await semesters();
    if (all.isEmpty) return null;
    final shown = all.firstWhere(
      (s) => s.id == chosenId,
      orElse: () => all.first,
    );
    return loadSemesterData(shown.id);
  }

  Future<SemesterData?> loadSemesterData(String semesterId) async {
    final semester =
        await (db.select(db.semesters)
              ..where((s) => s.id.equals(semesterId) & s.deleted.equals(false)))
            .getSingleOrNull();
    if (semester == null) return null;
    final info = _readable([semester], (r) => r.toDomain()).firstOrNull;
    if (info == null) return null;

    final courses =
        await (db.select(db.courses)
              ..where(
                (c) =>
                    c.semesterId.equals(semesterId) & c.deleted.equals(false),
              )
              ..orderBy([
                (c) => OrderingTerm.asc(c.sortOrder),
                (c) => OrderingTerm.asc(c.name),
              ]))
            .get();
    final courseIds = [for (final c in courses) c.id];
    final meetings = courseIds.isEmpty
        ? const <MeetingRow>[]
        : await (db.select(db.meetings)..where(
                (m) => m.courseId.isIn(courseIds) & m.deleted.equals(false),
              ))
              .get();
    final meetingIds = [for (final m in meetings) m.id];
    final overrides = meetingIds.isEmpty
        ? const <SessionOverrideRow>[]
        : await (db.select(db.sessionOverrides)..where(
                (o) => o.meetingId.isIn(meetingIds) & o.deleted.equals(false),
              ))
              .get();
    final ranges =
        await (db.select(db.noClassRanges)
              ..where(
                (r) =>
                    r.semesterId.equals(semesterId) & r.deleted.equals(false),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.startDate)]))
            .get();
    final requirements = courseIds.isEmpty
        ? const <RequirementRow>[]
        : await (db.select(db.requirements)..where(
                (r) => r.courseId.isIn(courseIds) & r.deleted.equals(false),
              ))
              .get();

    return SemesterData(
      semester: info,
      courses: _readable(courses, (r) => r.toDomain()),
      meetings: _readable(meetings, (r) => r.toDomain()),
      overrides: _readable(overrides, (r) => r.toDomain()),
      noClassRanges: _readable(ranges, (r) => r.toDomain()),
      requirements: _readable(requirements, (r) => r.toDomain()),
    );
  }

  /// Rows this version couldn't read, already logged.
  static final _unreadable = <String>{};

  /// [rows] mapped with [toDomain], leaving out rows that can't be read (a
  /// date that doesn't exist, from an imported file or another device), so
  /// one bad row can't hide a whole semester. Each is logged once.
  static List<T> _readable<R extends DataClass, T>(
    Iterable<R> rows,
    T Function(R row) toDomain,
  ) {
    final out = <T>[];
    for (final row in rows) {
      try {
        out.add(toDomain(row));
      } on Object catch (e) {
        final json = row.toJson();
        final key = '${row.runtimeType}/${json['id']}';
        if (_unreadable.add(key)) {
          debugPrint('Skipping unreadable $key: $e');
          DevLog.add('Skipping unreadable $key: $e');
        }
      }
    }
    return out;
  }

  /// Every semester running between [from] and [to], loaded and merged.
  Future<ScheduleWindow> loadWindow(LocalDate from, LocalDate to) async {
    final data = <SemesterData>[];
    for (final s in await semesters()) {
      if (s.end.isBefore(from) || s.start.isAfter(to)) continue;
      if (await loadSemesterData(s.id) case final d?) data.add(d);
    }
    // Each semester numbers its own sessions; merged in time order.
    final sessions = [
      for (final d in data)
        ...OccurrenceEngine.expand(
          semester: d.semester,
          meetings: d.meetings,
          overrides: d.overrides,
          noClassRanges: d.noClassRanges,
        ).all,
    ]..sort(OccurrenceEngine.compareChronological);
    return ScheduleWindow(
      index: OccurrenceIndex(sessions),
      courses: {
        for (final d in data)
          for (final c in d.courses) c.id: c,
      },
      meetings: {
        for (final d in data)
          for (final m in d.meetings) m.id: m,
      },
      semesters: data,
    );
  }

  /// Fires whenever schedule data changes (once per transaction), and once
  /// right away.
  Stream<void> watchAnyChange() => db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          db.semesters,
          db.courses,
          db.meetings,
          db.sessionOverrides,
          db.noClassRanges,
          db.requirements,
          db.userSettings,
        },
      )
      .watch()
      .map((_) {});

  Stream<UserPrefs> watchUserPrefs() =>
      (db.select(
        db.userSettings,
      )..where((u) => u.id.equals(_settingsId))).watchSingleOrNull().map(
        (r) => r == null || r.deleted
            ? const UserPrefs()
            : UserPrefs(use24h: r.use24h, meetingNumbers: r.meetingNumbers),
      );

  // --------------------------------------------------------------- writes --

  /// Saves a semester. With [base] (what the form loaded), only the fields
  /// the user changed are written.
  Future<void> saveSemester(SemesterInfo semester, {SemesterInfo? base}) =>
      db.transaction(
        () => _saveEdited(_semesters, semester.toRow(), base?.toRow()),
      );

  /// Tombstones the semester with all its courses, meetings, sessions,
  /// requirements and no-class ranges.
  Future<DeletionReceipt> deleteSemester(String semesterId) =>
      db.transaction(() async {
        final receipt = DeletionReceipt._();
        final courseIds = await _ids(
          db.select(db.courses)..where(
            (c) => c.semesterId.equals(semesterId) & c.deleted.equals(false),
          ),
        );
        for (final id in courseIds) {
          await _deleteCourseTree(id, receipt);
        }
        final rangeIds = await _ids(
          db.select(db.noClassRanges)..where(
            (r) => r.semesterId.equals(semesterId) & r.deleted.equals(false),
          ),
        );
        for (final id in rangeIds) {
          await _tombstone(_noClass, id, receipt);
        }
        await _tombstone(_semesters, semesterId, receipt);
        return receipt;
      });

  /// Saves a course with its full list of meetings and requirements.
  ///
  /// With [base] (what the editor loaded), only fields the user changed are
  /// written, and only meetings or requirements the user removed are deleted;
  /// changes that synced in meanwhile survive. Without it, meetings or
  /// requirements missing from the lists are deleted.
  Future<void> saveCourse(
    CourseInfo course, {
    required List<MeetingRule> meetings,
    required List<AttendanceRequirement> requirements,
    CourseBase? base,
    List<HistoryMove> historyMoves = const [],
  }) => db.transaction(() async {
    await _saveEdited(_courses, course.toRow(), base?.course.toRow());

    final baseMeetings = {
      for (final m in base?.meetings ?? const <MeetingRule>[]) m.id: m,
    };
    for (final m in meetings) {
      await _saveEdited(_meetings, m.toRow(), baseMeetings[m.id]?.toRow());
    }
    for (final move in historyMoves) {
      await _moveHistory(move);
    }
    final keepMeetings = {for (final m in meetings) m.id};
    final oldMeetings = base != null
        ? baseMeetings.keys
        : await _ids(
            db.select(db.meetings)..where(
              (m) => m.courseId.equals(course.id) & m.deleted.equals(false),
            ),
          );
    final receipt = DeletionReceipt._();
    for (final id in oldMeetings) {
      if (!keepMeetings.contains(id)) await _deleteMeetingTree(id, receipt);
    }

    final baseReqs = {
      for (final r in base?.requirements ?? const <AttendanceRequirement>[])
        r.id: r,
    };
    for (final r in requirements) {
      await _saveEdited(_requirements, r.toRow(), baseReqs[r.id]?.toRow());
    }
    final keepReqs = {for (final r in requirements) r.id};
    final oldReqs = base != null
        ? baseReqs.keys
        : await _ids(
            db.select(db.requirements)..where(
              (r) => r.courseId.equals(course.id) & r.deleted.equals(false),
            ),
          );
    for (final id in oldReqs) {
      if (!keepReqs.contains(id)) await _tombstone(_requirements, id, receipt);
    }
  });

  Future<DeletionReceipt> deleteCourse(String courseId) =>
      db.transaction(() async {
        final receipt = DeletionReceipt._();
        await _deleteCourseTree(courseId, receipt);
        return receipt;
      });

  Future<DeletionReceipt> deleteMeeting(String meetingId) =>
      db.transaction(() async {
        final receipt = DeletionReceipt._();
        await _deleteMeetingTree(meetingId, receipt);
        return receipt;
      });

  /// Adds one meeting to a course (Week's quick add).
  Future<void> addMeeting(MeetingRule meeting) =>
      db.transaction(() => _upsert(_meetings, meeting.toRow(), edited: true));

  /// Changes a meeting for every week ([old] to [next], dragged on Week):
  /// only the fields that differ are written. When a weekly meeting changes
  /// its day, its session records move along to the new day of their week,
  /// like the course editor's "All weeks". The same call with the two
  /// swapped undoes it.
  Future<void> moveMeeting(
    MeetingRule old,
    MeetingRule next, {
    required int weekStart,
  }) => db.transaction(() async {
    await _saveEdited(_meetings, next.toRow(), old.toRow());
    if (next.kind == MeetingKind.weekly &&
        old.weekday != next.weekday &&
        next.weekday != null) {
      await _moveHistory(
        HistoryMove(
          fromMeetingId: next.id,
          toMeetingId: next.id,
          toWeekday: next.weekday!,
          weekStart: weekStart,
        ),
      );
    }
  });

  /// Restores everything a delete tombstoned.
  Future<void> undoDeletion(DeletionReceipt receipt) =>
      db.transaction(() async {
        for (final (table, id) in receipt._rows.reversed) {
          await _patch(_byName[table]!, id, {'deleted': false});
        }
      });

  /// Sets (or clears, with `null`) the explicit status of one session.
  Future<void> setStatus(Occurrence session, AttendanceStatus? status) =>
      db.transaction(() => _patchOverride(session, {'status': status?.key}));

  /// Sets a status knowing only the meeting and date (notification actions,
  /// home-screen widget).
  Future<void> setStatusFor({
    required String meetingId,
    required LocalDate originalDate,
    required AttendanceStatus? status,
  }) => db.transaction(
    () => _patchOverrideFor(meetingId, originalDate, {'status': status?.key}),
  );

  Future<void> setStatuses(
    Iterable<Occurrence> sessions,
    AttendanceStatus status,
  ) => db.transaction(() async {
    for (final s in sessions) {
      await _patchOverride(s, {'status': status.key});
    }
  });

  /// Leaves one session out of attendance ([excluded]), or counts it again.
  Future<void> setExcluded(Occurrence session, {required bool excluded}) =>
      db.transaction(() => _patchOverride(session, {'excluded': excluded}));

  Future<void> setSessionNotes(Occurrence session, String notes) =>
      db.transaction(() => _patchOverride(session, {'notes': notes}));

  /// Sets what [session] was about (one line, trimmed; `''` clears it).
  Future<void> setSessionSubject(Occurrence session, String subject) => db
      .transaction(() => _patchOverride(session, {'subject': subject.trim()}));

  /// Sets the link typed or pasted into a session: the user's own, shown
  /// instead of one found in Panopto. Clearing the field stores `''` (no
  /// link, and none found shows either); a field that never showed a link
  /// stays empty (null). Every app version treats `''` as no link.
  Future<void> setRecordingUrl(Occurrence session, String? url) {
    final trimmed = url?.trim() ?? '';
    return db.transaction(() async {
      if (trimmed.isEmpty) {
        final row = await _find(_overrides, session.id);
        final shown = row == null || row.deleted
            ? null
            : row.recordingUrl ?? row.recordingFound;
        if (shown == null || shown.isEmpty) return;
      }
      await _patchOverride(session, {'recordingUrl': trimmed});
    });
  }

  /// Undoes "removed" (`''`) on a session's link, so a link found in
  /// Panopto may show again. Does nothing to a link the user has.
  Future<void> allowFoundRecording(Occurrence session) =>
      db.transaction(() async {
        final row = await _find(_overrides, session.id);
        if (row == null || row.deleted || row.recordingUrl != '') return;
        await _patchOverride(session, {'recordingUrl': null});
      });

  /// The user chose Panopto's [url] for [session] ("Find in Panopto"): it
  /// becomes the session's found link, over a link the user pasted or
  /// removed (which is cleared), so a later look may move it like any found
  /// link.
  Future<void> useFoundRecording(Occurrence session, String url) =>
      db.transaction(() async {
        await _patchOverride(session, {
          'recordingUrl': null,
          'recordingFound': url,
        });
      });

  /// Saves links found in Panopto, in their own column: the user's link
  /// (pasted or removed) always wins over them, also when it reaches this
  /// device later through sync. Returns the ones that changed.
  Future<List<FoundRecording>> setFoundRecordings(
    Iterable<FoundRecording> found,
  ) => db.transaction(() async {
    final written = <FoundRecording>[];
    for (final f in found) {
      final row = await _find(_overrides, f.session.id);
      final live = row != null && !row.deleted;
      if (live && row.recordingUrl != null) continue;
      final url = f.recording.viewerUrl;
      if (live && row.recordingFound == url) continue;
      await _patchOverride(f.session, {'recordingFound': url});
      written.add(f);
    }
    return written;
  });

  /// Empties the links found in Panopto (all, or only [courseId]'s or
  /// [meetingId]'s), so they can be found again. Links the user pasted stay.
  /// Returns how many were cleared.
  Future<int> clearFoundRecordings({String? courseId, String? meetingId}) =>
      db.transaction(() async {
        var rows =
            await (db.select(db.sessionOverrides)..where(
                  (o) => o.recordingFound.isNotNull() & o.deleted.equals(false),
                ))
                .get();
        if (meetingId != null) {
          rows = [
            for (final r in rows)
              if (r.meetingId == meetingId) r,
          ];
        }
        if (courseId != null) {
          final meetings = await (db.select(
            db.meetings,
          )..where((m) => m.courseId.equals(courseId))).get();
          final ids = {for (final m in meetings) m.id};
          rows = [
            for (final r in rows)
              if (ids.contains(r.meetingId)) r,
          ];
        }
        for (final r in rows) {
          await _patch(_overrides, r.id, {'recordingFound': null});
        }
        return rows.length;
      });

  /// How many sessions show a link found in Panopto.
  Stream<int> watchFoundRecordingCount() {
    final count = db.sessionOverrides.id.count();
    final query = db.selectOnly(db.sessionOverrides)
      ..addColumns([count])
      ..where(
        db.sessionOverrides.recordingFound.isNotNull() &
            db.sessionOverrides.recordingUrl.isNull() &
            db.sessionOverrides.deleted.equals(false),
      );
    return query.watchSingle().map((row) => row.read(count) ?? 0);
  }

  /// Remembers whose recordings are [meetingId]'s when several groups are
  /// recorded at its time (`''`: ask again).
  Future<void> setPanoptoGroup(String meetingId, String group) => db
      .transaction(() => _patch(_meetings, meetingId, {'panoptoGroup': group}));

  /// The Panopto group chosen per meeting id (meetings without one left out).
  Stream<Map<String, String>> watchPanoptoGroups() =>
      (db.select(db.meetings)..where(
            (m) => m.deleted.equals(false) & m.panoptoGroup.equals('').not(),
          ))
          .watch()
          .map((rows) => {for (final r in rows) r.id: r.panoptoGroup});

  Future<Map<String, String>> panoptoGroups() => watchPanoptoGroups().first;

  /// Sets the Panopto folders of [courseId]: null = not chosen (the next
  /// look finds them by the course number), `[]` = none.
  Future<void> setPanoptoFolders(
    String courseId,
    List<PanoptoFolderRef>? folders,
  ) => db.transaction(
    () => _patch(_courses, courseId, {
      'panoptoFolders': PanoptoFolderRef.encodeList(folders),
    }),
  );

  /// The Panopto folders per course id (null: not chosen yet).
  Stream<Map<String, List<PanoptoFolderRef>?>> watchPanoptoFolders() =>
      (db.select(
        db.courses,
      )..where((c) => c.deleted.equals(false))).watch().map(
        (rows) => {
          for (final r in rows)
            r.id: PanoptoFolderRef.decodeList(r.panoptoFolders),
        },
      );

  Future<Map<String, List<PanoptoFolderRef>?>> panoptoFolders() =>
      watchPanoptoFolders().first;

  /// "This week only" change of date, time or room. Only what differs from
  /// the meeting is kept (the time as a pair), so the rest still follows
  /// the meeting when it changes later.
  Future<void> moveSession(
    Occurrence session, {
    required LocalDate date,
    required int startMin,
    required int endMin,
    required String location,
  }) => db.transaction(() async {
    final meeting = await _find(_meetings, session.meetingId);
    final sameTime =
        meeting != null &&
        meeting.startMin == startMin &&
        meeting.endMin == endMin;
    final sameRoom = meeting != null && meeting.location == location;
    await _patchOverride(session, {
      'movedDate': date == session.originalDate ? null : date.toIso(),
      'movedStartMin': sameTime ? null : startMin,
      'movedEndMin': sameTime ? null : endMin,
      'movedLocation': sameRoom ? null : location,
    });
  });

  Future<void> resetSessionMove(Occurrence session) => db.transaction(
    () => _patchOverride(session, {
      'movedDate': null,
      'movedStartMin': null,
      'movedEndMin': null,
      'movedLocation': null,
    }),
  );

  Future<void> saveNoClassRange(NoClassRange range) =>
      db.transaction(() => _upsert(_noClass, range.toRow()));

  /// The semester's generated holidays ([holidayRangeId] rows), by date:
  /// true while applied, false once removed (from the sheet or the Week).
  Future<Map<LocalDate, bool>> generatedHolidays(String semesterId) async {
    final prefix = holidayIdPrefix(semesterId);
    final rows = await (db.select(
      db.noClassRanges,
    )..where((t) => t.semesterId.equals(semesterId))).get();
    return {
      for (final r in rows)
        if (r.id.startsWith(prefix))
          ?LocalDate.tryParse(r.startDate): !r.deleted,
    };
  }

  /// Applies the holidays sheet: the [add] days become no-class days with
  /// their labels (restored if removed before), the [remove] days stop being
  /// ones. Days added by hand are never touched, and only rows that change are
  /// written (and synced).
  Future<void> applyHolidays(
    String semesterId, {
    Map<LocalDate, String> add = const {},
    Iterable<LocalDate> remove = const [],
  }) => db.transaction(() async {
    for (final date in remove) {
      await _patch(_noClass, holidayRangeId(semesterId, date), {
        'deleted': true,
      });
    }
    for (final MapEntry(key: date, value: label) in add.entries) {
      await _upsert(
        _noClass,
        NoClassRange(
          id: holidayRangeId(semesterId, date),
          semesterId: semesterId,
          start: date,
          end: date,
          label: label,
        ).toRow(),
      );
    }
  });

  Future<DeletionReceipt> deleteNoClassRange(String id) =>
      db.transaction(() async {
        final receipt = DeletionReceipt._();
        await _tombstone(_noClass, id, receipt);
        return receipt;
      });

  /// Writes full rows (backup import). Unknown tables and rows this version
  /// can't read ([previewImport] counts them) are left out.
  ///
  /// [ImportMode.merge] only adds rows that don't exist here, and asks the
  /// server to do the same, so an old backup can't overwrite newer data.
  Future<void> importRows(
    Map<String, List<Map<String, Object?>>> tables, {
    ImportMode mode = ImportMode.merge,
  }) => db.transaction(() async {
    for (final MapEntry(key: table, value: rows) in tables.entries) {
      final adapter = _byName[table];
      if (adapter == null) continue;
      for (final row in rows) {
        final next = _tryNormalize(adapter, row);
        if (next == null) continue;
        if (mode == ImportMode.replace) {
          await _upsert(adapter, adapter.parse({...next, 'updatedAt': 0}));
        } else if (await _find(adapter, next['id']! as String) == null) {
          await _write(adapter, next, next, ifAbsent: true);
        }
      }
    }
  });

  /// What [importRows] with [mode] would change, without writing anything.
  Future<BackupChanges> previewImport(
    Map<String, List<Map<String, Object?>>> tables, {
    ImportMode mode = ImportMode.merge,
  }) => _preview(tables, (now, next, _) {
    for (final MapEntry(key: id, value: row) in next.entries) {
      if (mode == ImportMode.replace || !now.containsKey(id)) now[id] = row;
    }
  });

  /// What [restoreAll] would change, without writing anything.
  Future<BackupChanges> previewRestore(
    Map<String, List<Map<String, Object?>>> tables,
  ) => _preview(tables, (now, next, ids) {
    now
      ..addAll(next)
      ..removeWhere((id, _) => !ids.contains(id));
  });

  /// Compares the data with what [apply] makes of it, table by table: it
  /// gets the rows here (to change), the readable rows of [tables], and the
  /// ids of all of them.
  Future<BackupChanges> _preview(
    Map<String, List<Map<String, Object?>>> tables,
    void Function(
      Map<String, Map<String, Object?>> now,
      Map<String, Map<String, Object?>> next,
      Set<String> ids,
    )
    apply,
  ) async {
    final current = await db.transaction(
      () => exportRows(includeDeleted: true),
    );
    final before = <String, Map<String, Map<String, Object?>>>{};
    final after = <String, Map<String, Map<String, Object?>>>{};
    var skipped = 0;
    for (final adapter in _byName.values) {
      final next = <String, Map<String, Object?>>{};
      final ids = <String>{};
      for (final row in tables[adapter.name] ?? const []) {
        if (row['id'] case final String id) ids.add(id);
        final readable = _tryNormalize(adapter, row);
        if (readable == null) {
          skipped++;
        } else {
          next[readable['id']! as String] = readable;
        }
      }
      final now = {
        for (final row in current[adapter.name]!) row['id']! as String: row,
      };
      before[adapter.name] = {...now};
      apply(now, next, ids);
      after[adapter.name] = now;
    }
    return BackupChanges.between(before, after, skipped: skipped);
  }

  /// Makes this device's data equal [tables] (a snapshot, tombstones
  /// included): rows are written back and rows created since are deleted.
  /// Recorded like any edit, so the restore reaches synced devices too.
  Future<void> restoreAll(Map<String, List<Map<String, Object?>>> tables) =>
      db.transaction(() async {
        for (final adapter in _byName.values) {
          final ids = <String>{};
          for (final row in tables[adapter.name] ?? const []) {
            // A row that can't be read is left as it is here.
            if (row['id'] case final String id) ids.add(id);
            final next = _tryNormalize(adapter, row);
            if (next == null) continue;
            await _upsert(adapter, adapter.parse({...next, 'updatedAt': 0}));
          }
          final live = await (db.select(
            adapter.table,
          )..where((t) => (t as SyncedRow).deleted.equals(false))).get();
          for (final row in live) {
            final id = row.toJson()['id']! as String;
            if (!ids.contains(id)) await _patch(adapter, id, {'deleted': true});
          }
        }
      });

  /// A row from a file as this app version stores it, or null if it can't
  /// be read (wrong types, a date that doesn't exist).
  Map<String, Object?>? _tryNormalize<D extends DataClass>(
    _Adapter<D> a,
    Map<String, Object?> row,
  ) {
    try {
      return a.readable({'deleted': false, ...row, 'updatedAt': 0}).toJson()
        ..remove('updatedAt');
    } on Object catch (e) {
      debugPrint('Skipping unreadable ${a.name} row ${row['id']}: $e');
      return null;
    }
  }

  // ------------------------------------------------------ recently deleted --

  /// How long deleted semesters and courses are listed for restoring.
  static const trashDays = 30;

  /// Semesters and courses deleted in the last [trashDays] days, newest
  /// first. Courses of a deleted semester come back with the semester.
  Stream<List<DeletedItem>> watchRecentlyDeleted() => db
      .customSelect('SELECT 1', readsFrom: {db.semesters, db.courses})
      .watch()
      .asyncMap((_) => recentlyDeleted());

  Future<List<DeletedItem>> recentlyDeleted() async {
    final cutoff = _now() - trashDays * Duration.millisecondsPerDay;
    final semesters = await db.select(db.semesters).get();
    final liveSemesters = {
      for (final s in semesters)
        if (!s.deleted) s.id,
    };
    final courses =
        await (db.select(db.courses)..where(
              (c) =>
                  c.deleted.equals(true) &
                  c.updatedAt.isBiggerOrEqualValue(cutoff),
            ))
            .get();
    DateTime at(int ms) => DateTime.fromMillisecondsSinceEpoch(ms);
    return [
      for (final s in semesters)
        if (s.deleted && s.updatedAt >= cutoff)
          DeletedItem(
            table: _semesters.name,
            id: s.id,
            name: s.name,
            deletedAt: at(s.updatedAt),
          ),
      for (final c in courses)
        if (liveSemesters.contains(c.semesterId))
          DeletedItem(
            table: _courses.name,
            id: c.id,
            name: c.name,
            deletedAt: at(c.updatedAt),
          ),
    ]..sort((a, b) => b.deletedAt.compareTo(a.deletedAt));
  }

  /// Restores a deleted semester or course with everything deleted along
  /// with it (rows deleted earlier on their own stay deleted).
  Future<void> restoreDeleted(DeletedItem item) => db.transaction(() async {
    if (item.isSemester) {
      final semester = await _find(_semesters, item.id);
      if (semester == null) return;
      final since = semester.updatedAt - _cascadeWindowMs;
      for (final c
          in await (db.select(db.courses)..where(
                (c) =>
                    c.semesterId.equals(item.id) &
                    c.deleted.equals(true) &
                    c.updatedAt.isBiggerOrEqualValue(since),
              ))
              .get()) {
        await _restoreCourseTree(c.id, since);
      }
      for (final r
          in await (db.select(db.noClassRanges)..where(
                (r) =>
                    r.semesterId.equals(item.id) &
                    r.deleted.equals(true) &
                    r.updatedAt.isBiggerOrEqualValue(since),
              ))
              .get()) {
        await _patch(_noClass, r.id, {'deleted': false});
      }
      await _patch(_semesters, item.id, {'deleted': false});
    } else {
      final course = await _find(_courses, item.id);
      if (course == null) return;
      await _restoreCourseTree(item.id, course.updatedAt - _cascadeWindowMs);
    }
  });

  /// Rows tombstoned by one delete get their time within this window.
  static const _cascadeWindowMs = 10 * 1000;

  Future<void> _restoreCourseTree(String courseId, int since) async {
    final meetings =
        await (db.select(db.meetings)..where(
              (m) =>
                  m.courseId.equals(courseId) &
                  m.deleted.equals(true) &
                  m.updatedAt.isBiggerOrEqualValue(since),
            ))
            .get();
    for (final m in meetings) {
      final overrides =
          await (db.select(db.sessionOverrides)..where(
                (o) =>
                    o.meetingId.equals(m.id) &
                    o.deleted.equals(true) &
                    o.updatedAt.isBiggerOrEqualValue(since),
              ))
              .get();
      for (final o in overrides) {
        await _patch(_overrides, o.id, {'deleted': false});
      }
      await _patch(_meetings, m.id, {'deleted': false});
    }
    final requirements =
        await (db.select(db.requirements)..where(
              (r) =>
                  r.courseId.equals(courseId) &
                  r.deleted.equals(true) &
                  r.updatedAt.isBiggerOrEqualValue(since),
            ))
            .get();
    for (final r in requirements) {
      await _patch(_requirements, r.id, {'deleted': false});
    }
    await _patch(_courses, courseId, {'deleted': false});
  }

  /// Writes a row received from the sync server (already merged with any
  /// pending local patches). Not recorded, so it isn't sent back.
  ///
  /// `updatedAt` doubles as the time a row was deleted (Recently deleted,
  /// and restoring what was deleted along with it), so it only moves when
  /// this device sees a row change: a row that was already deleted keeps
  /// its time, and one that arrives deleted (a fresh device catching up)
  /// gets 0, so years of old deletes don't show up as deleted just now.
  Future<void> applyRemoteRow(String table, Map<String, Object?> row) =>
      applyRemoteRows([(table, row)]);

  /// [applyRemoteRow] for a page of rows, in order: the rows already here
  /// are read with one query per table, not one per row (a first sync
  /// brings thousands).
  Future<void> applyRemoteRows(
    List<(String table, Map<String, Object?> row)> rows,
  ) async {
    final idsByTable = <String, Set<String>>{};
    for (final (table, row) in rows) {
      final id = row['id'];
      if (_byName.containsKey(table) && id is String) {
        (idsByTable[table] ??= {}).add(id);
      }
    }
    final current = <String, Map<String, Object?>>{};
    for (final MapEntry(key: table, value: ids) in idsByTable.entries) {
      final adapter = _byName[table]!;
      final list = ids.toList();
      for (var i = 0; i < list.length; i += _idsPerQuery) {
        final chunk = list.sublist(i, (i + _idsPerQuery).clamp(0, list.length));
        for (final existing in await (db.select(
          adapter.table,
        )..where((t) => (t as SyncedRow).id.isIn(chunk))).get()) {
          final json = existing.toJson();
          current['$table/${json['id']}'] = json;
        }
      }
    }
    for (final (table, row) in rows) {
      final adapter = _byName[table];
      final id = row['id'];
      if (adapter == null || id is! String) continue;
      final key = '$table/$id';
      final known = current[key];
      final merged = {...?known, ...row}..remove('updatedAt');
      final deleted = merged['deleted'] == true;
      final updatedAt = !deleted
          ? _now()
          : known == null
          ? 0
          : known['deleted'] == true
          ? known['updatedAt']
          : _now();
      final written = {...merged, 'updatedAt': updatedAt};
      try {
        await adapter.upsert(db, written);
        // The same row again later in the page builds on this.
        current[key] = adapter.parse(written).toJson();
      } on Object catch (e) {
        // A row from a newer app version may miss columns this version needs.
        debugPrint('Skipping remote $table/$id: $e');
      }
    }
  }

  /// SQLite's limit on query parameters is far above this.
  static const _idsPerQuery = 500;

  /// Deletes all local data (used when switching to a different account).
  Future<void> wipeAll() => db.transaction(() async {
    for (final adapter in _byName.values) {
      await db.delete(adapter.table).go();
    }
    await db.delete(db.outbox).go();
  });

  /// Every live row of every synced table, keyed by table name; with
  /// [includeDeleted], tombstones too (snapshots).
  Future<Map<String, List<Map<String, Object?>>>> exportRows({
    bool includeDeleted = false,
  }) async => {
    for (final a in _byName.values)
      a.name: [
        for (final row
            in await (db.select(a.table)..where(
                  (t) => includeDeleted
                      ? const Constant(true)
                      : (t as SyncedRow).deleted.equals(false),
                ))
                .get())
          row.toJson()..remove('updatedAt'),
      ],
  };

  Future<void> setUse24h(bool? value) =>
      db.transaction(() => _patchSettings({'use24h': value}));

  Future<void> setMeetingNumbers(bool value) =>
      db.transaction(() => _patchSettings({'meetingNumbers': value}));

  // ------------------------------------------------------------ internals --

  static int _now() => DateTime.now().millisecondsSinceEpoch;

  Future<List<String>> _ids<T extends HasResultSet, D extends DataClass>(
    SimpleSelectStatement<T, D> query,
  ) async => [
    for (final row in await query.get()) row.toJson()['id']! as String,
  ];

  Future<D?> _find<D extends DataClass>(_Adapter<D> a, String id) => (db.select(
    a.table,
  )..where((t) => (t as SyncedRow).id.equals(id))).getSingleOrNull();

  /// Stores [json] as the full row and records [patch] for sync.
  ///
  /// A deleted row that comes back is recorded whole too, for an account that
  /// never had it: rows deleted before their device joined the account aren't
  /// offered to it, and a row of only `deleted` is unreadable elsewhere.
  Future<void> _write<D extends DataClass>(
    _Adapter<D> a,
    Map<String, Object?> json,
    Map<String, Object?> patch, {
    bool ifAbsent = false,
  }) async {
    await a.upsert(db, {...json, 'updatedAt': _now()});
    final r = recorder;
    if (r != null && patch.isNotEmpty) {
      if (patch['deleted'] == false && patch.length < json.length) {
        await r.record(a.name, json['id']! as String, json, ifAbsent: true);
      }
      await r.record(a.name, json['id']! as String, patch, ifAbsent: ifAbsent);
    }
  }

  /// Writes the fields that differ between [base] (what an editor loaded)
  /// and [next] onto the current row. Without a base, writes [next] whole.
  Future<void> _saveEdited<D extends DataClass>(
    _Adapter<D> a,
    D next,
    D? base,
  ) async {
    if (base == null) return _upsert(a, next, edited: true);
    final nextJson = next.toJson()..remove('updatedAt');
    final id = nextJson['id']! as String;
    if (await _find(a, id) == null) {
      await _write(a, nextJson, nextJson);
      return;
    }
    await _patch(
      a,
      id,
      _changed(base.toJson()..remove('updatedAt'), nextJson)
        ..removeWhere((k, _) => a.own.contains(k)),
    );
  }

  /// Writes [row], or the fields of it that differ from the stored one.
  /// [edited] rows come from the app's domain types, which don't carry
  /// [_Adapter.own] columns: those keep their stored values.
  Future<void> _upsert<D extends DataClass>(
    _Adapter<D> a,
    D row, {
    bool edited = false,
  }) async {
    final next = row.toJson()..remove('updatedAt');
    final existing = await _find(a, next['id']! as String);
    if (existing == null) {
      await _write(a, next, next);
      return;
    }
    if (edited) next.removeWhere((k, _) => a.own.contains(k));
    final current = existing.toJson()..remove('updatedAt');
    final changed = _changed(current, next);
    if (changed.isNotEmpty) await _write(a, {...current, ...changed}, changed);
  }

  Future<void> _patch<D extends DataClass>(
    _Adapter<D> a,
    String id,
    Map<String, Object?> patch,
  ) async {
    final existing = await _find(a, id);
    if (existing == null) return;
    final current = existing.toJson()..remove('updatedAt');
    final changed = _changed(current, patch);
    if (changed.isNotEmpty) await _write(a, {...current, ...changed}, changed);
  }

  Map<String, Object?> _changed(
    Map<String, Object?> current,
    Map<String, Object?> next,
  ) => {
    for (final e in next.entries)
      if (current[e.key] != e.value) e.key: e.value,
  };

  Future<void> _tombstone<D extends DataClass>(
    _Adapter<D> a,
    String id,
    DeletionReceipt receipt,
  ) async {
    await _patch(a, id, {'deleted': true});
    receipt._rows.add((a.name, id));
  }

  Future<void> _patchOverride(Occurrence session, Map<String, Object?> patch) =>
      _patchOverrideFor(session.meetingId, session.originalDate, patch);

  Future<void> _patchOverrideFor(
    String meetingId,
    LocalDate originalDate,
    Map<String, Object?> patch,
  ) async {
    final id = sessionId(meetingId, originalDate);
    final existing = await _find(_overrides, id);
    if (existing != null) {
      // Deleted along with its meeting once (and the meeting came back on
      // its own): marking the session brings the row back too.
      await _patch(_overrides, id, {
        ...patch,
        if (existing.deleted) 'deleted': false,
      });
      return;
    }
    final fresh = SessionOverrideRow(
      id: id,
      deleted: false,
      updatedAt: 0,
      meetingId: meetingId,
      originalDate: originalDate.toIso(),
      notes: '',
      excluded: false,
      subject: '',
    ).toJson()..remove('updatedAt');
    final full = {...fresh, ...patch};
    await _write(_overrides, full, full);
  }

  Future<void> _patchSettings(Map<String, Object?> patch) async {
    if (await _find(_settings, _settingsId) != null) {
      await _patch(_settings, _settingsId, patch);
      return;
    }
    final fresh = const UserSettingsRow(
      id: _settingsId,
      deleted: false,
      updatedAt: 0,
      meetingNumbers: true,
    ).toJson()..remove('updatedAt');
    final full = {...fresh, ...patch};
    await _write(_settings, full, full);
  }

  /// Moves each session record of [move] to its week's new weekday: the
  /// record is copied to the new session and the old one deleted. A session
  /// that already has its own record there keeps it, filled in with what
  /// the old one had where it's empty.
  Future<void> _moveHistory(HistoryMove move) async {
    final rows =
        await (db.select(db.sessionOverrides)..where(
              (o) =>
                  o.meetingId.equals(move.fromMeetingId) &
                  o.deleted.equals(false),
            ))
            .get();
    for (final row in rows) {
      final original = LocalDate.tryParse(row.originalDate);
      if (original == null) continue;
      if (move.from case final from? when original.isBefore(from)) continue;
      final target = startOfWeek(
        original,
        move.weekStart,
      ).addDays((move.toWeekday - move.weekStart + 7) % 7);
      final sameMeeting = move.toMeetingId == move.fromMeetingId;
      if (sameMeeting && target == original) continue;

      final targetId = sessionId(move.toMeetingId, target);
      final old = row.toJson()..remove('updatedAt');
      final existing = await _find(_overrides, targetId);
      if (existing == null || existing.deleted) {
        await _upsert(
          _overrides,
          _overrides.parse({
            ...old,
            'id': targetId,
            'meetingId': move.toMeetingId,
            'originalDate': target.toIso(),
            'deleted': false,
            'updatedAt': 0,
          }),
        );
      } else {
        final current = existing.toJson();
        await _patch(_overrides, targetId, {
          for (final MapEntry(:key, :value) in old.entries)
            if (key != 'id' &&
                key != 'meetingId' &&
                key != 'originalDate' &&
                key != 'deleted' &&
                key != 'excluded' &&
                value != null &&
                value != '' &&
                (current[key] == null || current[key] == ''))
              key: value,
          // A bool has no empty value for the loop above to fill in: "doesn't
          // count toward attendance" moves with the session unless the target
          // is left out already.
          if (old['excluded'] == true && current['excluded'] != true)
            'excluded': true,
        });
      }
      await _patch(_overrides, row.id, {'deleted': true});
    }
  }

  Future<void> _deleteCourseTree(
    String courseId,
    DeletionReceipt receipt,
  ) async {
    final meetingIds = await _ids(
      db.select(db.meetings)
        ..where((m) => m.courseId.equals(courseId) & m.deleted.equals(false)),
    );
    for (final id in meetingIds) {
      await _deleteMeetingTree(id, receipt);
    }
    final reqIds = await _ids(
      db.select(db.requirements)
        ..where((r) => r.courseId.equals(courseId) & r.deleted.equals(false)),
    );
    for (final id in reqIds) {
      await _tombstone(_requirements, id, receipt);
    }
    await _tombstone(_courses, courseId, receipt);
  }

  Future<void> _deleteMeetingTree(
    String meetingId,
    DeletionReceipt receipt,
  ) async {
    final overrideIds = await _ids(
      db.select(db.sessionOverrides)
        ..where((o) => o.meetingId.equals(meetingId) & o.deleted.equals(false)),
    );
    for (final id in overrideIds) {
      await _tombstone(_overrides, id, receipt);
    }
    await _tombstone(_meetings, meetingId, receipt);
  }
}
