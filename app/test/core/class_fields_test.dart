// Every per-class field (a column of session_overrides: the mark, the note,
// the links, a one-week move, "counts toward attendance", and any column added
// later) survives each change that moves classes, on this device and on
// another one through sync. The fields are read from the table itself, so a
// new one fails the first test until it has sample values below, and then
// every move checks it.
import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/core/sync/sync_engine.dart';
import 'package:leccheck/core/sync/sync_recorder.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/occurrence.dart';
import 'package:leccheck/domain/occurrence_engine.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Columns that say which class a record is, or are sync's bookkeeping.
const _keys = {'id', 'meetingId', 'originalDate', 'deleted', 'updatedAt'};

/// Two values of each per-class field, neither of them its default. A field
/// with one possible non-default value (a bool) gives it twice.
const _samples = <String, (Object, Object)>{
  'status': ('attended', 'watched'),
  'notes': ('Chapter 1', 'Chapter 2'),
  'recordingUrl': ('https://example.com/mine', 'https://example.com/theirs'),
  'recordingFound': ('https://example.com/found', 'https://example.com/other'),
  'movedDate': ('2026-10-20', '2026-10-21'),
  'movedStartMin': (480, 900),
  'movedEndMin': (540, 960),
  'movedLocation': ('Room 2', 'Room 3'),
  'excluded': (true, true),
  'subject': ('Limits', 'Derivatives'),
};

/// Fields a one-week move (Week's "This week only", the session's Move)
/// sets itself.
const _moveFields = {
  'movedDate',
  'movedStartMin',
  'movedEndMin',
  'movedLocation',
};

final Map<String, Object?> _first = {
  for (final MapEntry(:key, value: (a, _)) in _samples.entries) key: a,
};
final Map<String, Object?> _second = {
  for (final MapEntry(:key, value: (_, b)) in _samples.entries) key: b,
};

/// Every per-class field with the value a new record starts with, from a
/// record the app makes itself: a column added later is in it.
Future<Map<String, Object?>> _defaults() async {
  final db = AppDatabase(NativeDatabase.memory());
  try {
    await ScheduleRepository(db).setStatusFor(
      meetingId: 'm1',
      originalDate: LocalDate.parse('2026-10-18'),
      status: null,
    );
    final row = await db.select(db.sessionOverrides).getSingle();
    return row.toJson()..removeWhere((k, _) => _keys.contains(k));
  } finally {
    await db.close();
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Map<String, Object?> defaults;
  late SharedPreferencesWithCache prefs;
  late AppDatabase db;
  late ScheduleRepository repo;

  /// The server's rows ('table/id' to the row), from this device's pushes
  /// and from [receive].
  late Map<String, Map<String, Object?>> server;

  final semester = SemesterInfo(
    id: 'sem',
    name: 'Semester A',
    start: LocalDate.parse('2026-10-18'),
    end: LocalDate.parse('2027-01-22'),
  );
  const course = CourseInfo(id: 'c1', semesterId: 'sem', name: 'Calculus');
  const sunday = MeetingRule(
    id: 'm1',
    courseId: 'c1',
    type: SessionType.lecture,
    kind: MeetingKind.weekly,
    weekday: DateTime.sunday,
    startMin: 600,
    endMin: 720,
  );
  final monday = sunday.movedTo(
    weekday: DateTime.monday,
    startMin: 600,
    endMin: 720,
  );
  const base = CourseBase(course: course, meetings: [sunday], requirements: []);

  setUpAll(() async => defaults = await _defaults());

  /// Sends this device's outbox to [server], merged as the server does.
  Future<void> push() async {
    for (final p in await (db.select(
      db.outbox,
    )..orderBy([(o) => OrderingTerm.asc(o.seq)])).get()) {
      final row = server.putIfAbsent('${p.tbl}/${p.rowId}', () => {});
      final patch = Map<String, Object?>.from(jsonDecode(p.patch) as Map);
      if (p.ifAbsent) {
        for (final e in patch.entries) {
          row.putIfAbsent(e.key, () => e.value);
        }
      } else {
        row.addAll(patch);
      }
    }
    await db.delete(db.outbox).go();
  }

  List<Map<String, Object?>> serverRows() => [
    for (final MapEntry(:key, :value) in server.entries)
      {'tbl': key.split('/').first, 'id': value['id'], 'data': value},
  ];

  /// A record of the class on [date] of [meetingId] with [values], as
  /// another device marked it: on the server and here.
  Future<void> receive(
    String meetingId,
    String date,
    Map<String, Object?> values,
  ) async {
    final id = sessionId(meetingId, LocalDate.parse(date));
    final row = {
      ...defaults,
      'id': id,
      'meetingId': meetingId,
      'originalDate': date,
      'deleted': false,
      ...values,
    };
    server['session_overrides/$id'] = row;
    await SyncEngine.applyServerRows(db, repo, [
      {'tbl': 'session_overrides', 'id': id, 'data': row},
    ], cursor: null);
  }

  Future<SessionOverrideRow?> record(String meetingId, String date) =>
      (db.select(db.sessionOverrides)..where(
            (o) => o.id.equals(sessionId(meetingId, LocalDate.parse(date))),
          ))
          .getSingleOrNull();

  /// The record of that class is live and has [values] in every per-class
  /// field but [except].
  Future<void> expectClass(
    String meetingId,
    String date,
    Map<String, Object?> values, {
    Set<String> except = const {},
  }) async {
    final row = await record(meetingId, date);
    expect(row?.deleted, isFalse, reason: '$meetingId on $date: no record');
    final json = row!.toJson();
    expect(
      {
        for (final f in defaults.keys)
          if (!except.contains(f)) f: json[f],
      },
      {
        for (final f in defaults.keys)
          if (!except.contains(f)) f: values[f],
      },
      reason: '$meetingId on $date',
    );
  }

  Future<void> expectGone(String meetingId, String date) async {
    expect((await record(meetingId, date))?.deleted, isTrue);
  }

  /// A device that downloads the account now has every row, every field,
  /// as this one.
  Future<void> expectSameOnAnotherDevice() async {
    await push();
    final other = AppDatabase(NativeDatabase.memory());
    try {
      final otherRepo = ScheduleRepository(other);
      await SyncEngine.applyServerRows(
        other,
        otherRepo,
        serverRows(),
        cursor: null,
      );
      expect(
        await otherRepo.exportRows(includeDeleted: true),
        await repo.exportRows(includeDeleted: true),
      );
    } finally {
      await other.close();
    }
  }

  Future<Occurrence> session(String id) async {
    final data = (await repo.loadSemesterData('sem'))!;
    return OccurrenceEngine.expand(
      semester: data.semester,
      meetings: data.meetings,
      overrides: data.overrides,
      noClassRanges: data.noClassRanges,
    ).all.firstWhere((o) => o.id == id);
  }

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    db = AppDatabase(NativeDatabase.memory());
    repo = ScheduleRepository(db)
      ..recorder = SyncRecorder(db: db, prefs: prefs);
    server = {};
    await repo.saveSemester(semester);
    await repo.saveCourse(course, meetings: [sunday], requirements: const []);
    await push();
  });

  tearDown(() => db.close());

  test('every per-class field has two sample values', () {
    expect(
      _samples.keys.toSet(),
      defaults.keys.toSet(),
      reason:
          'A per-class field was added or removed: give each one two values '
          'in _samples, so every move below checks it.',
    );
    for (final MapEntry(:key, value: (a, b)) in _samples.entries) {
      expect([a, b], everyElement(isNot(defaults[key])), reason: key);
    }
  });

  test(
    'course editor, "All weeks": each class moves with every field',
    () async {
      await receive('m1', '2026-10-18', _first);
      await repo.saveCourse(
        course,
        meetings: [monday],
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
      await expectClass('m1', '2026-10-19', _first);
      await expectGone('m1', '2026-10-18');
      await expectSameOnAnotherDevice();
    },
  );

  test('course editor, "From this week on": later classes move to the new '
      'meeting with every field, earlier ones stay', () async {
    await receive('m1', '2026-10-18', _first);
    await receive('m1', '2026-11-01', _second);
    final ended = MeetingRule(
      id: 'm1',
      courseId: 'c1',
      type: SessionType.lecture,
      kind: MeetingKind.weekly,
      weekday: DateTime.sunday,
      startMin: 600,
      endMin: 720,
      validUntil: LocalDate.parse('2026-10-31'),
    );
    final continues = MeetingRule(
      id: 'm9',
      courseId: 'c1',
      type: SessionType.lecture,
      kind: MeetingKind.weekly,
      weekday: DateTime.monday,
      startMin: 600,
      endMin: 720,
      validFrom: LocalDate.parse('2026-11-01'),
    );
    await repo.saveCourse(
      course,
      meetings: [ended, continues],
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
    await expectClass('m1', '2026-10-18', _first);
    await expectClass('m9', '2026-11-02', _second);
    await expectGone('m1', '2026-11-01');
    await expectSameOnAnotherDevice();
  });

  test('Week, dragged to another day every week, and Undo: every field '
      'goes there and back', () async {
    await receive('m1', '2026-10-18', _first);
    await repo.moveMeeting(sunday, monday, weekStart: DateTime.sunday);
    await expectClass('m1', '2026-10-19', _first);
    await expectGone('m1', '2026-10-18');
    await expectSameOnAnotherDevice();

    await repo.moveMeeting(monday, sunday, weekStart: DateTime.sunday);
    await expectClass('m1', '2026-10-18', _first);
    await expectGone('m1', '2026-10-19');
    await expectSameOnAnotherDevice();
  });

  test('onto a record with nothing in it: every field is filled in', () async {
    await receive('m1', '2026-10-18', _first);
    await receive('m1', '2026-10-19', defaults);
    await repo.moveMeeting(sunday, monday, weekStart: DateTime.sunday);
    await expectClass('m1', '2026-10-19', _first);
    await expectGone('m1', '2026-10-18');
    await expectSameOnAnotherDevice();
  });

  test('onto a record of its own: it keeps every field', () async {
    await receive('m1', '2026-10-18', _first);
    await receive('m1', '2026-10-19', _second);
    await repo.moveMeeting(sunday, monday, weekStart: DateTime.sunday);
    await expectClass('m1', '2026-10-19', _second);
    await expectGone('m1', '2026-10-18');
    await expectSameOnAnotherDevice();
  });

  test('moved for one week, and back: every other field stays', () async {
    await receive('m1', '2026-10-18', _first);
    await repo.moveSession(
      await session('m1_20261018'),
      date: LocalDate.parse('2026-10-22'),
      startMin: 660,
      endMin: 780,
      location: 'Room 4',
    );
    await expectClass('m1', '2026-10-18', _first, except: _moveFields);
    expect(
      (await record('m1', '2026-10-18'))!.toJson(),
      containsPair('movedDate', '2026-10-22'),
    );
    await expectSameOnAnotherDevice();

    await repo.resetSessionMove(await session('m1_20261018'));
    await expectClass('m1', '2026-10-18', {
      ..._first,
      for (final f in _moveFields) f: null,
    });
    await expectSameOnAnotherDevice();
  });
}
