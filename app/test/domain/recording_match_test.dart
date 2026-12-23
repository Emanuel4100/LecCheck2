import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/recordings/match_report.dart';
import 'package:leccheck/core/recordings/panopto_api.dart';
import 'package:leccheck/domain/occurrence.dart';
import 'package:leccheck/domain/occurrence_engine.dart';
import 'package:leccheck/domain/recording_match.dart';
import 'package:leccheck/domain/schedule_types.dart';

import 'helpers.dart';

/// A course's Panopto folder (58 recordings; the course, times, rooms and ids
/// are made up): automatic recordings as HUJI names them, plus a few named by
/// hand.
List<PanoptoRecording> folder() => [
  for (final page in [0, 1])
    for (final json
        in (jsonDecode(
                  File('test/fixtures/panopto/folder_sessions_p$page.json')
                      .readAsStringSync(),
                )['Results']
                as List)
            .cast<Map<String, Object?>>())
      PanoptoApi.recordingFromJson(json, site: 'example.cloud.panopto.eu')!,
];

/// Made-up meetings that fit the folder.
final _meetings = [
  weekly(
    id: 'tue9',
    type: SessionType.other,
    weekday: DateTime.tuesday,
    startMin: 10 * 60,
    endMin: 10 * 60 + 45,
    location: 'אולם הגפן',
  ),
  weekly(
    id: 'tue10',
    weekday: DateTime.tuesday,
    startMin: 11 * 60,
    endMin: 12 * 60 + 45,
    location: 'אולם האלון',
  ),
  weekly(
    id: 'thuPractice',
    type: SessionType.practice,
    weekday: DateTime.thursday,
    startMin: 11 * 60,
    endMin: 12 * 60 + 45,
    location: 'ארז 12',
  ),
  weekly(
    id: 'thu12',
    weekday: DateTime.thursday,
    startMin: 13 * 60,
    endMin: 14 * 60 + 45,
    location: 'תמר ב',
  ),
];

final _now = DateTime(2026, 11, 16, 20);

List<Occurrence> sessions({
  List<MeetingRule>? meetings,
  List<SessionOverride> overrides = const [],
}) => OccurrenceEngine.expand(
  semester: semester(start: '2026-10-11'),
  meetings: meetings ?? _meetings,
  overrides: overrides,
).all;

RecordingMatchResult match({
  List<PanoptoRecording>? recordings,
  List<Occurrence>? on,
  List<MeetingRule>? meetings,
  Map<String, String> groups = const {},
  DateTime? now,
}) => RecordingMatcher.match(
  recordings: recordings ?? folder(),
  sessions: on ?? sessions(meetings: meetings),
  meetings: meetings ?? _meetings,
  groups: groups,
  now: now ?? _now,
  courseCode: '10203',
);

/// "meetingId date ← recording name / room".
List<String> describe(RecordingMatchResult result) => [
  for (final f in result.links)
    '${f.session.meetingId} ${f.session.date} ← ${f.recording.name}'
        ' / ${f.recording.room}',
];

String _viewer(PanoptoRecording r) => r.viewerUrl;

PanoptoRecording named(String name, {String? group}) => folder().firstWhere(
  (r) => r.name == name && (group == null || r.group == group),
);

void main() {
  group('a full course folder', () {
    test('each meeting gets its own recordings by time', () {
      final result = match();
      expect(
        describe(result)..sort(),
        [
          'thu12 2026-10-15 ← 10203 2026-10-15 שעור א / תמר ב',
          'tue9 2026-10-20 ← 10203 2026-10-20 שעור א / אולם הגפן',
          'tue10 2026-10-13 ← 10203 2026-10-13 שעור א / אולם האלון',
          'tue10 2026-10-20 ← 10203 2026-10-20 שעור א / אולם האלון',
          'thu12 2026-10-22 ← 10203 2026-10-22 שעור א / תמר ב',
          'thu12 2026-10-29 ← 10203 2026-10-29 שעור א / תמר ב',
          'tue9 2026-11-03 ← 10203 2026-11-03 שעור א / אולם הגפן',
          'tue10 2026-11-03 ← 10203 2026-11-03 שעור א / אולם האלון',
          'thu12 2026-11-05 ← 10203 2026-11-05 שעור א / תמר ב',
          'tue9 2026-11-10 ← 10203 2026-11-10 שעור א / אולם הגפן',
          'tue10 2026-11-10 ← 10203 2026-11-10 שעור א / אולם האלון',
          'thu12 2026-11-12 ← 10203 2026-11-12 שעור א / תמר ב',
        ]..sort(),
      );
    });

    test('two practice groups at one time are a question, not a guess', () {
      final result = match();
      expect(
        result.links.where((f) => f.session.meetingId == 'thuPractice'),
        isEmpty,
      );
      expect(result.questions, hasLength(1));
      final q = result.questions.single;
      expect(q.meetingId, 'thuPractice');
      expect(q.options, const [
        GroupOption(group: 'ד', room: 'ארז 12', type: SessionType.practice),
        GroupOption(group: 'ו', room: 'ארז 210', type: SessionType.practice),
      ]);
      // The meeting's room is ד's.
      expect((q.suggested, q.hint), ('ד', GroupHint.room));
    });

    test('links pasted by hand suggest their group over the room', () {
      final pasted = named('10203 2026-10-29 תרגיל ו');
      final result = match(
        on: sessions(
          overrides: [
            SessionOverride(
              meetingId: 'thuPractice',
              originalDate: d('2026-10-29'),
              recordingUrl: _viewer(pasted),
            ),
          ],
        ),
      );
      final q = result.questions.single;
      expect((q.suggested, q.hint), ('ו', GroupHint.links));
    });

    test('two pasted links of one group teach the meeting its group', () {
      List<SessionOverride> pasted(List<(String, String)> picks) => [
        for (final (date, group) in picks)
          SessionOverride(
            meetingId: 'thuPractice',
            originalDate: d(date),
            recordingUrl: named(
              '10203 $date תרגיל $group',
              group: group,
            ).viewerUrl,
          ),
      ];
      final learned = match(
        on: sessions(
          overrides: pasted([('2026-10-29', 'ו'), ('2026-11-05', 'ו')]),
        ),
      );
      expect(learned.learnedGroups, {'thuPractice': 'ו'});
      expect(learned.questions, isEmpty);
      expect(
        [
          for (final f in learned.links)
            if (f.session.meetingId == 'thuPractice')
              '${f.session.date} ${f.recording.group}',
        ],
        ['2026-10-15 ו', '2026-10-22 ו', '2026-11-12 ו'],
      );

      // One link, or links that disagree: still a question.
      final one = match(on: sessions(overrides: pasted([('2026-10-29', 'ו')])));
      expect(one.learnedGroups, isEmpty);
      expect(one.questions.single.suggested, 'ו');
      final mixed = match(
        on: sessions(
          overrides: pasted([('2026-10-29', 'ו'), ('2026-11-05', 'ד')]),
        ),
      );
      expect(mixed.learnedGroups, isEmpty);
      expect(mixed.questions, hasLength(1));

      // A group the user chose stays.
      final chosen = match(
        groups: {'thuPractice': 'ד'},
        on: sessions(
          overrides: pasted([('2026-10-29', 'ו'), ('2026-11-05', 'ו')]),
        ),
      );
      expect(chosen.learnedGroups, isEmpty);
    });

    test('a chosen group gets that group\'s recordings', () {
      final result = match(groups: {'thuPractice': 'ו'});
      expect(result.questions, isEmpty);
      final practice = [
        for (final f in result.links)
          if (f.session.meetingId == 'thuPractice')
            '${f.session.date} ${f.recording.group} ${f.recording.room}',
      ];
      expect(practice, [
        '2026-10-15 ו ארז 210',
        '2026-10-22 ו ארז 210',
        '2026-10-29 ו ארז 210',
        '2026-11-05 ו ארז 210',
        '2026-11-12 ו ארז 210',
      ]);
    });
  });

  group('what is never filled', () {
    test('canceled sessions, cleared links and pasted links stay', () {
      final pasted = named('10203 2026-11-12 שעור א');
      final result = match(
        on: sessions(
          overrides: [
            SessionOverride(
              meetingId: 'thu12',
              originalDate: d('2026-10-15'),
              status: AttendanceStatus.canceled,
            ),
            SessionOverride(
              meetingId: 'thu12',
              originalDate: d('2026-10-22'),
              recordingUrl: '',
            ),
            // Pasted on the wrong week: kept, and not used again.
            SessionOverride(
              meetingId: 'thu12',
              originalDate: d('2026-10-29'),
              recordingUrl: _viewer(pasted),
            ),
          ],
        ),
      );
      final thu12 = [
        for (final f in result.links)
          if (f.session.meetingId == 'thu12') '${f.session.date}',
      ];
      expect(thu12, ['2026-11-05']);
    });

    test('sessions not over yet, and recordings still processing', () {
      final during = DateTime(2026, 11, 12, 14); // Thursday's lecture
      final processing = PanoptoRecording(
        id: 'p',
        name: '10203 2026-11-12 שעור א',
        wallStart: (date: d('2026-11-12'), minute: 13 * 60),
        durationSec: 3600,
        complete: false,
        viewerUrl: 'https://example/p',
      );
      final later = DateTime(2026, 11, 12, 16);
      final stillProcessing = match(
        recordings: [processing],
        meetings: [_meetings.last],
        now: later,
      );
      expect(stillProcessing.links, isEmpty);
      final thursday = match(meetings: [_meetings.last], now: during);
      expect(
        thursday.links.map((f) => '${f.session.date}'),
        isNot(contains('2026-11-12')),
      );
    });

    test('a lecture doesn\'t take a practice recording', () {
      // The lecture meeting moved to Monday 13:00, when only group
      // א's practice is recorded.
      final monday = weekly(
        id: 'mon',
        weekday: DateTime.monday,
        startMin: 13 * 60,
        endMin: 14 * 60 + 45,
      );
      final result = match(meetings: [monday]);
      // Hand-named recordings (no type) still fit: 2026-10-12 has none of
      // those, 2026-11-02 and 2026-11-09 do.
      expect(describe(result), [
        'mon 2026-11-02 ← 10203 02/11 13-15 / null',
        'mon 2026-11-09 ← 10203 9.11 13-15 / null',
      ]);
    });
  });

  group('links found before', () {
    test('the same link again changes nothing', () {
      final first = match(meetings: [_meetings.last]).links;
      final again = match(
        meetings: [_meetings.last],
        on: sessions(
          meetings: [_meetings.last],
          overrides: [
            for (final f in first)
              SessionOverride(
                meetingId: f.session.meetingId,
                originalDate: f.session.originalDate,
                recordingFound: f.recording.viewerUrl,
              ),
          ],
        ),
      );
      expect(again.links, isEmpty);
    });

    test('a found link moves to a better match; a pasted one never', () {
      final wrong = named('10203 2026-11-12 תרגיל ד');
      final overrides = [
        SessionOverride(
          meetingId: 'thuPractice',
          originalDate: d('2026-11-12'),
          recordingFound: wrong.viewerUrl,
        ),
      ];
      final moved = match(
        groups: {'thuPractice': 'ו'},
        on: sessions(overrides: overrides),
      );
      expect(
        moved.links
            .where((f) => f.session.date == d('2026-11-12'))
            .where((f) => f.session.meetingId == 'thuPractice')
            .single
            .recording
            .group,
        'ו',
      );
      final pasted = match(
        groups: {'thuPractice': 'ו'},
        on: sessions(
          overrides: [
            SessionOverride(
              meetingId: 'thuPractice',
              originalDate: d('2026-11-12'),
              recordingUrl: wrong.viewerUrl,
            ),
          ],
        ),
      );
      expect(
        pasted.links.where(
          (f) =>
              f.session.date == d('2026-11-12') &&
              f.session.meetingId == 'thuPractice',
        ),
        isEmpty,
      );
    });
  });

  test('overlapping meetings: each recording goes to the closest one', () {
    // A long first meeting (10:00–11:45) overlaps the 11:00 lecture; on
    // 2026-10-13 only the 11:00 lecture was recorded.
    final long = weekly(
      id: 'tue9',
      type: SessionType.other,
      weekday: DateTime.tuesday,
      startMin: 10 * 60,
      endMin: 11 * 60 + 45,
      location: 'אולם הגפן',
    );
    final meetings = [long, _meetings[1]];
    final result = match(meetings: meetings);
    final oct13 = [
      for (final f in result.links)
        if (f.session.date == d('2026-10-13'))
          '${f.session.meetingId} ← ${f.recording.room}',
    ];
    expect(oct13, ['tue10 ← אולם האלון']);
    final early = result.details.sessions.firstWhere(
      (s) => s.session.meetingId == 'tue9' && s.session.date == d('2026-10-13'),
    );
    expect(early.outcome, SessionOutcome.usedElsewhere);
  });

  group('times', () {
    PanoptoRecording at(String id, String startTime) =>
        PanoptoApi.recordingFromJson({
          'Id': id,
          'Name': '10203 x',
          'StartTime': startTime,
          'Duration': 6000,
          'Status': 4,
        }, site: 'example')!;

    test('HUJI\'s wall-clock times marked UTC are read as local', () {
      final result = match(
        meetings: [_meetings.last],
        recordings: [at('a', '2026-11-12T13:00:01.3779456Z')],
      );
      expect(describe(result), ['thu12 2026-11-12 ← 10203 x / null']);
    });

    test('true UTC times are read as UTC when that fits better', () {
      // 13:00 in Jerusalem: 10:00Z before October 25, 11:00Z after.
      final result = match(
        meetings: [_meetings.last],
        recordings: [
          at('a', '2026-10-22T10:00:00Z'),
          at('b', '2026-11-12T11:00:00Z'),
        ],
      );
      expect(describe(result), [
        'thu12 2026-10-22 ← 10203 x / null',
        'thu12 2026-11-12 ← 10203 x / null',
      ]);
    });

    test('a moved session takes the recording at its new time', () {
      final result = match(
        meetings: [_meetings.last],
        recordings: [at('a', '2026-11-11T17:00:00Z')],
        on: sessions(
          meetings: [_meetings.last],
          overrides: [
            SessionOverride(
              meetingId: 'thu12',
              originalDate: d('2026-11-12'),
              movedDate: d('2026-11-11'),
              movedStartMin: 17 * 60,
              movedEndMin: 18 * 60 + 45,
            ),
          ],
        ),
      );
      expect(describe(result), ['thu12 2026-11-11 ← 10203 x / null']);
    });
  });

  group('matching details', () {
    test('every session up to now gets an outcome, and why', () {
      final pasted = named('10203 2026-11-05 תרגיל ו');
      final result = match(
        on: sessions(
          overrides: [
            SessionOverride(
              meetingId: 'thu12',
              originalDate: d('2026-10-15'),
              status: AttendanceStatus.canceled,
            ),
            SessionOverride(
              meetingId: 'thu12',
              originalDate: d('2026-10-22'),
              recordingUrl: '',
            ),
            SessionOverride(
              meetingId: 'thuPractice',
              originalDate: d('2026-11-05'),
              recordingUrl: pasted.viewerUrl,
            ),
          ],
        ),
      );
      final outcomes = {
        for (final s in result.details.sessions)
          '${s.session.meetingId} ${s.session.date}': s.outcome,
      };
      expect(outcomes['thu12 2026-10-15'], SessionOutcome.canceled);
      expect(outcomes['thu12 2026-10-22'], SessionOutcome.removed);
      expect(outcomes['thu12 2026-10-29'], SessionOutcome.found);
      expect(outcomes['thuPractice 2026-11-05'], SessionOutcome.ownLink);
      expect(outcomes['thuPractice 2026-11-12'], SessionOutcome.askGroup);
      // Tuesday 2026-10-27: no class recorded.
      expect(outcomes['tue10 2026-10-27'], SessionOutcome.noRecording);
      expect(outcomes['tue9 2026-11-17'], isNull, reason: 'not yet');
      expect(result.details.readUtc, isFalse);
      expect(result.details.fitWall, greaterThan(result.details.fitUtc));
    });

    test('every recording gets an outcome, and why', () {
      final pasted = named('10203 2026-11-05 תרגיל ו');
      final result = match(
        on: sessions(
          overrides: [
            SessionOverride(
              meetingId: 'thu12',
              originalDate: d('2026-10-15'),
              status: AttendanceStatus.canceled,
            ),
            SessionOverride(
              meetingId: 'thuPractice',
              originalDate: d('2026-11-05'),
              recordingUrl: pasted.viewerUrl,
            ),
          ],
        ),
      );
      RecordingDetail of(String name, {String? group}) =>
          result.details.recordings.firstWhere(
            (r) =>
                r.recording.name == name &&
                (group == null || r.recording.group == group),
          );
      expect(of('10203 2026-10-29 שעור א').outcome, RecordingOutcome.linked);
      expect(
        of('10203 2026-11-05 תרגיל ו').outcome,
        RecordingOutcome.inYourLink,
      );
      final closed = of('10203 2026-10-15 שעור א');
      expect(closed.outcome, RecordingOutcome.sessionClosed);
      expect(closed.closedAs, SessionOutcome.canceled);
      expect(of('10203 2026-11-12 תרגיל ד').outcome, RecordingOutcome.askGroup);
      // Monday's lectures are another lecture group's: no class then.
      final monday = of('10203 2026-11-09 שעור ב');
      expect(monday.outcome, RecordingOutcome.noSession);
      expect(monday.nearest, isNull);
      // Tuesday 15:00 practice ב: this timetable's Tuesday is 10:00 and 11:00.
      final tuesday = of('10203 2026-11-10 תרגיל ב');
      expect(tuesday.nearest?.meetingId, 'tue10');
      expect(result.details.recordings, hasLength(58));
    });

    test('a chosen group drops the other group, which says so', () {
      final result = match(groups: {'thuPractice': 'ו'});
      final other = result.details.recordings.firstWhere(
        (r) => r.recording.name == '10203 2026-11-12 תרגיל ד',
      );
      expect(other.outcome, RecordingOutcome.otherGroup);
    });

    test('the report as text', () {
      final result = match();
      final text = lookReportText([
        CourseLook(
          courseId: 'c',
          courseName: 'Examples',
          code: '10203',
          recordingsRead: 58,
          details: result.details,
          written: result.links.length,
        ),
        const CourseLook(
          courseId: 'x',
          courseName: 'Other',
          code: '',
          skipped: 'no course number to find its folder by',
        ),
      ]);
      expect(text, contains('== 10203 Examples'));
      expect(text, contains('read as wall clock'));
      expect(text, contains('waiting for the group question'));
      expect(text, contains('Not looked at: no course number'));
    });
  });

  group('details', () {
    test('an automatic recording\'s description', () {
      final r = named('10203 2026-11-16 תרגיל א');
      expect(
        (r.type, r.group, r.room, r.scheduled),
        (SessionType.practice, 'א', 'זית 31', true),
      );
    });

    test('a recording named by hand', () {
      // Its "(יום ד)" has a no-break space.
      final r = folder().firstWhere(
        (r) => r.name.startsWith('10203 14-15 on 11/11/2026'),
      );
      expect((r.type, r.group, r.room, r.scheduled), (null, null, null, false));
    });

    test('the name alone', () {
      final details = RecordingDetails.parse('67010 2024-11-04 סמינריון א', '');
      expect(details.type, isNull);
      // An automatic name: whatever follows the type is the group.
      expect(
        RecordingDetails.parse('10203 2026-11-16 תרגול 02', '').group,
        '2',
      );
    });

    test('groups are compared without quote marks and leading zeros', () {
      expect(RecordingDetails.normalizeGroup("ו'"), 'ו');
      expect(RecordingDetails.normalizeGroup('ו׳'), 'ו');
      expect(RecordingDetails.normalizeGroup('06'), '6');
      expect(RecordingDetails.normalizeGroup('00'), '0');
      expect(RecordingDetails.normalizeGroup(' B '), 'B');
    });
    test('other course numbers in the folder are left out', () {
      final other = PanoptoApi.recordingFromJson({
        'Id': 'x',
        'Name': '67010 2026-11-12 שעור א',
        'StartTime': '2026-11-12T13:00:00Z',
        'Duration': 6000,
        'Status': 4,
      }, site: 'example')!;
      expect(
        match(meetings: [_meetings.last], recordings: [other]).links,
        isEmpty,
      );
    });

    test('recording ids in links', () {
      expect(
        RecordingMatcher.recordingIdOf(
          'https://huji.cloud.panopto.eu/Panopto/Pages/Viewer.aspx?id=ABCDEF01-2345-4678-89AB-CDEF01234567&start=12',
        ),
        'abcdef01-2345-4678-89ab-cdef01234567',
      );
      expect(RecordingMatcher.recordingIdOf('https://youtu.be/x'), isNull);
      expect(RecordingMatcher.recordingIdOf(''), isNull);
    });
  });

  group('clues: the most specific wins', () {
    (SessionType?, String?, String?, String?) clues(
      String name, {
      String description = '',
      List<String> folders = const [],
    }) {
      final d = RecordingDetails.parse(name, description, folders);
      return (d.type, d.group, d.typeFrom?.toString(), d.groupFrom?.toString());
    }

    test('a hand-made name: a number is the class\'s number, not a group', () {
      expect(clues('תרגול 3'), (SessionType.practice, null, 'name', null));
      expect(clues('Lecture 5 - sorting'), (
        SessionType.lecture,
        null,
        'name',
        null,
      ));
      expect(clues('recitation 2'), (SessionType.practice, null, 'name', null));
      expect(clues('Lab 1'), (SessionType.lab, null, 'name', null));
      expect(clues('תרגול ב'), (SessionType.practice, 'ב', 'name', 'name'));
      expect(clues('הרצאה 4 קבוצה 2'), (
        SessionType.lecture,
        '2',
        'name',
        'name',
      ));
      // Not whole words.
      expect(clues('Lectureship talk'), (null, null, null, null));
      expect(clues('Collaboration'), (null, null, null, null));
    });

    test('the folder it\'s in, then the folders above', () {
      // 67504: Recitations › Week 5.
      expect(clues('Algorithms 25/11', folders: ['Recitations', 'Week 5']), (
        SessionType.practice,
        null,
        'folder "Recitations"',
        null,
      ));
      expect(clues('תרגול 3', folders: ['תרגולים', 'קבוצה 2']), (
        SessionType.practice,
        '2',
        'name',
        'folder "קבוצה 2"',
      ));
      expect(clues('Week 3 recording', folders: ['Lectures']), (
        SessionType.lecture,
        null,
        'folder "Lectures"',
        null,
      ));
      expect(clues('x', folders: ['תרגולים - קבוצה א\'']), (
        SessionType.practice,
        'א',
        'folder "תרגולים - קבוצה א\'"',
        'folder "תרגולים - קבוצה א\'"',
      ));
      // The nearest folder wins.
      expect(
        clues('x', folders: ['Lectures', 'Recitations']).$1,
        SessionType.practice,
      );
      // A folder only counts when it starts with the word.
      expect(clues('x', folders: ['Old lectures archive']), (
        null,
        null,
        null,
        null,
      ));
    });

    test('the name wins over folders, the description over both', () {
      expect(
        clues('Lecture 7', folders: ['Recitations']).$1,
        SessionType.lecture,
      );
      final r = named('10203 2026-11-16 תרגיל א');
      final moved = r.inFolder('f', ['Lectures', 'קבוצה ג']);
      expect((moved.type, moved.group), (SessionType.practice, 'א'));
      expect(moved.typeFrom.toString(), 'description');
    });

    test(
      'a hand-named recording in a practices folder fits a practice only',
      () {
        final lectureOnly = [_meetings.last]; // Thursday 13:00 lecture
        final r = PanoptoRecording(
          id: 'h',
          name: '10203 12.11 13-15',
          wallStart: (date: d('2026-11-12'), minute: 13 * 60),
          durationSec: 6000,
          complete: true,
          viewerUrl: 'https://example/h',
          folders: const ['Recitations', 'Week 5'],
        );
        expect(match(recordings: [r], meetings: lectureOnly).links, isEmpty);
        final asLecture = r.inFolder('f', const ['Lectures', 'Week 5']);
        expect(
          match(recordings: [asLecture], meetings: lectureOnly).links.length,
          1,
        );
      },
    );

    test('a group chosen as 06 takes recordings of group 6', () {
      final meeting = weekly(
        id: 'p',
        type: SessionType.practice,
        weekday: DateTime.thursday,
        startMin: 13 * 60,
        endMin: 14 * 60 + 45,
      );
      PanoptoRecording rec(String id, String group) => PanoptoRecording(
        id: id,
        name: '10203 2026-11-12 תרגיל $group',
        wallStart: (date: d('2026-11-12'), minute: 13 * 60),
        durationSec: 6000,
        complete: true,
        viewerUrl: 'https://example/$id',
      );
      final result = match(
        recordings: [rec('a', '5'), rec('b', '6')],
        meetings: [meeting],
        groups: {'p': '06'},
      );
      expect(result.links.single.recording.id, 'b');
    });
  });
}
