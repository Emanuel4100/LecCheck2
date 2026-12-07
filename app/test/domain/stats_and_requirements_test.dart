import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/domain/attendance_stats.dart';
import 'package:leccheck/domain/occurrence.dart';
import 'package:leccheck/domain/requirements.dart';
import 'package:leccheck/domain/schedule_types.dart';

import 'helpers.dart';

const _a = AttendanceStatus.attended;
const _w = AttendanceStatus.watched;
const _r = AttendanceStatus.summary;
const _m = AttendanceStatus.missed;
const _s = AttendanceStatus.skipped;
const _c = AttendanceStatus.canceled;
const _p = AttendanceStatus.pending;

void main() {
  final now = DateTime(2026, 11, 3, 11, 0); // Tuesday, 11:00

  group('StatusCounts', () {
    test('progress = present / (present + missed)', () {
      final counts = StatusCounts.of([
        occ(date: '2026-10-18', status: _a),
        occ(date: '2026-10-19', status: _w),
        occ(date: '2026-10-20', status: _m),
        occ(date: '2026-10-21', status: _s),
        occ(date: '2026-10-22', status: _c),
        occ(date: '2026-10-23'),
      ]);
      expect(counts.present, 2);
      expect(counts.decided, 3);
      expect(counts.progress, closeTo(2 / 3, 1e-9));
      expect(counts.total, 6);
      expect(StatusCounts().progress, isNull);
    });

    test('a read summary is present, like a watched recording', () {
      final counts = StatusCounts.of([
        occ(date: '2026-10-18', status: _r),
        occ(date: '2026-10-19', status: _m),
      ]);
      expect((counts.present, counts.decided), (1, 2));
      expect(AttendanceStatus.fromKey('summary'), _r);
    });

    test('the attended number leaves recordings and summaries out', () {
      final counts = StatusCounts.of([
        occ(date: '2026-10-18', status: _a),
        occ(date: '2026-10-19', status: _w),
        occ(date: '2026-10-20', status: _r),
        occ(date: '2026-10-21', status: _m),
        occ(date: '2026-10-22', status: _s),
      ]);
      expect((counts.attended, counts.caughtUp, counts.decided), (1, 2, 4));
      expect(counts.attendedProgress, 0.25);
      expect(counts.progress, 0.75);
      expect(StatusCounts().attendedProgress, isNull);
    });

    test('sessions that don\'t count are left out, whatever their status', () {
      final counts = StatusCounts.of([
        occ(date: '2026-10-18', status: _a),
        occ(date: '2026-10-19', status: _m, excluded: true),
        occ(date: '2026-10-20', status: _a, excluded: true),
      ]);
      expect((counts.present, counts.decided, counts.total), (1, 1, 1));
      expect(counts.progress, 1);
    });
  });

  test(
    'needs marking: started + pending, newest first, includes in progress',
    () {
      final sessions = [
        occ(date: '2026-11-01'),
        occ(date: '2026-11-02', status: _a),
        occ(date: '2026-11-03'), // 10:00–12:00, in progress at 11:00
        occ(date: '2026-11-04'), // future
        occ(date: '2026-10-25', status: _c),
      ]..sort((a, b) => a.date.compareTo(b.date));
      final queue = AttendanceStats.needsMarking(sessions, now);
      expect(queue.map((o) => o.date.toIso()), ['2026-11-03', '2026-11-01']);
    },
  );

  test('catch-up lists missed sessions with a recording', () {
    final sessions = [
      occ(date: '2026-10-18', status: _m, recordingUrl: 'https://rec/1'),
      occ(date: '2026-10-19', status: _m),
      occ(date: '2026-10-20', status: _w, recordingUrl: 'https://rec/2'),
    ];
    expect(AttendanceStats.catchUp(sessions), hasLength(1));
  });

  test('groups started sessions by type', () {
    final sessions = [
      occ(date: '2026-10-18', status: _a),
      occ(date: '2026-10-26', status: _a, type: SessionType.lab),
      occ(date: '2026-12-01', type: SessionType.lab), // future
    ];
    final byType = AttendanceStats.byType(sessions, now);
    expect(byType[SessionType.lab]!.total, 1);
    expect(byType[SessionType.lecture]!.present, 1);
  });

  test('the semester bar splits pending into not marked and to come', () {
    final bar = AttendanceStats.semesterBar([
      occ(date: '2026-10-18', status: _a),
      occ(date: '2026-10-19', status: _w),
      occ(date: '2026-10-20'), // not marked
      occ(date: '2026-11-03'), // in progress: not marked
      occ(date: '2026-11-04'), // to come
      occ(date: '2026-11-05', status: _s), // skipped ahead
      occ(date: '2026-10-21', status: _c), // canceled: not in the bar
      occ(date: '2026-10-22', status: _m, excluded: true), // doesn't count
    ], now);
    expect((bar.marked[_a], bar.marked[_w], bar.marked[_s]), (1, 1, 1));
    expect((bar.notMarked, bar.toCome, bar.total), (2, 1, 6));
    expect(bar.marked[_c] + bar.marked[_m], 0);
    expect(bar.canceled, 1);
  });

  test('a course record has every class by type, in date order', () {
    final record = AttendanceStats.record([
      occ(date: '2026-10-18', status: _a, type: SessionType.lab),
      occ(date: '2026-10-19', status: _c),
      occ(date: '2026-10-20', excluded: true),
      occ(date: '2026-10-21', type: SessionType.lab),
      occ(date: '2026-12-01'), // future
    ]);
    expect(record.keys, [SessionType.lecture, SessionType.lab]);
    expect(record[SessionType.lecture]!.map((o) => o.date.toIso()), [
      '2026-10-19',
      '2026-10-20',
      '2026-12-01',
    ]);
    expect(record[SessionType.lab], hasLength(2));
  });

  group('requirements', () {
    AttendanceRequirement req({
      int pct = 80,
      SessionType? type,
      bool rec = false,
    }) => AttendanceRequirement(
      id: 'r1',
      courseId: 'c1',
      minPercent: pct,
      type: type,
      recordingsCount: rec,
    );

    List<Occurrence> sessionsWith(List<AttendanceStatus> statuses) => [
      for (var i = 0; i < statuses.length; i++)
        occ(
          date: '2026-11-${(i + 1).toString().padLeft(2, '0')}',
          status: statuses[i],
        ),
    ];

    test('slack = total - ceil(total × pct) - absences', () {
      // 10 sessions, 80% → 8 required, 2 absences allowed.
      final p = evaluateRequirement(
        req(),
        sessionsWith([_a, _a, _m, _p, _p, _p, _p, _p, _p, _p]),
      );
      expect((p.total, p.required, p.absences, p.remaining), (10, 8, 1, 7));
      expect(p.slack, 1);
      expect(p.state, RequirementState.warning);
    });

    test('states from on-track to failed and met', () {
      RequirementState state(List<AttendanceStatus> s) =>
          evaluateRequirement(req(), sessionsWith(s)).state;
      expect(
        state([_a, _p, _p, _p, _p, _p, _p, _p, _p, _p]),
        RequirementState.onTrack,
      );
      expect(
        state([_m, _s, _p, _p, _p, _p, _p, _p, _p, _p]),
        RequirementState.atRisk,
      );
      expect(
        state([_m, _s, _m, _p, _p, _p, _p, _p, _p, _p]),
        RequirementState.failed,
      );
      expect(
        state([_a, _a, _a, _a, _a, _a, _a, _a, _m, _a]),
        RequirementState.met,
      );
    });

    test(
      'canceled sessions are out of scope; recordings count only when enabled',
      () {
        final sessions = sessionsWith([_w, _w, _c, _a, _p]);
        final strict = evaluateRequirement(req(pct: 50), sessions);
        expect((strict.total, strict.absences, strict.attended), (4, 2, 1));
        expect(strict.recordingAbsences, 2);
        final lenient = evaluateRequirement(req(pct: 50, rec: true), sessions);
        expect((lenient.absences, lenient.attended), (0, 3));
        expect(lenient.recordingAbsences, 0);
      },
    );

    test('a read summary counts only when recordings count', () {
      final sessions = sessionsWith([_r, _a, _p]);
      final strict = evaluateRequirement(req(pct: 50), sessions);
      expect((strict.absences, strict.attended), (1, 1));
      final lenient = evaluateRequirement(req(pct: 50, rec: true), sessions);
      expect((lenient.absences, lenient.attended), (0, 2));
    });

    test('a session that doesn\'t count is out of scope (first lecture)', () {
      // 10 lectures at 80%, the first one doesn't count: 9 in scope, so 8
      // required and one absence allowed, whatever the first one was marked.
      final sessions = [
        occ(date: '2026-11-01', status: _m, excluded: true),
        ...sessionsWith([_a, _m, _p, _p, _p, _p, _p, _p, _p])
            .map((o) => occ(date: o.date.addDays(1).toIso(), status: o.status)),
      ];
      final p = evaluateRequirement(req(), sessions);
      expect((p.total, p.required, p.absences), (9, 8, 1));
      expect(p.slack, 0);
    });

    test('type-scoped requirement ignores other types', () {
      final sessions = [
        occ(date: '2026-11-01', status: _m, type: SessionType.practice),
        occ(date: '2026-11-02', status: _m),
      ];
      final p = evaluateRequirement(req(type: SessionType.practice), sessions);
      expect((p.total, p.absences), (1, 1));
    });
  });
}
