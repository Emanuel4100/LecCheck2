import 'dart:async';
// Guards against data being overwritten, dropped or lost: editor saves,
// backup imports, restores, the trash, snapshots, the sync outbox, rows from
// older app versions and notification buttons.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/auth/session.dart';
import 'package:leccheck/core/backup/backup_service.dart';
import 'package:leccheck/core/backup/snapshot_service.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/backup_changes.dart';
import 'package:leccheck/core/db/mappers.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/core/notifications/notification_actions.dart';
import 'package:leccheck/core/sync/hlc.dart';
import 'package:leccheck/core/sync/sync_engine.dart';
import 'package:leccheck/core/sync/sync_recorder.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/occurrence.dart';
import 'package:leccheck/domain/occurrence_engine.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late ScheduleRepository repo;
  late SyncRecorder recorder;

  final semester = SemesterInfo(
    id: 'sem',
    name: 'Semester A',
    start: LocalDate.parse('2026-10-18'),
    end: LocalDate.parse('2027-01-22'),
  );
  const course = CourseInfo(
    id: 'c1',
    semesterId: 'sem',
    name: 'Calculus',
    lecturer: 'Dr. Cohen',
  );
  const lecture = MeetingRule(
    id: 'm1',
    courseId: 'c1',
    type: SessionType.lecture,
    kind: MeetingKind.weekly,
    weekday: DateTime.sunday,
    startMin: 600,
    endMin: 720,
  );
  const practice = MeetingRule(
    id: 'm2',
    courseId: 'c1',
    type: SessionType.practice,
    kind: MeetingKind.weekly,
    weekday: DateTime.monday,
    startMin: 840,
    endMin: 900,
  );

  Future<List<OutboxEntry>> outbox() =>
      (db.select(db.outbox)..orderBy([(o) => OrderingTerm.asc(o.seq)])).get();

  Future<CourseRow> courseRow(String id) =>
      (db.select(db.courses)..where((c) => c.id.equals(id))).getSingle();

  Future<MeetingRow> meetingRow(String id) =>
      (db.select(db.meetings)..where((m) => m.id.equals(id))).getSingle();

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    db = AppDatabase(NativeDatabase.memory());
    repo = ScheduleRepository(db);
    recorder = SyncRecorder(db: db, prefs: prefs);
    repo.recorder = recorder;
    await repo.saveSemester(semester);
    await repo.saveCourse(course, meetings: [lecture], requirements: const []);
    await db.delete(db.outbox).go();
  });

  tearDown(() => db.close());

  test('a page of server rows keeps pending local edits on top', () async {
    await repo.saveCourse(
      course,
      meetings: const [lecture],
      requirements: const [],
      base: CourseBase(
        course: course,
        meetings: const [lecture],
        requirements: const [],
      ),
    );
    // A local edit not pushed yet.
    await recorder.record('courses', 'c1', {'notes': 'mine'});
    final server = _row(course.toRow());
    await SyncEngine.applyServerRows(db, repo, [
      {
        'tbl': 'courses',
        'id': 'c1',
        'data': {...server, 'name': 'First', 'notes': 'theirs'},
      },
      {'tbl': 'meetings', 'id': 'm2', 'data': _row(practice.toRow())},
      // Already deleted elsewhere, and new here: no recent delete time.
      {
        'tbl': 'meetings',
        'id': 'm3',
        'data': {..._row(practice.toRow()), 'id': 'm3', 'deleted': true},
      },
      // The same course again, later in the page.
      {
        'tbl': 'courses',
        'id': 'c1',
        'data': {...server, 'name': 'Second', 'notes': 'theirs'},
      },
      {
        'tbl': 'meetings',
        'id': 'm3',
        'data': {..._row(practice.toRow()), 'id': 'm3', 'deleted': true},
      },
    ], cursor: 7);

    final c1 = await courseRow('c1');
    expect((c1.name, c1.notes), ('Second', 'mine'));
    expect((await meetingRow('m2')).deleted, isFalse);
    final m3 = await meetingRow('m3');
    expect((m3.deleted, m3.updatedAt), (true, 0));
  });

  group('editor saves', () {
    test('only write what the user changed; synced edits survive', () async {
      final base = CourseBase(
        course: course,
        meetings: const [lecture],
        requirements: const [],
      );
      // While the editor is open, another device changes the lecturer and
      // adds a meeting.
      await SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'courses',
          'id': 'c1',
          'data': {...(await courseRow('c1')).toJson(), 'lecturer': 'Dr. Levi'},
        },
        {'tbl': 'meetings', 'id': 'm2', 'data': _row(practice.toRow())},
      ], cursor: null);

      // The user renames the course and saves the list they loaded.
      await repo.saveCourse(
        const CourseInfo(
          id: 'c1',
          semesterId: 'sem',
          name: 'Calculus 1',
          lecturer: 'Dr. Cohen',
        ),
        meetings: const [lecture],
        requirements: const [],
        base: base,
      );

      final row = await courseRow('c1');
      expect(row.name, 'Calculus 1');
      expect(row.lecturer, 'Dr. Levi');
      expect((await meetingRow('m2')).deleted, isFalse);
      final pushed = await outbox();
      expect(pushed, hasLength(1));
      expect(jsonDecode(pushed.single.patch), {'name': 'Calculus 1'});
    });

    test('a meeting the user removed is deleted', () async {
      await repo.saveCourse(
        course,
        meetings: const [lecture, practice],
        requirements: const [],
      );
      await repo.saveCourse(
        course,
        meetings: const [lecture],
        requirements: const [],
        base: const CourseBase(
          course: course,
          meetings: [lecture, practice],
          requirements: [],
        ),
      );
      expect((await meetingRow('m2')).deleted, isTrue);
      expect((await meetingRow('m1')).deleted, isFalse);
    });

    test('a semester form keeps fields changed elsewhere', () async {
      await SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'semesters',
          'id': 'sem',
          'data': {'id': 'sem', 'endDate': '2027-02-05'},
        },
      ], cursor: null);
      await repo.saveSemester(
        SemesterInfo(
          id: 'sem',
          name: 'Fall',
          start: semester.start,
          end: semester.end,
        ),
        base: semester,
      );
      final row = await (db.select(db.semesters)).getSingle();
      expect(row.name, 'Fall');
      expect(row.endDate, '2027-02-05');
    });
  });

  group('import', () {
    Map<String, List<Map<String, Object?>>> backup() => {
      'courses': [
        {..._row(course.toRow()), 'lecturer': 'Old lecturer'},
        _row(
          const CourseInfo(
            id: 'c2',
            semesterId: 'sem',
            name: 'Physics',
          ).toRow(),
        ),
      ],
    };

    test('the preview says what each way changes', () async {
      final merge = await repo.previewImport(backup());
      expect(
        [for (final c in merge.courses) (c.kind, c.name)],
        [(ChangeKind.added, 'Physics')],
      );
      final replace = await repo.previewImport(
        backup(),
        mode: ImportMode.replace,
      );
      expect(
        [for (final c in replace.courses) (c.kind, c.name, c.details)],
        [
          (ChangeKind.changed, 'Calculus', true),
          (ChangeKind.added, 'Physics', true),
        ],
      );
      // Only a look: nothing was written.
      expect((await courseRow('c1')).lecturer, 'Dr. Cohen');
      expect(await outbox(), isEmpty);
    });

    test('merge only adds, and asks the server to only add', () async {
      await repo.importRows(backup());
      expect((await courseRow('c1')).lecturer, 'Dr. Cohen');
      expect((await courseRow('c2')).name, 'Physics');
      final pushed = await outbox();
      expect([for (final e in pushed) (e.rowId, e.ifAbsent)], [('c2', true)]);
    });

    test('replace overwrites', () async {
      await repo.importRows(backup(), mode: ImportMode.replace);
      expect((await courseRow('c1')).lecturer, 'Old lecturer');
      expect((await outbox()).every((e) => !e.ifAbsent), isTrue);
    });

    test('importing a v1 file twice adds nothing the second time', () async {
      final v1 = jsonEncode({
        'semesters': [
          {
            'id': 's1',
            'name': 'Old',
            'startDate': '2025-10-19',
            'endDate': '2026-01-20',
            'noClassDates': ['2025-12-25'],
            'courses': [
              {
                'id': 'k1',
                'name': 'Algebra',
                'meetings': [
                  {'id': 'km', 'weekday': 1, 'start': '10:00', 'end': '12:00'},
                ],
              },
            ],
          },
        ],
      });
      final service = BackupService(repo);
      expect(await service.importJson(v1), 1);
      final parsed = BackupService.parse(v1);
      for (final mode in ImportMode.values) {
        final again = await repo.previewImport(parsed.tables, mode: mode);
        expect(again.isEmpty, isTrue);
      }
    });
  });

  group('what a restore changes', () {
    Occurrence session(MeetingRule meeting, int week) =>
        OccurrenceEngine.expand(
          semester: semester,
          meetings: [meeting],
        ).all[week];

    /// The preview, checked against the real restore: once done, the same
    /// backup changes nothing more, and going back is the same size.
    Future<BackupChanges> previewAndRestore(
      Map<String, List<Map<String, Object?>>> tables,
    ) async {
      final before = await repo.exportRows(includeDeleted: true);
      final preview = await repo.previewRestore(tables);
      expect(await repo.exportRows(includeDeleted: true), before);
      await repo.restoreAll(tables);
      expect((await repo.previewRestore(tables)).isEmpty, isTrue);
      final back = await repo.previewRestore(before);
      expect(
        [for (final c in back.courses) (c.name.isEmpty, c.marks, c.meetings)],
        unorderedEquals([
          for (final c in preview.courses)
            (c.name.isEmpty, c.marks, c.meetings),
        ]),
      );
      return preview;
    }

    test('courses that come, go and change, with their marks', () async {
      await repo.setStatus(session(lecture, 0), AttendanceStatus.attended);
      await repo.setStatus(session(lecture, 1), AttendanceStatus.missed);
      await repo.saveCourse(
        const CourseInfo(id: 'c2', semesterId: 'sem', name: 'Physics'),
        meetings: const [],
        requirements: const [],
      );
      final saved = await repo.exportRows(includeDeleted: true);

      // Since then: one mark changed, one added, notes on another class, a
      // meeting added; Physics deleted; Logic added, with a mark.
      await repo.setStatus(session(lecture, 1), AttendanceStatus.watched);
      await repo.setStatus(session(lecture, 2), AttendanceStatus.attended);
      await repo.setSessionSubject(session(lecture, 0), 'Chapter 1');
      await repo.saveCourse(
        course,
        meetings: const [lecture, practice],
        requirements: const [],
      );
      await repo.deleteCourse('c2');
      const logic = MeetingRule(
        id: 'm9',
        courseId: 'c3',
        type: SessionType.lecture,
        kind: MeetingKind.weekly,
        weekday: DateTime.monday,
        startMin: 600,
        endMin: 660,
      );
      await repo.saveCourse(
        const CourseInfo(id: 'c3', semesterId: 'sem', name: 'Logic'),
        meetings: const [logic],
        requirements: const [],
      );
      await repo.setStatus(session(logic, 0), AttendanceStatus.attended);

      final changes = await previewAndRestore(saved);
      expect(
        {
          for (final c in changes.courses)
            c.name: (c.kind, c.marks, c.meetings, c.classDetails),
        },
        {
          'Calculus': (ChangeKind.changed, 2, 1, 1),
          'Physics': (ChangeKind.added, 0, 0, 0),
          'Logic': (ChangeKind.removed, 1, 1, 0),
        },
      );
      expect(
        changes.courses.firstWhere((c) => c.name == 'Calculus').details,
        isFalse,
      );
      expect((changes.semesters.isEmpty, changes.settings), (true, false));
    });

    test('a deleted semester comes back with its courses', () async {
      final saved = await repo.exportRows(includeDeleted: true);
      await repo.deleteSemester('sem');
      final changes = await previewAndRestore(saved);
      expect(
        [for (final s in changes.semesters) (s.kind, s.name)],
        [(ChangeKind.added, 'Semester A')],
      );
      expect(
        [for (final c in changes.courses) (c.kind, c.semester)],
        [(ChangeKind.added, 'Semester A')],
      );
    });

    test('days off, requirements and settings', () async {
      final saved = await repo.exportRows(includeDeleted: true);
      await repo.saveNoClassRange(
        NoClassRange(
          id: 'nc',
          semesterId: 'sem',
          start: semester.start,
          end: semester.start,
        ),
      );
      await repo.setMeetingNumbers(false);
      await repo.saveCourse(
        course,
        meetings: const [lecture],
        requirements: const [
          AttendanceRequirement(id: 'r1', courseId: 'c1', minPercent: 80),
        ],
      );
      final changes = await previewAndRestore(saved);
      expect((changes.noClassDays, changes.settings), (true, true));
      expect(changes.courses.single.details, isTrue);
    });

    test('a mark taken back is no change', () async {
      final saved = await repo.exportRows(includeDeleted: true);
      await repo.setStatus(session(lecture, 0), AttendanceStatus.attended);
      await repo.setStatus(session(lecture, 0), null);
      expect((await previewAndRestore(saved)).isEmpty, isTrue);
    });

    test("a row that can't be read is counted and stays", () async {
      final saved = await repo.exportRows(includeDeleted: true);
      saved['courses']!.single['name'] = 42;
      final changes = await previewAndRestore(saved);
      expect((changes.isEmpty, changes.skipped), (true, 1));
      expect((await courseRow('c1')).name, 'Calculus');
    });
  });

  group('restore and trash', () {
    test('restoreAll returns to the snapshot state', () async {
      final snapshot = await repo.exportRows(includeDeleted: true);
      await repo.saveCourse(
        const CourseInfo(id: 'c1', semesterId: 'sem', name: 'Renamed'),
        meetings: const [lecture],
        requirements: const [],
      );
      await repo.saveCourse(
        const CourseInfo(id: 'c2', semesterId: 'sem', name: 'New'),
        meetings: const [],
        requirements: const [],
      );
      await repo.restoreAll(snapshot);
      expect((await courseRow('c1')).name, 'Calculus');
      expect((await courseRow('c2')).deleted, isTrue);
    });

    test('a deleted course comes back with what was deleted with it', () async {
      await repo.saveCourse(
        course,
        meetings: const [lecture, practice],
        requirements: const [],
      );
      // The practice was deleted on its own, a day earlier.
      await repo.deleteMeeting('m2');
      await (db.update(db.meetings)..where((m) => m.id.equals('m2'))).write(
        MeetingsCompanion(
          updatedAt: Value(
            DateTime.now().millisecondsSinceEpoch - Duration.millisecondsPerDay,
          ),
        ),
      );
      await repo.deleteCourse('c1');

      final deleted = await repo.recentlyDeleted();
      expect([for (final d in deleted) (d.table, d.id)], [('courses', 'c1')]);
      await repo.restoreDeleted(deleted.single);
      expect((await courseRow('c1')).deleted, isFalse);
      expect((await meetingRow('m1')).deleted, isFalse);
      expect((await meetingRow('m2')).deleted, isTrue);
      expect(await repo.recentlyDeleted(), isEmpty);
    });

    test('what comes back is sent whole, for an account that never had '
        'it', () async {
      // Deleted while signed out: joining an account offers only live rows.
      repo.recorder = null;
      await repo.deleteCourse('c1');
      repo.recorder = recorder;
      await recorder.enqueueAll(repo);
      await db.delete(db.outbox).go();

      await repo.restoreDeleted((await repo.recentlyDeleted()).single);
      final sent = [
        for (final o in await db.select(db.outbox).get())
          if (o.tbl == 'courses')
            (o.ifAbsent, jsonDecode(o.patch) as Map<String, Object?>),
      ];
      // Whole only where it's missing; elsewhere just "not deleted".
      expect([for (final (ifAbsent, _) in sent) ifAbsent], [true, false]);
      expect(sent.first.$2['name'], 'Calculus');
      expect(sent.last.$2, {'deleted': false});
    });

    test('the background sync leaves another account alone', () async {
      await recorder.prefs.setString(SyncRecorder.attachedAccountKey, 'first');
      await repo.deleteCourse('c1');
      final waiting = (await db.select(db.outbox).get()).length;
      expect(waiting, greaterThan(0));
      // Without a server here, any request would throw.
      await SyncEngine.syncOverHttp(
        db: db,
        repo: repo,
        recorder: recorder,
        session: const Session(token: 't', userId: 'second'),
      );
      expect(await db.select(db.outbox).get(), hasLength(waiting));
    });

    test('a deleted semester is listed instead of its courses', () async {
      await repo.deleteSemester('sem');
      final deleted = await repo.recentlyDeleted();
      expect([for (final d in deleted) d.id], ['sem']);
      await repo.restoreDeleted(deleted.single);
      expect((await repo.loadSemesterData('sem'))!.courses, hasLength(1));
    });
  });

  group('snapshots', () {
    late Directory dir;
    late SnapshotService snapshots;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('leccheck_snapshots');
      snapshots = SnapshotService(repo, () async => dir);
    });
    tearDown(() => dir.delete(recursive: true));

    test('two daily snapshots asked for at once make one', () async {
      // Startup and the first resume, a moment apart (Linux).
      final at = DateTime(2026, 10, 11, 0, 32, 38);
      await Future.wait([
        snapshots.takeDailyIfDue(now: at),
        snapshots.takeDailyIfDue(now: at),
        snapshots.take(SnapshotReason.beforeImport, now: at),
      ]);
      final taken = await snapshots.list();
      expect([
        for (final s in taken) s.reason,
      ], unorderedEquals([SnapshotReason.daily, SnapshotReason.beforeImport]));
      // No half-written files left behind.
      expect(dir.listSync().where((f) => f.path.endsWith('.part')), isEmpty);
    });

    test('keeps 7 daily, 4 weekly and 10 others', () async {
      final start = DateTime(2026, 6, 1, 9);
      for (var day = 0; day < 60; day++) {
        await snapshots.takeDailyIfDue(now: start.add(Duration(days: day)));
        await snapshots.takeDailyIfDue(
          now: start.add(Duration(days: day, hours: 2)),
        );
      }
      for (var i = 0; i < 12; i++) {
        await snapshots.take(
          SnapshotReason.beforeImport,
          now: start.add(Duration(days: 60, minutes: i)),
        );
      }
      final all = await snapshots.list();
      final daily = all.where((s) => s.reason == SnapshotReason.daily);
      expect(daily, hasLength(SnapshotService.keepDaily + 4));
      expect(daily.first.takenAt, start.add(const Duration(days: 59)));
      expect(all.length - daily.length, SnapshotService.keepEvents);
      expect(dir.listSync().where((f) => f.path.endsWith('.part')), isEmpty);
    });

    test('restore brings data back and can itself be undone', () async {
      final saved = (await snapshots.take(SnapshotReason.daily))!;
      expect((await saved.file.readAsBytes()).take(2), [0x1f, 0x8b]); // gzip
      await repo.deleteCourse('c1');
      await snapshots.restore(saved);
      expect((await courseRow('c1')).deleted, isFalse);
      final undo = (await snapshots.list()).firstWhere(
        (s) => s.reason == SnapshotReason.beforeRestore,
      );
      await snapshots.restore(undo);
      expect((await courseRow('c1')).deleted, isTrue);
    });

    test('an empty database is not snapshotted', () async {
      await repo.wipeAll();
      expect(await snapshots.take(SnapshotReason.beforeSignOut), isNull);
    });
  });

  group('sync outbox', () {
    test('refused changes stay parked; a wrong clock is corrected', () async {
      await repo.setMeetingNumbers(false);
      await repo.setUse24h(true);
      await repo.saveNoClassRange(
        NoClassRange(
          id: 'nc',
          semesterId: 'sem',
          start: semester.start,
          end: semester.start,
        ),
      );
      final sent = await outbox();
      expect(sent, hasLength(3));
      final serverNow = DateTime.now().millisecondsSinceEpoch - 3600 * 1000;
      await SyncEngine.settleBatch(
        db: db,
        repo: repo,
        recorder: recorder,
        seqs: [for (final e in sent) e.seq],
        reply: {
          'rejected': [
            {
              'i': 1,
              'tbl': 'user_settings',
              'id': 'me',
              'reason': 'clock_skew',
            },
            {'i': 2, 'tbl': 'no_class_ranges', 'id': 'nc', 'reason': 'bad_id'},
          ],
          'rows': const [],
          'now': serverNow,
        },
      );
      final left = await outbox();
      expect(
        [for (final e in left) (e.seq, e.rejected)],
        [(sent[1].seq, null), (sent[2].seq, 'bad_id')],
      );
      // Re-stamped with the server's time, so it is accepted next time.
      expect(
        Hlc.parse(left.first.hlc).millis,
        lessThanOrEqualTo(serverNow + 5 * 60 * 1000),
      );

      await recorder.retryRejected();
      expect((await outbox()).every((e) => e.rejected == null), isTrue);
    });

    test('a field that lost on the server is corrected here', () async {
      await repo.setMeetingNumbers(false);
      final sent = await outbox();
      await SyncEngine.settleBatch(
        db: db,
        repo: repo,
        recorder: recorder,
        seqs: [for (final e in sent) e.seq],
        reply: {
          'rejected': const [],
          'rows': [
            {
              'tbl': 'user_settings',
              'id': 'me',
              'data': {'id': 'me', 'meetingNumbers': true, 'deleted': false},
              'v': 9,
            },
          ],
        },
      );
      expect(await outbox(), isEmpty);
      expect((await repo.watchUserPrefs().first).meetingNumbers, isTrue);
    });

    test('Retry leaves fields edited since then to the newer edit', () async {
      await repo.setUse24h(false); // The settings row exists (synced).
      await db.delete(db.outbox).go();
      await repo.setMeetingNumbers(false);
      await repo.setUse24h(true);
      final first = await outbox();
      expect(first, hasLength(2));
      // Both refused, then the user changes meeting numbers again.
      await SyncEngine.settleBatch(
        db: db,
        repo: repo,
        recorder: recorder,
        seqs: [for (final e in first) e.seq],
        reply: {
          'rejected': [
            for (final (i, e) in first.indexed)
              {'i': i, 'tbl': e.tbl, 'id': e.rowId, 'reason': 'bad_id'},
          ],
          'rows': const [],
        },
      );
      await repo.setMeetingNumbers(true);
      final newest = (await outbox()).last;

      await recorder.retryRejected();
      final left = await outbox();
      // The old meetingNumbers change is gone (the newer one decides); the
      // use24h one goes out again, before the newer edit's clock no more.
      expect([for (final e in left) e.seq], [first[1].seq, newest.seq]);
      expect(jsonDecode(left.first.patch), {'use24h': true});
      expect(left.every((e) => e.rejected == null), isTrue);
      expect(
        Hlc.parse(left.first.hlc).compareTo(Hlc.parse(newest.hlc)),
        greaterThan(0),
      );
    });

    // Found by the random sync test: offline with a clock that is hours
    // fast, the first change gets a clock the server refuses. LecCheck then
    // learns the time, and the next change is accepted, in the same push.
    test('a refused change never replaces a later accepted one', () async {
      await repo.setUse24h(false); // The settings row exists (synced).
      await db.delete(db.outbox).go();
      await repo.setMeetingNumbers(false);
      await repo.setUse24h(true);
      await repo.setMeetingNumbers(true);
      final sent = await outbox();
      expect(sent, hasLength(3));
      final serverNow = DateTime.now().millisecondsSinceEpoch;
      await SyncEngine.settleBatch(
        db: db,
        repo: repo,
        recorder: recorder,
        seqs: [for (final e in sent) e.seq],
        reply: {
          'rejected': [
            for (final i in [0, 1])
              {
                'i': i,
                'tbl': 'user_settings',
                'id': 'me',
                'reason': 'clock_skew',
              },
          ],
          'rows': const [],
          'now': serverNow,
        },
      );
      // Only the change nothing replaced goes out again.
      final left = await outbox();
      expect([for (final e in left) e.seq], [sent[1].seq]);
      expect(jsonDecode(left.single.patch), {'use24h': true});
    });

    test('nor when it was refused in an earlier push, and retried', () async {
      await repo.setUse24h(false);
      await db.delete(db.outbox).go();
      await repo.setMeetingNumbers(false);
      Future<void> settle(List<Map<String, Object?>> rejected) async {
        final sent = await SyncEngine.nextBatch(db);
        await SyncEngine.settleBatch(
          db: db,
          repo: repo,
          recorder: recorder,
          seqs: [for (final e in sent) e.seq],
          reply: {'rejected': rejected, 'rows': const []},
        );
      }

      await settle([
        {'i': 0, 'tbl': 'user_settings', 'id': 'me', 'reason': 'account_full'},
      ]);
      expect(await outbox(), hasLength(1));
      await repo.setMeetingNumbers(true);
      await settle(const []);
      await recorder.retryRejected();
      expect(await outbox(), isEmpty);
    });

    // Found by the random sync test: a change waits with a clock that is a
    // little fast (the server would take it), then the clock turns out to
    // be hours fast and steps back behind that change.
    test('changes still waiting keep their order when the clock steps '
        'back', () async {
      var error = const Duration(seconds: 270);
      repo.recorder = recorder = SyncRecorder(
        db: db,
        prefs: recorder.prefs,
        wallClock: () => DateTime.now().add(error).millisecondsSinceEpoch,
      );
      await repo.setUse24h(false);
      await db.delete(db.outbox).go();
      await repo.setMeetingNumbers(false);
      error = const Duration(hours: 3);
      await repo.setUse24h(true);
      final serverNow = DateTime.now().millisecondsSinceEpoch;
      await SyncEngine.settleBatch(
        db: db,
        repo: repo,
        recorder: recorder,
        seqs: const [],
        reply: {'rejected': const [], 'rows': const [], 'now': serverNow},
      );
      await repo.setMeetingNumbers(true);
      final clocks = [for (final e in await outbox()) e.hlc];
      expect(clocks.length, greaterThan(1));
      expect(clocks, [...clocks]..sort());
      expect(
        Hlc.parse(clocks.last).millis,
        lessThanOrEqualTo(serverNow + 5 * 60 * 1000),
      );
    });

    test('a batch stays under the server\'s message size', () async {
      final note = 'x' * 15000;
      for (var i = 0; i < 60; i++) {
        await recorder.record('courses', 'c$i', {'notes': note});
      }
      final batch = await SyncEngine.nextBatch(db);
      expect(batch.length, inInclusiveRange(30, 34));
      final size = jsonEncode([
        for (final e in batch)
          {
            'tbl': e.tbl,
            'id': e.rowId,
            'patch': jsonDecode(e.patch),
            'hlc': e.hlc,
          },
      ]).length;
      expect(size, lessThan(SyncEngine.maxBatchBytes));
      // One huge change still goes on its own.
      await db.delete(db.outbox).go();
      await recorder.record('courses', 'big', {'notes': 'y' * 600000});
      expect(await SyncEngine.nextBatch(db), hasLength(1));
    });

    test('a batch of Hebrew notes stays under it in bytes', () async {
      // Two bytes a letter in UTF-8, which is what the socket carries.
      final note = 'ש' * 15000;
      for (var i = 0; i < 60; i++) {
        await recorder.record('courses', 'c$i', {'notes': note});
      }
      final batch = await SyncEngine.nextBatch(db);
      final bytes = utf8
          .encode(jsonEncode([for (final e in batch) jsonDecode(e.patch)]))
          .length;
      expect(bytes, lessThan(SyncEngine.maxBatchBytes));
      expect(batch.length, inInclusiveRange(15, 17));
    });

    test('server rows beat pending add-only offers', () async {
      await recorder.enqueueAll(repo);
      await SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'courses',
          'id': 'c1',
          'data': {'id': 'c1', 'name': 'Newer name', 'deleted': true},
        },
      ], cursor: null);
      final row = await courseRow('c1');
      expect(row.name, 'Newer name');
      expect(row.deleted, isTrue);
      expect(row.lecturer, 'Dr. Cohen');
    });
  });

  group('when the server is over its daily limit', () {
    late HttpServer server;
    late int connections;
    SyncEngine? engine;

    SyncEngine start() => engine = SyncEngine(
      db: db,
      repo: repo,
      recorder: recorder,
      session: const Session(token: 'token', userId: 'dev:test'),
      watchLifecycle: false,
      socketUri: Uri.parse('ws://127.0.0.1:${server.port}/v1/sync'),
    )..start();

    Future<SyncState> held(SyncEngine engine) => engine.states
        .firstWhere((s) => s.heldUntil != null)
        .timeout(const Duration(seconds: 5));

    setUp(() async {
      connections = 0;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    });
    tearDown(() async {
      await engine?.dispose();
      engine = null;
      await server.close(force: true);
    });

    test('a reset server gets the rows of this device even if catch-up was cut '
        'short', () async {
      await db
          .into(db.syncMeta)
          .insert(SyncMetaCompanion.insert(key: 'dataset', value: 'old'));
      server.listen((request) async {
        connections++;
        final first = connections == 1;
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen((data) async {
          final message = jsonDecode(data as String) as Map<String, Object?>;
          if (message['t'] != 'hello') return; // Pushes stay unanswered.
          socket.add(
            jsonEncode({
              't': 'changes',
              'rows': const [],
              'upto': 0,
              // The first catch-up has more pages: the app closes before.
              'more': first,
              'clock': null,
              'catchUp': true,
              'dataset': 'new',
            }),
          );
        });
      });
      Future<String?> dataset() async => (await (db.select(
        db.syncMeta,
      )..where((m) => m.key.equals('dataset'))).getSingleOrNull())?.value;

      final first = start();
      for (var i = 0; i < 50 && await dataset() != 'new'; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(await dataset(), 'new');
      expect(await outbox(), isEmpty);
      await first.dispose();

      // The next start says it has the new dataset already: the server
      // doesn't ask again, so the device must remember.
      start();
      for (var i = 0; i < 50 && (await outbox()).isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      final offered = await outbox();
      expect(
        offered.map((e) => (e.tbl, e.rowId)),
        containsAll([
          ('semesters', 'sem'),
          ('courses', 'c1'),
          ('meetings', 'm1'),
        ]),
      );
      expect(offered.every((e) => e.ifAbsent), isTrue);
      expect(connections, 2);
    });

    test('a refused connection checks the session right away', () async {
      final asked = <String>[];
      server.listen((request) async {
        asked.add(request.uri.path);
        request.response.statusCode = HttpStatus.unauthorized;
        await request.response.close();
      });
      final revoked = Completer<String>();
      engine = SyncEngine(
        db: db,
        repo: repo,
        recorder: recorder,
        session: const Session(token: 'token', userId: 'dev:test'),
        watchLifecycle: false,
        socketUri: Uri.parse('ws://127.0.0.1:${server.port}/v1/sync'),
        onSessionRevoked: revoked.complete,
      )..start();
      // Before, only the third failed attempt asked (after about 3 s).
      expect(
        await revoked.future.timeout(const Duration(seconds: 2)),
        'session check answered 401',
      );
      expect(asked, ['/v1/sync', '/v1/auth/renew']);
    });

    test('changes stay queued until the time the server gives', () async {
      final retryAt = DateTime.now().add(const Duration(hours: 1));
      server.listen((request) async {
        connections++;
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen((data) {
          final message = jsonDecode(data as String) as Map<String, Object?>;
          socket.add(
            jsonEncode(switch (message['t']) {
              'hello' => {
                't': 'changes',
                'rows': const [],
                'upto': 0,
                'more': false,
                'clock': null,
                'catchUp': true,
              },
              _ => {
                't': 'error',
                'code': 'quota',
                'message': 'Storage unavailable',
                'retryAt': retryAt.millisecondsSinceEpoch,
              },
            }),
          );
        });
      });
      await repo.setMeetingNumbers(false);

      final state = await held(start());
      expect(state.phase, SyncPhase.offline);
      expect(state.pending, 1);
      // At the reset, plus up to 5 minutes so devices don't all come back
      // at once.
      expect(
        state.heldUntil!.difference(retryAt).inSeconds,
        inInclusiveRange(-1, 5 * 60 + 1),
      );
      expect(await outbox(), hasLength(1));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(connections, 1);
    });

    test('a message that fails to apply doesn\'t stop sync', () async {
      final pushes = <Object?>[];
      server.listen((request) async {
        connections++;
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen((data) {
          final message = jsonDecode(data as String) as Map<String, Object?>;
          switch (message['t']) {
            case 'hello':
              // The first catch-up carries a row this app can't read.
              socket.add(
                jsonEncode({
                  't': 'changes',
                  'rows': connections == 1
                      ? [
                          {'tbl': 'courses', 'id': 42, 'data': 'broken'},
                        ]
                      : const [],
                  'upto': 0,
                  'more': false,
                  'clock': null,
                  'catchUp': true,
                }),
              );
            case 'push':
              pushes.add(message['changes']);
              socket.add(
                jsonEncode({
                  't': 'ack',
                  'batchId': message['batchId'],
                  'rejected': const [],
                  'rows': const [],
                  'clock': null,
                }),
              );
          }
        });
      });
      await repo.setMeetingNumbers(false);
      final engine = start();
      await engine.states
          .firstWhere((s) => s.phase == SyncPhase.synced && s.pending == 0)
          .timeout(const Duration(seconds: 10));
      // It reconnected and caught up again, then pushed.
      expect(connections, 2);
      expect(pushes, hasLength(1));
      expect(await outbox(), isEmpty);
    });

    test('"Sync now" while connecting opens only one connection', () async {
      server.listen((request) async {
        connections++;
        await Future<void>.delayed(const Duration(milliseconds: 200));
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen((_) {});
      });
      final engine = start();
      engine.syncNow();
      engine.syncNow();
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(connections, 1);
    });

    test('a refused connection backs off instead of retrying', () async {
      server.listen((request) {
        connections++;
        request.response
          ..statusCode = HttpStatus.serviceUnavailable
          ..close();
      });
      final state = await held(start());
      final wait = state.heldUntil!.difference(DateTime.now());
      expect(wait.inSeconds, inInclusiveRange(55, 70));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(connections, 1);
    });
  });

  group('after an update to a newer schema', () {
    late HttpServer server;
    SyncEngine? engine;

    SyncEngine start() => engine = SyncEngine(
      db: db,
      repo: repo,
      recorder: recorder,
      session: const Session(token: 'token', userId: 'dev:test'),
      watchLifecycle: false,
      socketUri: Uri.parse('ws://127.0.0.1:${server.port}/v1/sync'),
    )..start();

    Future<String?> meta(String key) async => (await (db.select(
      db.syncMeta,
    )..where((m) => m.key.equals(key))).getSingleOrNull())?.value;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    });
    tearDown(() async {
      await engine?.dispose();
      engine = null;
      await server.close(force: true);
    });

    test(
      'rows the older version dropped come back with one full download',
      () async {
        // Synced up to 50 by a version that didn't know the practice meeting
        // (a table or field it dropped), before downloadedAtSchema existed.
        for (final (key, value) in [('lastVersion', '50'), ('dataset', 'd')]) {
          await db
              .into(db.syncMeta)
              .insert(SyncMetaCompanion.insert(key: key, value: value));
        }
        final sinces = <Object?>[];
        final caughtUp = StreamController<void>.broadcast();
        server.listen((request) async {
          final socket = await WebSocketTransformer.upgrade(request);
          socket.listen((data) async {
            final message = jsonDecode(data as String) as Map<String, Object?>;
            if (message['t'] != 'hello') return; // Pushes stay unanswered.
            final since = message['since'];
            sinces.add(since);
            // The first full download is cut short; the second finishes.
            final cut = since == 0 && sinces.where((s) => s == 0).length == 1;
            socket.add(
              jsonEncode({
                't': 'changes',
                'rows': [
                  if (since == 0)
                    {
                      'tbl': 'meetings',
                      'id': 'm2',
                      'data': _row(practice.toRow()),
                    },
                ],
                'upto': cut ? 10 : 50,
                'more': cut,
                'clock': null,
                'catchUp': true,
                'dataset': 'd',
              }),
            );
            if (!cut) caughtUp.add(null);
          });
        });
        Future<void> waitFor(bool Function() done) async {
          for (var i = 0; i < 100 && !done(); i++) {
            await Future<void>.delayed(const Duration(milliseconds: 20));
          }
        }

        // Cut short: nothing is remembered, so the next start begins again.
        final first = start();
        await waitFor(() => sinces.isNotEmpty);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await first.dispose();
        expect(await meta('downloadedAtSchema'), isNull);

        // Complete: the dropped meeting is here, and that's remembered.
        final done = caughtUp.stream.first;
        final second = start();
        await done.timeout(const Duration(seconds: 5));
        await waitFor(() => false); // Let the catch-up's writes finish.
        await second.dispose();
        expect((await meetingRow('m2')).courseId, 'c1');
        expect(
          await meta('downloadedAtSchema'),
          '${AppDatabase.currentVersion}',
        );
        expect(await meta('lastVersion'), '50');

        // From then on, catch-up starts at the cursor again.
        start();
        await waitFor(() => sinces.length == 3);
        expect(sinces, [0, 0, 50]);
        await caughtUp.close();
      },
    );
  });

  group('sessions that don\'t count (database v4)', () {
    // A marked session as v2.0.0-beta.10 and older store and send it.
    Map<String, Object?> older(String date) =>
        _row(
            SessionOverrideRow(
              id: sessionId('m1', LocalDate.parse(date)),
              deleted: false,
              updatedAt: 0,
              meetingId: 'm1',
              originalDate: date,
              status: 'attended',
              notes: '',
              excluded: false,
              subject: '',
            ),
          )
          ..remove('excluded')
          ..remove('subject');

    Future<SessionOverrideRow> overrideRow(String date) =>
        (db.select(db.sessionOverrides)..where(
              (o) => o.id.equals(sessionId('m1', LocalDate.parse(date))),
            ))
            .getSingle();

    test('sessions saved by older app versions still load and count', () async {
      await SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'session_overrides',
          'id': sessionId('m1', LocalDate.parse('2026-10-18')),
          'data': older('2026-10-18'),
        },
      ], cursor: null);
      await repo.importRows({
        'session_overrides': [older('2026-10-25')],
      });
      expect((await overrideRow('2026-10-18')).excluded, isFalse);
      expect((await overrideRow('2026-10-25')).status, 'attended');
    });

    test('leaving a session out syncs only that field', () async {
      final first = (await _sessions(repo)).first;
      await repo.setStatus(first, AttendanceStatus.attended);
      final before = (await outbox()).length;
      await repo.setExcluded(first, excluded: true);
      final entries = await outbox();
      expect(entries, hasLength(before + 1));
      expect(jsonDecode(entries.last.patch), {'excluded': true});
      final session = (await _sessions(repo)).first;
      expect(
        (session.excluded, session.status),
        (true, AttendanceStatus.attended),
      );
    });
  });

  group('short names and contacts (database v3, v5)', () {
    // A course as v2.0.0-beta.3 and older store and send it.
    Map<String, Object?> older(String id, String name) =>
        _row(CourseInfo(id: id, semesterId: 'sem', name: name).toRow())
          ..remove('shortName')
          ..remove('contacts');

    test('courses saved by older app versions still load', () async {
      // Synced from a device that doesn't know short names yet,
      await SyncEngine.applyServerRows(db, repo, [
        {'tbl': 'courses', 'id': 'c2', 'data': older('c2', 'Physics')},
      ], cursor: null);
      // in a backup file,
      await repo.importRows({
        'courses': [older('c3', 'Chemistry')],
      });
      expect((await courseRow('c2')).shortName, '');
      expect((await courseRow('c2')).contacts, '[]');
      expect((await courseRow('c3')).name, 'Chemistry');
      // and in an automatic backup taken before the update.
      final snapshot = await repo.exportRows(includeDeleted: true);
      await repo.saveCourse(
        const CourseInfo(id: 'c1', semesterId: 'sem', name: 'Renamed'),
        meetings: const [lecture],
        requirements: const [],
      );
      await repo.restoreAll({
        ...snapshot,
        'courses': [
          for (final c in snapshot['courses']!)
            {...c}
              ..remove('shortName')
              ..remove('contacts'),
        ],
      });
      expect((await courseRow('c1')).name, 'Calculus');
    });

    test('"never recorded" syncs as one field, and older versions, backups '
        'and automatic backups load without it', () async {
      const off = MeetingRule(
        id: 'm1',
        courseId: 'c1',
        type: SessionType.lecture,
        kind: MeetingKind.weekly,
        weekday: DateTime.sunday,
        startMin: 600,
        endMin: 720,
        notRecorded: true,
      );
      Future<MeetingRow> row(String id) =>
          (db.select(db.meetings)..where((m) => m.id.equals(id))).getSingle();
      Map<String, Object?> older(Map<String, Object?> json) =>
          {...json}..remove('notRecorded');
      final start = (await row('m1')).toJson();

      // Turned on here: only that field goes out.
      await repo.saveCourse(
        course,
        meetings: const [off],
        requirements: const [],
        base: const CourseBase(
          course: course,
          meetings: [lecture],
          requirements: [],
        ),
      );
      expect((await row('m1')).notRecorded, isTrue);
      expect(
        [for (final e in await outbox()) jsonDecode(e.patch)],
        [
          {'notRecorded': true},
        ],
      );
      await db.delete(db.outbox).go();

      // From another device, on and off.
      for (final on in [false, true]) {
        await SyncEngine.applyServerRows(db, repo, [
          {
            'tbl': 'meetings',
            'id': 'm1',
            'data': {...start, 'notRecorded': on},
          },
        ], cursor: null);
        expect((await row('m1')).notRecorded, on);
      }

      // A device with 2.5.0-beta sends meetings without it,
      await SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'meetings',
          'id': 'm2',
          'data': older({...start, 'id': 'm2'}),
        },
      ], cursor: null);
      expect((await row('m2')).notRecorded, isFalse);
      // and so do its backups,
      await repo.importRows({
        'meetings': [
          older({...start, 'id': 'm3'}),
        ],
      });
      expect((await row('m3')).notRecorded, isFalse);
      // and an automatic backup from before the update. One made now has it.
      final snapshot = await repo.exportRows(includeDeleted: true);
      await repo.restoreAll({
        ...snapshot,
        'meetings': [for (final m in snapshot['meetings']!) older(m)],
      });
      expect((await row('m1')).notRecorded, isFalse);
      await repo.restoreAll(snapshot);
      expect((await row('m1')).notRecorded, isTrue);
    });

    test('a short name syncs like any other field', () async {
      await repo.saveCourse(
        const CourseInfo(
          id: 'c1',
          semesterId: 'sem',
          name: 'Calculus',
          lecturer: 'Dr. Cohen',
          shortName: 'Calc',
        ),
        meetings: const [lecture],
        requirements: const [],
        base: CourseBase(
          course: course,
          meetings: const [lecture],
          requirements: const [],
        ),
      );
      expect(
        [for (final e in await outbox()) jsonDecode(e.patch)],
        [
          {'shortName': 'Calc'},
        ],
      );
    });

    test('the editor keeps a short name set on another device', () async {
      final base = CourseBase(
        course: course,
        meetings: const [lecture],
        requirements: const [],
      );
      await SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'courses',
          'id': 'c1',
          'data': {...(await courseRow('c1')).toJson(), 'shortName': 'Calc'},
        },
      ], cursor: null);
      await repo.saveCourse(
        const CourseInfo(
          id: 'c1',
          semesterId: 'sem',
          name: 'Calculus 1',
          lecturer: 'Dr. Cohen',
        ),
        meetings: const [lecture],
        requirements: const [],
        base: base,
      );
      final row = await courseRow('c1');
      expect(row.name, 'Calculus 1');
      expect(row.shortName, 'Calc');
    });
  });

  group('meeting history', () {
    Future<SessionOverrideRow?> overrideRow(String id) => (db.select(
      db.sessionOverrides,
    )..where((o) => o.id.equals(id))).getSingleOrNull();

    Future<void> mark(String date, AttendanceStatus status) =>
        repo.setStatusFor(
          meetingId: 'm1',
          originalDate: LocalDate.parse(date),
          status: status,
        );

    const monday = MeetingRule(
      id: 'm1',
      courseId: 'c1',
      type: SessionType.lecture,
      kind: MeetingKind.weekly,
      weekday: DateTime.monday,
      startMin: 600,
      endMin: 720,
    );
    const base = CourseBase(
      course: course,
      meetings: [lecture],
      requirements: [],
    );

    test('"All weeks": marks move to the new day of their week', () async {
      await mark('2026-10-18', AttendanceStatus.attended);
      await repo.setSessionNotes(
        (await _sessions(repo)).firstWhere((o) => o.id == 'm1_20261018'),
        'Chapter 1',
      );
      await repo.saveCourse(
        course,
        meetings: const [monday],
        requirements: const [],
        base: base,
        historyMoves: const [
          HistoryMove(
            fromMeetingId: 'm1',
            toMeetingId: 'm1',
            toWeekday: DateTime.monday,
            weekStart: DateTime.sunday,
          ),
        ],
      );
      final moved = await overrideRow('m1_20261019');
      expect(moved?.status, 'attended');
      expect(moved?.notes, 'Chapter 1');
      expect(moved?.deleted, isFalse);
      expect((await overrideRow('m1_20261018'))?.deleted, isTrue);
      final first = (await _sessions(repo)).first;
      expect(
        (first.date.toIso(), first.status),
        ('2026-10-19', AttendanceStatus.attended),
      );
    });

    test('"From this week on": later records move to the new meeting, '
        'earlier ones stay', () async {
      await mark('2026-10-18', AttendanceStatus.attended);
      await mark('2026-11-01', AttendanceStatus.canceled);
      await repo.saveCourse(
        course,
        meetings: const [lecture],
        requirements: const [],
        base: base,
        historyMoves: [
          HistoryMove(
            fromMeetingId: 'm1',
            toMeetingId: 'm9',
            toWeekday: DateTime.monday,
            weekStart: DateTime.sunday,
            from: LocalDate.parse('2026-11-01'),
          ),
        ],
      );
      expect((await overrideRow('m1_20261018'))?.deleted, isFalse);
      expect((await overrideRow('m1_20261101'))?.deleted, isTrue);
      final moved = await overrideRow('m9_20261102');
      expect((moved?.meetingId, moved?.status), ('m9', 'canceled'));
    });

    test('a session already marked on the new day keeps its mark', () async {
      await mark('2026-10-18', AttendanceStatus.missed);
      // "Doesn't count toward attendance" moves with it: a bool has no empty
      // value for the merge to fill in.
      await repo.setExcluded(
        (await _sessions(repo)).firstWhere((o) => o.id == 'm1_20261018'),
        excluded: true,
      );
      await repo.setStatusFor(
        meetingId: 'm1',
        originalDate: LocalDate.parse('2026-10-19'),
        status: AttendanceStatus.attended,
      );
      await repo.setSessionNotes(
        (await _sessions(repo)).firstWhere((o) => o.id == 'm1_20261018'),
        'From the old day',
      );
      await repo.saveCourse(
        course,
        meetings: const [monday],
        requirements: const [],
        base: base,
        historyMoves: const [
          HistoryMove(
            fromMeetingId: 'm1',
            toMeetingId: 'm1',
            toWeekday: DateTime.monday,
            weekStart: DateTime.sunday,
          ),
        ],
      );
      final kept = await overrideRow('m1_20261019');
      expect((kept?.status, kept?.notes), ('attended', 'From the old day'));
      expect(kept?.excluded, isTrue);
    });

    test('marking a session whose record was deleted brings it back', () async {
      await mark('2026-10-18', AttendanceStatus.attended);
      await SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'session_overrides',
          'id': 'm1_20261018',
          'data': {'id': 'm1_20261018', 'deleted': true},
        },
      ], cursor: null);
      await mark('2026-10-18', AttendanceStatus.missed);
      final row = await overrideRow('m1_20261018');
      expect((row?.deleted, row?.status), (false, 'missed'));
    });
  });

  group('rows this version can\'t read', () {
    test('are skipped instead of hiding the semester', () async {
      await SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'semesters',
          'id': 'bad',
          'data': {
            ..._row(semester.toRow()),
            'id': 'bad',
            'startDate': '2026-02-30',
          },
        },
        {
          'tbl': 'session_overrides',
          'id': 'm1_x',
          'data': {
            'id': 'm1_x',
            'deleted': false,
            'meetingId': 'm1',
            'originalDate': 'soon',
            'notes': '',
          },
        },
      ], cursor: null);
      expect([for (final s in await repo.semesters()) s.id], ['sem']);
      final data = await repo.loadSemesterData('sem');
      expect(data?.courses.single.id, 'c1');
      expect(data?.overrides, isEmpty);
    });

    test('are left out of an import, and counted', () async {
      final tables = {
        'no_class_ranges': [
          {
            'id': 'nc1',
            'semesterId': 'sem',
            'startDate': 'next week',
            'endDate': '2026-11-01',
          },
          _row(
            NoClassRange(
              id: 'nc2',
              semesterId: 'sem',
              start: semester.start,
              end: semester.start,
            ).toRow(),
          ),
        ],
        'courses': [
          {'id': 'c3', 'semesterId': 'sem', 'name': 42},
        ],
      };
      final preview = await repo.previewImport(tables);
      expect((preview.noClassDays, preview.skipped), (true, 2));
      expect(preview.courses, isEmpty);
      await repo.importRows(tables);
      final ranges = await db.select(db.noClassRanges).get();
      expect([for (final r in ranges) r.id], ['nc2']);
    });
  });

  group('when a row was deleted (Recently deleted)', () {
    Future<int> deletedAt(String id) async => (await courseRow(id)).updatedAt;

    test('a row that arrives deleted on a fresh device is not "just '
        'deleted"', () async {
      await SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'courses',
          'id': 'old',
          'data': {
            ..._row(
              const CourseInfo(
                id: 'old',
                semesterId: 'sem',
                name: 'Deleted long ago',
              ).toRow(),
            ),
            'deleted': true,
          },
        },
      ], cursor: null);
      expect(await deletedAt('old'), 0);
      expect(await repo.recentlyDeleted(), isEmpty);
    });

    test('a delete from another device is listed; resending it keeps its '
        'time', () async {
      Future<void> receiveDeleted() => SyncEngine.applyServerRows(db, repo, [
        {
          'tbl': 'courses',
          'id': 'c1',
          'data': {..._row(course.toRow()), 'deleted': true},
        },
      ], cursor: null);
      await receiveDeleted();
      final at = await deletedAt('c1');
      expect(at, greaterThan(0));
      expect([for (final d in await repo.recentlyDeleted()) d.id], ['c1']);
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await receiveDeleted();
      expect(await deletedAt('c1'), at);
    });
  });

  test(
    'buttons of test notifications and Watch later change nothing',
    () async {
      NotificationResponse press(
        Map<String, Object?> payload, {
        String action = 'attended',
      }) => NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: action,
        payload: jsonEncode({
          'kind': 'after',
          'meeting': 'm1',
          'date': '2026-10-18',
          ...payload,
        }),
      );
      expect(await markFromNotification(press({'test': true}), repo), isFalse);
      expect(await db.select(db.sessionOverrides).get(), isEmpty);
      // Nor does Watch later, on a real one too.
      expect(
        await markFromNotification(press({}, action: 'watch_later'), repo),
        isFalse,
      );
      expect(await db.select(db.sessionOverrides).get(), isEmpty);
      // A notification shown before the update still has Missed.
      expect(
        await markFromNotification(press({}, action: 'missed'), repo),
        isTrue,
      );
      expect(
        (await db.select(db.sessionOverrides).get()).single.status,
        'missed',
      );
      // The same button on a real reminder marks the session.
      expect(await markFromNotification(press({}), repo), isTrue);
      expect(
        (await db.select(db.sessionOverrides).get()).single.status,
        'attended',
      );
    },
  );
}

Map<String, Object?> _row(DataClass row) => row.toJson()..remove('updatedAt');

/// The semester's sessions, as the app shows them.
Future<List<Occurrence>> _sessions(ScheduleRepository repo) async {
  final data = (await repo.loadSemesterData('sem'))!;
  return OccurrenceEngine.expand(
    semester: data.semester,
    meetings: data.meetings,
    overrides: data.overrides,
    noClassRanges: data.noClassRanges,
  ).all;
}
