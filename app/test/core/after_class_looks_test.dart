import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/after_class_looks.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/occurrence.dart';
import 'package:leccheck/domain/schedule_types.dart';

/// A class on Monday 2026-11-16, 10:00–11:45, of course [course].
Occurrence _class(
  String id, {
  String course = 'c1',
  int start = 600,
  String? link,
  AttendanceStatus status = AttendanceStatus.pending,
}) => Occurrence(
  id: id,
  meetingId: 'm-$id',
  courseId: course,
  type: SessionType.lecture,
  originalDate: const LocalDate(2026, 11, 16),
  date: const LocalDate(2026, 11, 16),
  startMin: start,
  endMin: start + 105,
  location: '',
  status: status,
  explicitStatus: null,
  noClassDay: false,
  isMoved: false,
  isOneOff: false,
  number: null,
  notes: '',
  recordingUrl: link,
);

DateTime _at(int hour, int minute) => DateTime(2026, 11, 16, hour, minute);

void main() {
  group('planFor', () {
    final ends = _at(11, 45);

    test('nothing before 15 minutes; then each check in turn', () {
      final s = _class('a');
      var plan = AfterClassLooks.planFor([s], {}, _at(11, 50));
      expect(plan.due, isEmpty);
      expect(plan.next, ends.add(const Duration(minutes: 15)));

      plan = AfterClassLooks.planFor([s], {}, _at(12, 0));
      expect(plan.due.single.$2, 0);
      expect(plan.next, ends.add(const Duration(minutes: 30)));

      plan = AfterClassLooks.planFor([s], {'a': 1}, _at(12, 15));
      expect(plan.due.single.$2, 1);
      expect(plan.next, ends.add(const Duration(hours: 1)));
    });

    test('after a long absence only the latest check is due', () {
      final plan = AfterClassLooks.planFor([_class('a')], {}, _at(12, 50));
      expect(plan.due.single.$2, 2); // the 1-hour check
      expect(plan.next, ends.add(const Duration(hours: 2)));
    });

    test('long after the last check: nothing', () {
      final plan = AfterClassLooks.planFor([_class('a')], {}, _at(14, 5));
      expect(plan.due, isEmpty);
      expect(plan.next, isNull);
    });

    test('a class with a link, canceled or not over takes no look', () {
      final plan = AfterClassLooks.planFor(
        [
          _class('linked', link: 'https://example/x'),
          _class('removed', link: ''),
          _class('canceled', status: AttendanceStatus.canceled),
          _class('later', start: 13 * 60),
        ],
        {},
        _at(12, 0),
      );
      expect(plan.due, isEmpty);
      // The 13:00 class's first check.
      expect(plan.next, _at(15, 0));
    });
  });

  group('tick', () {
    late DateTime now;
    late List<Occurrence> sessions;
    late List<String> looked;
    late bool on;
    late bool busy;

    AfterClassLooks looks() => AfterClassLooks(
      sessions: () async => sessions,
      look: (course) async {
        if (busy) return false;
        looked.add(course);
        return true;
      },
      enabled: () => on,
      clock: () => now,
    );

    setUp(() {
      now = _at(12, 0);
      sessions = [_class('a'), _class('b', course: 'c2')];
      looked = [];
      on = true;
      busy = false;
    });

    test(
      'one look per course; a link found ends its class\'s checks',
      () async {
        final l = looks();
        addTearDown(l.dispose);
        expect(await l.tick(), _at(12, 15));
        expect(looked, ['c1', 'c2']);
        // Course 1's class got its link; course 2's didn't.
        sessions = [
          _class('a', link: 'https://x/1'),
          _class('b', course: 'c2'),
        ];
        now = _at(12, 15);
        looked.clear();
        expect(await l.tick(), _at(12, 45));
        expect(looked, ['c2']);
        // Checked: not again until the next check.
        looked.clear();
        await l.tick();
        expect(looked, isEmpty);
      },
    );

    test('nothing to look for: planned again after midnight', () async {
      sessions = [];
      final l = looks();
      addTearDown(l.dispose);
      expect(await l.tick(), DateTime(2026, 11, 17, 0, 1));
    });

    test('switched off: nothing', () async {
      on = false;
      final l = looks();
      addTearDown(l.dispose);
      expect(await l.tick(), isNull);
      expect(looked, isEmpty);
    });

    test('another look running: tried again in a minute', () async {
      busy = true;
      final l = looks();
      addTearDown(l.dispose);
      expect(await l.tick(), now.add(AfterClassLooks.retry));
      busy = false;
      now = now.add(AfterClassLooks.retry);
      await l.tick();
      expect(looked, ['c1', 'c2']);
    });
  });
}
