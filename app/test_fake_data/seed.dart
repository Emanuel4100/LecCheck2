// Writes a LecCheck database full of made-up data around today, for a test
// copy that holds none of the owner's: one semester (started 9 weeks ago),
// five courses, two months of marks (some left for Needs marking),
// subjects, notes, links, a day off, a canceled and a moved class. Names,
// emails and links are invented (example.com). Run by
// scripts/fake_data_copy.sh:
//   flutter test test_fake_data/seed.dart \
//     --dart-define=FAKE_DATA_DIR=<folder> [--dart-define=FAKE_DATA_LANG=en]
// It writes <folder>/leccheck.sqlite and refuses to replace one.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/occurrence.dart';
import 'package:leccheck/domain/occurrence_engine.dart';
import 'package:leccheck/domain/schedule_types.dart';

const _dir = String.fromEnvironment('FAKE_DATA_DIR');
final _he = const String.fromEnvironment('FAKE_DATA_LANG') != 'en';

/// Hebrew or English.
String _t(String he, String en) => _he ? he : en;

MeetingRule _weekly(
  String id,
  String course,
  SessionType type,
  int weekday,
  int start,
  int end,
  String room, {
  int interval = 1,
  List<NamedLink> links = const [],
}) => MeetingRule(
  id: id,
  courseId: course,
  type: type,
  kind: MeetingKind.weekly,
  weekday: weekday,
  startMin: start,
  endMin: end,
  location: room,
  intervalWeeks: interval,
  links: links,
);

/// What each course's lectures were about, in order.
final _topics = <String, List<(String, String)>>{
  'calc': [
    ('סדרות', 'Sequences'),
    ('גבולות של סדרות', 'Limits of sequences'),
    ('טורים', 'Series'),
    ('גבולות של פונקציות', 'Limits of functions'),
    ('רציפות', 'Continuity'),
    ('נגזרות', 'Derivatives'),
    ('משפט הערך הממוצע', 'The mean value theorem'),
    ('כלל לופיטל', "L'Hôpital's rule"),
    ('פולינום טיילור', 'Taylor polynomials'),
    ('חזרה למבחן', 'Midterm review'),
    ('אינטגרלים', 'Integrals'),
  ],
  'ds': [
    ('סיבוכיות', 'Complexity'),
    ('רשימות ומחסניות', 'Lists and stacks'),
    ('תורים', 'Queues'),
    ('עצי חיפוש', 'Search trees'),
    ('עצי AVL', 'AVL trees'),
    ('ערימות', 'Heaps'),
    ('מיון', 'Sorting'),
    ('חזרה למבחן', 'Midterm review'),
    ('גרפים', 'Graphs'),
    ('BFS ו-DFS', 'BFS and DFS'),
  ],
  'phys': [
    ('פרק 1: קינמטיקה', 'Chapter 1: Kinematics'),
    ('פרק 2: חוקי ניוטון', "Chapter 2: Newton's laws"),
    ('פרק 3: חיכוך', 'Chapter 3: Friction'),
    ('פרק 4: עבודה ואנרגיה', 'Chapter 4: Work and energy'),
    ('פרק 5: תנע', 'Chapter 5: Momentum'),
    ('התנגשויות', 'Collisions'),
    ('סיבוב', 'Rotation'),
    ('חזרה', 'Review'),
    ('תנודות', 'Oscillations'),
  ],
  'la': [
    ('מערכות משוואות', 'Linear systems'),
    ('מטריצות', 'Matrices'),
    ('מרחבים וקטוריים', 'Vector spaces'),
    ('תת-מרחבים', 'Subspaces'),
    ('בסיס ומימד', 'Basis and dimension'),
    ('העתקות ליניאריות', 'Linear maps'),
    ('דטרמיננטות', 'Determinants'),
    ('ערכים עצמיים', 'Eigenvalues'),
    ('לכסון', 'Diagonalization'),
  ],
  'econ': [
    ('היצע וביקוש', 'Supply and demand'),
    ('גמישות', 'Elasticity'),
    ('צרכן ותועלת', 'Consumers and utility'),
    ('יצרן ועלויות', 'Firms and costs'),
    ('תחרות משוכללת', 'Perfect competition'),
    ('מונופול', 'Monopoly'),
    ('חזרה', 'Review'),
    ('כשלי שוק', 'Market failures'),
  ],
};

void main() {
  test('writes the fake data', () async {
    if (_dir.isEmpty) fail('--dart-define=FAKE_DATA_DIR=<folder> is missing');
    final file = File('$_dir/${AppDatabase.fileName}');
    if (file.existsSync()) fail('${file.path} exists: not replaced');
    file.parent.createSync(recursive: true);
    final db = AppDatabase(NativeDatabase(file));
    try {
      await _seed(ScheduleRepository(db), DateTime.now());
    } finally {
      await db.close();
    }
  });
}

Future<void> _seed(ScheduleRepository repo, DateTime now) async {
  final today = LocalDate.fromDateTime(now);
  // The Sunday 9 weeks ago, for 14 weeks (Sunday to Thursday).
  final start = today.addDays(-63 - today.weekday % 7);
  final semester = SemesterInfo(
    id: 'fake-sem',
    name: _t('סמסטר א׳ (נתונים לדוגמה)', 'Semester A (sample data)'),
    start: start,
    end: start.addDays(7 * 14 - 3),
    weekStart: DateTime.sunday,
    visibleDays: const {7, 1, 2, 3, 4},
  );
  await repo.saveSemester(semester);

  const sun = DateTime.sunday, mon = DateTime.monday;
  const tue = DateTime.tuesday, wed = DateTime.wednesday;
  const thu = DateTime.thursday;
  final room = _t('חדר', 'Room');
  final makeup = MeetingRule(
    id: 'phys-makeup',
    courseId: 'phys',
    type: SessionType.lecture,
    kind: MeetingKind.once,
    date: today.addDays(8 - today.weekday % 7 + 3),
    startMin: 18 * 60,
    endMin: 20 * 60,
    location: '$room 110',
  );
  final courses =
      <(CourseInfo, List<MeetingRule>, List<AttendanceRequirement>)>[
        (
          CourseInfo(
            id: 'calc',
            semesterId: semester.id,
            name: _t('חשבון אינפיניטסימלי 1', 'Calculus 1'),
            shortName: _t('חדו״א 1', ''),
            code: '100001',
            lecturer: _t('ד״ר נועה כהן', 'Dr. Noa Cohen'),
            contacts: [
              CourseContact(
                name: _t('ד״ר נועה כהן', 'Dr. Noa Cohen'),
                email: 'noa.cohen@example.com',
              ),
              CourseContact(
                name: _t('יואב לוי', 'Yoav Levi'),
                role: ContactRole.assistant,
                email: 'yoav.levi@example.com',
              ),
            ],
            links: [
              NamedLink(
                title: _t('אתר הקורס', 'Course site'),
                url: 'https://example.com/calc',
              ),
            ],
            colorKey: 'ocean',
          ),
          [
            _weekly(
              'calc-l',
              'calc',
              SessionType.lecture,
              sun,
              600,
              720,
              '$room 201',
            ),
            _weekly(
              'calc-p',
              'calc',
              SessionType.practice,
              tue,
              870,
              960,
              '$room 7',
            ),
            _weekly(
              'calc-o',
              'calc',
              SessionType.reception,
              mon,
              960,
              1020,
              '$room 412',
            ),
          ],
          [
            const AttendanceRequirement(
              id: 'calc-r',
              courseId: 'calc',
              type: SessionType.practice,
              minPercent: 80,
            ),
          ],
        ),
        (
          CourseInfo(
            id: 'ds',
            semesterId: semester.id,
            name: _t('מבני נתונים', 'Data Structures'),
            code: '100002',
            lecturer: _t('פרופ׳ דנה שגיא', 'Prof. Dana Sagi'),
            colorKey: 'grape',
          ),
          [
            _weekly(
              'ds-l',
              'ds',
              SessionType.lecture,
              tue,
              630,
              750,
              '$room 2',
            ),
            _weekly(
              'ds-p',
              'ds',
              SessionType.practice,
              thu,
              960,
              1020,
              '$room 4',
            ),
          ],
          [
            const AttendanceRequirement(
              id: 'ds-r',
              courseId: 'ds',
              type: SessionType.lecture,
              minPercent: 70,
            ),
          ],
        ),
        (
          CourseInfo(
            id: 'phys',
            semesterId: semester.id,
            name: _t('פיזיקה 1מ', 'Physics 1M'),
            code: '100003',
            lecturer: _t('ד״ר אורי בן דוד', 'Dr. Uri Ben David'),
            colorKey: 'sun',
          ),
          [
            _weekly(
              'phys-l',
              'phys',
              SessionType.lecture,
              mon,
              720,
              840,
              '$room 1',
            ),
            _weekly(
              'phys-lab',
              'phys',
              SessionType.lab,
              wed,
              540,
              720,
              _t('מעבדה 3', 'Lab 3'),
              interval: 2,
            ),
            makeup,
          ],
          const [],
        ),
        (
          CourseInfo(
            id: 'la',
            semesterId: semester.id,
            name: _t('אלגברה ליניארית 1', 'Linear Algebra 1'),
            shortName: _t('אלגברה 1', ''),
            code: '100004',
            colorKey: 'mint',
          ),
          [
            _weekly(
              'la-l',
              'la',
              SessionType.lecture,
              thu,
              600,
              720,
              '$room 301',
            ),
            _weekly(
              'la-p',
              'la',
              SessionType.practice,
              sun,
              840,
              900,
              '$room 12',
            ),
          ],
          const [],
        ),
        (
          CourseInfo(
            id: 'econ',
            semesterId: semester.id,
            name: _t('מבוא לכלכלה', 'Intro to Economics'),
            code: '100005',
            colorKey: 'rose',
          ),
          [
            _weekly(
              'econ-l',
              'econ',
              SessionType.lecture,
              wed,
              960,
              1080,
              _t('בזום', 'On Zoom'),
              links: const [
                NamedLink(title: 'Zoom', url: 'https://example.com/zoom/econ'),
              ],
            ),
          ],
          const [],
        ),
      ];
  for (final (course, meetings, requirements) in courses) {
    await repo.saveCourse(
      course,
      meetings: meetings,
      requirements: requirements,
    );
  }

  // A day off in week 8.
  final dayOff = NoClassRange(
    id: 'fake-day-off',
    semesterId: semester.id,
    start: start.addDays(7 * 7 + 4),
    end: start.addDays(7 * 7 + 4),
    label: _t('יום ספורט', 'Sports day'),
  );
  await repo.saveNoClassRange(dayOff);

  final index = OccurrenceEngine.expand(
    semester: semester,
    meetings: [for (final c in courses) ...c.$2],
    noClassRanges: [dayOff],
  );
  final all = index.all.where((o) => !o.noClassDay).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  final past = all.where((o) => o.end.isBefore(now)).toList();
  final future = all.where((o) => !o.end.isBefore(now)).toList();

  // Marks: mostly attended; the last 4 are left for Needs marking.
  final marked = past.take(past.length - 4).toList();
  for (final (i, o) in marked.indexed) {
    final status = switch (i % 11) {
      3 => AttendanceStatus.missed,
      5 => AttendanceStatus.watched,
      8 => AttendanceStatus.summary,
      10 when i % 3 == 0 => AttendanceStatus.skipped,
      _ => AttendanceStatus.attended,
    };
    await repo.setStatus(o, status);
    if (status == AttendanceStatus.watched) {
      await repo.setRecordingUrl(o, 'https://example.com/recordings/${o.id}');
    }
  }

  // Subjects: every past lecture, and each course's next one.
  final lectures = <String, List<Occurrence>>{};
  for (final o in all) {
    if (o.type == SessionType.lecture && o.meetingId != makeup.id) {
      lectures.putIfAbsent(o.courseId, () => []).add(o);
    }
  }
  for (final MapEntry(key: course, value: list) in lectures.entries) {
    final topics = _topics[course]!;
    final upTo = list.indexWhere((o) => !o.end.isBefore(now));
    final count = upTo < 0 ? list.length : upTo + 1;
    for (var i = 0; i < count && i < topics.length; i++) {
      final (he, en) = topics[i];
      await repo.setSessionSubject(list[i], _t(he, en));
    }
  }
  await repo.setSessionSubject(
    all.firstWhere((o) => o.meetingId == makeup.id),
    _t('שיעור השלמה: תנודות', 'Make-up class: Oscillations'),
  );

  // Notes.
  Occurrence pastOf(String meeting, int fromEnd) => past
      .where((o) => o.meetingId == meeting)
      .toList()
      .reversed
      .elementAt(fromEnd);
  for (final (meeting, fromEnd, he, en) in [
    (
      'calc-p',
      0,
      'תרגיל בית 5 להגשה עד יום חמישי',
      'Homework 5 is due Thursday',
    ),
    (
      'ds-l',
      1,
      'המרצה המליצה לקרוא את פרק 4 בספר',
      'Read chapter 4 of the book',
    ),
    (
      'phys-lab',
      0,
      'להביא מחשבון ומחברת מעבדה',
      'Bring a calculator and the lab notebook',
    ),
  ]) {
    await repo.setSessionNotes(pastOf(meeting, fromEnd), _t(he, en));
  }

  // One class didn't take place (canceled, a few weeks ago), one doesn't
  // count toward attendance, and next week's: one canceled, one moved.
  await repo.setStatus(pastOf('ds-p', 3), AttendanceStatus.canceled);
  await repo.setExcluded(pastOf('la-p', 2), excluded: true);
  final nextWeek = future
      .where((o) => o.date.isAfter(today.addDays(6 - today.weekday % 7)))
      .toList();
  await repo.setStatus(
    nextWeek.firstWhere((o) => o.meetingId == 'econ-l'),
    AttendanceStatus.canceled,
  );
  final moved = nextWeek.firstWhere((o) => o.meetingId == 'la-l');
  await repo.moveSession(
    moved,
    date: moved.date,
    startMin: 13 * 60,
    endMin: 15 * 60,
    location: '$room 305',
  );
}
