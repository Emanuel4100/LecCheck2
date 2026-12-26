import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/backup/timetable_import.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/occurrence_engine.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:leccheck/domain/semester_calendar.dart';

Map<String, dynamic> _example() =>
    jsonDecode(timetableExample) as Map<String, dynamic>;

void _refuses(void Function(Map<String, dynamic>) change, String reason) {
  final json = _example();
  change(json);
  expect(
    () => ParsedTimetable.parse(jsonEncode(json)),
    throwsA(
      isA<FormatException>().having(
        (e) => e.message,
        'message',
        contains(reason),
      ),
    ),
  );
}

Map<String, dynamic> _meeting(Map<String, dynamic> json) =>
    ((json['courses'] as List).first as Map<String, dynamic>)['meetings'][0]
        as Map<String, dynamic>;

void main() {
  test('the example in the prompt is read in full', () {
    expect(timetableInstructions(), contains(timetableExample));
    final t = ParsedTimetable.parse(timetableExample);
    expect(t.semester.name, 'Semester A 2026/27');
    expect(t.semester.weekStart, DateTime.sunday);
    final course = t.courses.single;
    expect(course.course.lecturer, 'Dr. Dana Levi');
    expect(course.course.contacts, const [
      CourseContact(name: 'Dr. Dana Levi', email: 'dana@example.edu'),
      CourseContact(name: 'Noam Katz', role: ContactRole.assistant),
    ]);
    expect(course.course.website, 'https://moodle.example.edu/calculus');
    final rule = course.requirements.single;
    expect(rule.type, SessionType.practice);
    expect(rule.minPercent, 80);
    expect(rule.recordingsCount, isFalse);
    expect(rule.courseId, course.course.id);
    final dayOff = t.daysOff.single;
    expect(dayOff.label, 'Winter break');
    expect(dayOff.semesterId, t.semester.id);
    expect(
      (dayOff.start, dayOff.end),
      (LocalDate(2026, 12, 20), LocalDate(2026, 12, 24)),
    );
    expect(course.course.semesterId, t.semester.id);
    final [lecture, practice, reception, once] = course.meetings;
    expect(lecture.weekday, DateTime.sunday);
    expect(lecture.startMin, 600);
    expect(lecture.location, 'Taub 2');
    expect(lecture.links.single.url, 'https://zoom.us/j/123456789');
    expect(lecture.validFrom, isNull);
    expect(practice.intervalWeeks, 2);
    // From week 2, as the course editor keeps it.
    expect(practice.validFrom, secondWeekStart(t.semester));
    expect(
      OccurrenceEngine.datesFor(practice, t.semester).first,
      LocalDate(2026, 10, 27),
    );
    expect(reception.type, SessionType.reception);
    expect(reception.validUntil, LocalDate(2026, 12, 16));
    expect(once.kind, MeetingKind.once);
    expect(once.weekday, isNull);
  });

  test('finds the JSON inside a chatbot reply', () {
    final t = ParsedTimetable.parse(
      'Sure! Here is your file:\n```json\n$timetableExample\n```\nEnjoy.',
    );
    expect(t.meetingCount, 4);
  });

  test('refuses what it cannot trust', () {
    expect(() => ParsedTimetable.parse('no json'), throwsFormatException);
    expect(() => ParsedTimetable.parse('{broken}'), throwsFormatException);
    _refuses((j) => j['format'] = 'leccheck', 'format');
    _refuses((j) => j['version'] = 2, 'version');
    _refuses((j) => j['courses'] = [], 'No courses');
    _refuses((j) => j['courses'] = ['Calculus'], "isn't an object");
    _refuses((j) => j['semester'] = 'A', 'YYYY-MM-DD');
    _refuses((j) => j['semester']['start'] = '18/10/2026', 'YYYY-MM-DD');
    _refuses((j) => j['semester']['start'] = '2026-02-31', 'YYYY-MM-DD');
    _refuses((j) => j['semester']['end'] = '2026-01-01', 'ends before');
    _refuses((j) => _meeting(j)['start'] = '25:00', 'bad time');
    _refuses((j) => _meeting(j)['end'] = '09:00', 'ends before');
    _refuses((j) => _meeting(j)['day'] = 'someday', 'valid "day"');
    _refuses((j) {
      _meeting(j)['date'] = '2030-01-01';
    }, 'no date in the semester');
  });

  test('a file with gaps is kept as a draft that says what is missing', () {
    final json = _example();
    (json['semester'] as Map).remove('end');
    (json['semester'] as Map)['name'] = '';
    final course = (json['courses'] as List).first as Map<String, dynamic>;
    course.remove('code');
    final [lecture, practice, _, once] = course['meetings'] as List;
    (lecture as Map).remove('end');
    (practice as Map)['day'] = 'someday';
    (once as Map)['date'] = 'December 1';

    final draft = TimetableDraft.read(jsonEncode(json));
    expect(draft.gaps.map((g) => g.kind), [
      TimetableGapKind.semesterName,
      TimetableGapKind.semesterEnd,
      TimetableGapKind.meetingEnd,
      TimetableGapKind.meetingDay,
      // A one-time class keeps asking for a date, not a weekday.
      TimetableGapKind.meetingDate,
    ]);
    expect(draft.coursesWithoutCode, [0]);
    expect(draft.build, throwsStateError);
    // The strict reading says the first one.
    expect(
      () => ParsedTimetable.parse(jsonEncode(json)),
      throwsA(isA<FormatException>()),
    );

    final meetings = draft.courses.single.meetings;
    draft
      ..semesterName = 'Semester A'
      ..end = LocalDate(2027, 1, 22);
    meetings[0].endMin = 12 * 60;
    meetings[1].weekday = DateTime.tuesday;
    meetings[3].date = LocalDate(2026, 12, 1);
    expect(draft.gaps, isEmpty);
    // The course number stays optional.
    final t = draft.build();
    expect(t.semester.name, 'Semester A');
    expect(t.courses.single.course.code, '');
    final [lectureRule, practiceRule, _, onceRule] = t.courses.single.meetings;
    expect(lectureRule.endMin, 720);
    expect(practiceRule.weekday, DateTime.tuesday);
    expect(practiceRule.intervalWeeks, 2);
    expect(onceRule.kind, MeetingKind.once);
    expect(onceRule.date, LocalDate(2026, 12, 1));
  });

  group('answers as chatbots write them', () {
    Map<String, dynamic> course(Map<String, dynamic> j) =>
        (j['courses'] as List).first as Map<String, dynamic>;

    /// The example written by hand, with [change] made to its text.
    TimetableDraft read(String Function(String) change) {
      final text = change(timetableExample);
      expect(text, isNot(timetableExample));
      return TimetableDraft.read(text);
    }

    test('quotation marks inside Hebrew names', () {
      final draft = read(
        (t) => t
            .replaceAll('Calculus 1', 'חדו"א 1')
            .replaceAll('Dr. Dana Levi', 'ד"ר דנה לוי')
            .replaceAll('Taub 2', 'בניין "טאוב", חדר 2')
            .replaceAll('"Calc"', '"חדו"א"'),
      );
      expect(draft.gaps, isEmpty);
      final c = draft.build().courses.single;
      expect(c.course.name, 'חדו"א 1');
      expect(c.course.shortName, 'חדו"א');
      expect(c.course.lecturer, 'ד"ר דנה לוי');
      expect(c.meetings.first.location, 'בניין "טאוב", חדר 2');
      // Written right, it's the same.
      expect(
        read((t) => t.replaceAll('Calculus 1', r'חדו\"א 1'))
            .courses
            .single
            .name,
        'חדו"א 1',
      );
    });

    test('slips in the JSON', () {
      for (final MapEntry(key: what, value: change) in {
        'commas left at the end': (String t) => t
            .replaceAll('"assistant" }', '"assistant", },')
            .replaceAll('"Hall 1" }', '"Hall 1", },'),
        'comments': (String t) => t
            .replaceFirst('"version": 1,', '"version": 1, // the format')
            .replaceFirst('"courses": [', '"courses": /* all, 1 of 1 */ ['),
        'curly quotes': (String t) =>
            t.replaceAllMapped(RegExp('"([^"]*)"'), (m) => '“${m[1]}”'),
        'single quotes': (String t) =>
            t.replaceAll('"', "'").replaceAll("'Noam Katz'", "'No'am Katz'"),
        'Python': (String t) => t.replaceAll('true', 'True'),
        'names without quotes': (String t) =>
            t.replaceAllMapped(RegExp(r'"(\w+)":'), (m) => '${m[1]}:'),
        'direction marks': (String t) =>
            t.replaceAll('"Dr. Dana', '\u200F"\u200FDr. Dana'),
        'no format lines': (String t) => t
            .replaceFirst('"format": "leccheck-timetable",', '')
            .replaceFirst('"version": 1,', ''),
        'the version in quotes': (String t) =>
            t.replaceFirst('"version": 1', '"version": "1"'),
      }.entries) {
        final draft = read(change);
        expect(draft.gaps, isEmpty, reason: what);
        final c = draft.build().courses.single;
        expect(c.course.name, 'Calculus 1', reason: what);
        expect(c.course.lecturer, 'Dr. Dana Levi', reason: what);
        expect(c.meetings, hasLength(4), reason: what);
        expect(c.meetings[1].intervalWeeks, 2, reason: what);
      }
    });

    test('numbers without quotes', () {
      String code(String written) =>
          read((t) => t.replaceFirst('"104031"', written)).courses.single.code;
      expect(code('104031'), '104031');
      expect(code('104031.0'), '104031');
      // A course number can start with 0.
      expect(code('067504'), '067504');
      expect(
        read((t) => t.replaceFirst('"Hall 1"', '7'))
            .courses
            .single
            .meetings
            .last
            .room,
        '7',
      );
    });

    test('days and times in other forms', () {
      for (final (day, weekday) in [
        ('Sunday', 7),
        ('SUN', 7),
        ('ראשון', 7),
        ('יום ראשון', 7),
        ("א'", 7),
        ('יום ה׳', 4),
        ('Thurs', 4),
        ('שבת', 6),
        // 1 is Sunday to some and Monday to others.
        ('1', null),
        ('someday', null),
      ]) {
        final json = _example();
        _meeting(json)['day'] = day;
        final draft = TimetableDraft.read(jsonEncode(json));
        expect(draft.courses.single.meetings.first.weekday, weekday);
        expect(
          draft.gaps.map((g) => g.kind),
          weekday == null ? [TimetableGapKind.meetingDay] : isEmpty,
        );
      }
      for (final (time, minutes) in [
        ('9:05', 545),
        ('09.05', 545),
        ('09:05:00', 545),
        ('9:05 AM', 545),
        ('12:10 am', 10),
        ('1:30 p.m.', 810),
        ('13:30 pm', null),
        ('24:00', null),
        ('nine', null),
      ]) {
        final json = _example();
        _meeting(json)
          ..['start'] = time
          ..['end'] = '23:59';
        expect(
          TimetableDraft.read(jsonEncode(json))
              .courses
              .single
              .meetings
              .first
              .startMin,
          minutes,
          reason: time,
        );
      }
    });

    test('dates: the year first, in any form; 01/12 is asked about', () {
      for (final (date, read) in [
        ('2026-10-18T00:00:00', LocalDate(2026, 10, 18)),
        ('2026/10/8', LocalDate(2026, 10, 8)),
        ('01/12/2026', null),
      ]) {
        final json = _example();
        json['semester']['start'] = date;
        expect(TimetableDraft.read(jsonEncode(json)).start, read);
      }
    });

    test('the week can start on Saturday', () {
      final json = _example();
      json['semester']['weekStart'] = 'saturday';
      expect(
        ParsedTimetable.parse(jsonEncode(json)).semester.weekStart,
        DateTime.saturday,
      );
      json['semester']['weekStart'] = 'tuesday';
      expect(
        ParsedTimetable.parse(jsonEncode(json)).semester.weekStart,
        DateTime.sunday,
      );
    });

    test('a course without meetings doesn\'t stop the rest', () {
      final json = _example();
      (json['courses'] as List).add({'name': 'Seminar'});
      final t = ParsedTimetable.parse(jsonEncode(json));
      expect(t.courses.map((c) => c.course.name), ['Calculus 1', 'Seminar']);
      expect(t.courses.last.meetings, isEmpty);
    });

    test('a course without a name asks for it', () {
      final json = _example();
      course(json).remove('name');
      final draft = TimetableDraft.read(jsonEncode(json));
      expect(draft.gaps.single.kind, TimetableGapKind.courseName);
      draft.courses.single.name = ' Calculus ';
      expect(draft.build().courses.single.course.name, 'Calculus');
    });

    test('files written for older instructions', () {
      final json = _example();
      course(json)
        ..remove('people')
        ..remove('attendance')
        ..remove('website')
        ..['lecturer'] = 'Dr. Dana Levi';
      (json['semester'] as Map).remove('daysOff');
      final t = ParsedTimetable.parse(jsonEncode(json));
      final c = t.courses.single;
      expect(c.course.lecturer, 'Dr. Dana Levi');
      expect(c.course.contacts, const [CourseContact(name: 'Dr. Dana Levi')]);
      expect(c.requirements, isEmpty);
      expect(t.daysOff, isEmpty);
    });

    test('links, emails and rules that can\'t be read are left out', () {
      final json = _example();
      course(json)
        ..['website'] = 'on Moodle'
        ..['people'] = [
          {'name': 'Dana', 'role': 'Professor', 'email': 'on the website'},
          {'name': 'Noam', 'role': 'TA', 'email': '[n@e.edu](mailto:n@e.edu)'},
          {'role': 'assistant'},
        ]
        ..['attendance'] = [
          {'minPercent': '80%'},
          {'type': 'practice', 'minPercent': 0.75, 'recordingsCount': true},
          {'type': 'lab', 'minPercent': 'most'},
          {'type': 'lecture', 'minPercent': 800},
          {'type': 'reception', 'minPercent': 80},
          {'type': 'practice', 'minPercent': 50},
        ];
      _meeting(json)['link'] = '[Zoom](https://zoom.us/j/1?pwd=a)';
      final c = ParsedTimetable.parse(jsonEncode(json)).courses.single;
      expect(c.course.website, '');
      expect(c.course.contacts, const [
        CourseContact(name: 'Dana'),
        CourseContact(
          name: 'Noam',
          role: ContactRole.assistant,
          email: 'n@e.edu',
        ),
      ]);
      expect(
        [for (final r in c.requirements) (r.type, r.minPercent)],
        [(null, 80), (SessionType.practice, 75)],
      );
      expect(c.requirements.last.recordingsCount, isTrue);
      expect(c.meetings.first.links.single.url, 'https://zoom.us/j/1?pwd=a');
    });

    test('no file, a cut one, and another app\'s', () {
      expect(
        () => TimetableDraft.read('Which practice group is yours?'),
        throwsA(isA<NoFileInReply>()),
      );
      final cut = timetableExample.substring(0, timetableExample.length ~/ 2);
      expect(
        () => TimetableDraft.read(cut),
        throwsA(
          isA<FormatException>().having(
            (e) => e,
            'kind',
            isNot(isA<NoFileInReply>()),
          ),
        ),
      );
      expect(
        () => TimetableDraft.read('{"format": "other", "courses": [{}]}'),
        throwsFormatException,
      );
      expect(
        () => TimetableDraft.read(timetableInstructions()),
        throwsA(isA<PastedInstructions>()),
      );
    });
  });

  group('a meeting in part of the semester', () {
    /// The dates the lecture (Sundays) is held on. The semester starts on
    /// Sunday, October 18.
    List<LocalDate> dates(Map<String, Object?> change, {String? start}) {
      final json = _example();
      if (start != null) json['semester']['start'] = start;
      _meeting(json).addAll(change);
      final t = ParsedTimetable.parse(jsonEncode(json));
      return OccurrenceEngine.datesFor(
        t.courses.single.meetings.first,
        t.semester,
      ).toList();
    }

    test('starts late or ends early', () {
      expect(dates({'firstDate': '2026-12-06'}).first, LocalDate(2026, 12, 6));
      expect(dates({'lastDate': '2026-12-06'}).last, LocalDate(2026, 12, 6));
      // The semester's own first and last days change nothing.
      final json = _example();
      _meeting(json)
          .addAll({'firstDate': '2026-10-18', 'lastDate': '2027-01-22'});
      final rule = ParsedTimetable.parse(jsonEncode(json))
          .courses
          .single
          .meetings
          .first;
      expect((rule.validFrom, rule.validUntil), (null, null));
    });

    test('every other week, from the first or the second', () {
      const every = {'everyOtherWeek': true};
      final first = [LocalDate(2026, 10, 18), LocalDate(2026, 11, 1)];
      final second = [LocalDate(2026, 10, 25), LocalDate(2026, 11, 8)];
      for (final (change, expected) in [
        (const <String, Object?>{}, first),
        ({'firstWeek': 1}, first),
        ({'firstWeek': '2'}, second),
        ({'firstDate': '2026-10-18'}, first),
        ({'firstDate': '2026-10-25'}, second),
        // Before the semester: the same weeks go on into it.
        ({'firstDate': '2026-10-11'}, second),
        ({'firstDate': '2026-10-04'}, first),
        (
          {'firstDate': '2026-11-15'},
          [LocalDate(2026, 11, 15), LocalDate(2026, 11, 29)],
        ),
      ]) {
        expect(
          dates({...every, ...change}).take(2),
          expected,
          reason: '$change',
        );
      }
      // A semester that starts mid-week: its week 1 has no Sunday, so week 2
      // holds the first.
      expect(
        dates({...every, 'firstWeek': 2}, start: '2026-10-21').first,
        LocalDate(2026, 10, 25),
      );
    });

    test('which week isn\'t known: asked, not refused', () {
      final json = _example();
      _meeting(json)['everyOtherWeek'] = true;
      final draft = TimetableDraft.read(jsonEncode(json));
      expect(draft.gaps, isEmpty);
      expect(draft.meetingsWithoutFirstWeek, [(0, 0)]);
      draft.courses.single.meetings.first.firstWeek = 2;
      expect(
        draft.build().courses.single.meetings.first.validFrom,
        LocalDate(2026, 10, 25),
      );
    });

    test('dates it would never be held on are asked about', () {
      List<TimetableGapKind> gaps(Map<String, Object?> change) {
        final json = _example();
        _meeting(json).addAll(change);
        return [
          for (final g in TimetableDraft.read(jsonEncode(json)).gaps) g.kind,
        ];
      }

      expect(gaps({'firstDate': '2027-02-01'}), [
        TimetableGapKind.meetingFirst,
      ]);
      expect(gaps({'lastDate': '2026-10-01'}), [TimetableGapKind.meetingLast]);
      expect(gaps({'firstDate': '2026-12-20', 'lastDate': '2026-12-01'}), [
        TimetableGapKind.meetingLast,
      ]);
      // One that can't be read is left out, as if it wasn't written.
      expect(gaps({'firstDate': 'after the break'}), isEmpty);
    });
  });

  test('days off: read, left out, and never in a semester that exists', () {
    final json = _example();
    json['semester']['daysOff'] = [
      {'name': 'Student day', 'start': '2026-11-03'},
      {'name': 'Backwards', 'start': '2026-11-03', 'end': '2026-11-01'},
      {'name': 'Someday'},
      {'name': 'Break', 'start': '2026-12-20', 'end': '2026-12-24'},
    ];
    TimetableDraft read() => TimetableDraft.read(jsonEncode(json));
    expect(read().daysOff.map((d) => d.name), ['Student day', 'Break']);
    expect(read().daysOff.first.end, LocalDate(2026, 11, 3));

    final draft = read();
    draft.daysOff.first.included = false;
    expect(draft.build().daysOff.single.label, 'Break');

    final into = SemesterInfo(
      id: 'mine',
      name: 'Mine',
      start: LocalDate(2026, 10, 18),
      end: LocalDate(2027, 1, 22),
    );
    expect((read()..addTo(into)).build().daysOff, isEmpty);
  });

  test('the instructions ask before writing, in the student\'s language', () {
    final all = timetableInstructions(language: 'Hebrew');
    expect(all, contains('Talk to me in Hebrew'));
    expect(all, contains('The format:\n- semester: "name"'));
    expect(all, contains("the semester's name and its start and end dates"));
    expect(all, contains('which group or section is mine'));
    expect(all, contains('LecCheck will ask me for it'));
    expect(all, contains(r'as in "חדו\"א"'));

    final into = timetableInstructions(
      semester: SemesterInfo(
        id: 'mine',
        name: 'Autumn',
        start: LocalDate(2026, 10, 18),
        end: LocalDate(2027, 1, 22),
      ),
    );
    expect(into, contains('"Autumn", from 2026-10-18 to 2027-01-22'));
    expect(into, contains('The format:\n- semester: my semester'));
    expect(into, isNot(contains("semester's name and its start")));
    expect(into, isNot(contains('"daysOff" is optional')));
  });
}
