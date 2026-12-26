import '../../app/theme/colors.dart';
import '../../domain/local_date.dart';
import '../../domain/schedule_types.dart';
import '../../domain/semester_calendar.dart';
import '../db/schedule_repository.dart';
import 'loose_json.dart';

/// The shape [ParsedTimetable.parse] reads. Also the instructions' example,
/// so a test can keep the two in step.
const timetableExample = '''
{
  "format": "leccheck-timetable",
  "version": 1,
  "semester": {
    "name": "Semester A 2026/27",
    "start": "2026-10-18",
    "end": "2027-01-22",
    "weekStart": "sunday",
    "daysOff": [
      { "name": "Winter break", "start": "2026-12-20", "end": "2026-12-24" }
    ]
  },
  "courses": [
    {
      "name": "Calculus 1",
      "shortName": "Calc",
      "code": "104031",
      "website": "https://moodle.example.edu/calculus",
      "people": [
        { "name": "Dr. Dana Levi", "role": "lecturer", "email": "dana@example.edu" },
        { "name": "Noam Katz", "role": "assistant" }
      ],
      "attendance": [
        { "type": "practice", "minPercent": 80 }
      ],
      "meetings": [
        { "type": "lecture", "day": "sunday", "start": "10:00", "end": "12:00", "room": "Taub 2", "link": "https://zoom.us/j/123456789" },
        { "type": "practice", "day": "tuesday", "start": "14:00", "end": "15:30", "everyOtherWeek": true, "firstWeek": 2 },
        { "type": "reception", "day": "wednesday", "start": "13:00", "end": "14:00", "lastDate": "2026-12-16" },
        { "type": "other", "date": "2026-12-01", "start": "09:00", "end": "11:00", "room": "Hall 1" }
      ]
    }
  ]
}''';

/// The instructions' first line: a reply that has it is the instructions
/// themselves.
const _promptStart =
    "You turn a student's weekly schedule into a JSON file for the LecCheck app.";

/// What the user's own chatbot is told, along with a screenshot or file of
/// their schedule. It talks to them in [language] (its English name), and
/// isn't asked about [semester] when the courses go into one that exists.
String timetableInstructions({
  String language = 'English',
  SemesterInfo? semester,
}) {
  final askSemester = semester == null
      ? "\n   - the semester's name and its start and end dates, if the "
            "schedule doesn't show them;"
      : '';
  final semesterFormat = semester == null
      ? '''
- semester: "name", "start" and "end" as YYYY-MM-DD are required. "weekStart" is the first day of my week: "saturday", "sunday" or "monday". "daysOff" is optional: breaks and other days without classes that the schedule shows, each with "name", "start" and "end" (the last day off).'''
      : '''
- semester: my semester is "${semester.name}", from ${semester.start.toIso()} to ${semester.end.toIso()}. Write that, and don't ask me about it.''';
  return '''
$_promptStart

The schedule is attached or pasted below: a screenshot, a PDF, a calendar export or plain text, from a university system, Google Calendar or anywhere else. Talk to me in $language.

Follow these rules:
1. Before writing the file, ask me in one short message about anything you need and can't see or read, and wait for my answer. In particular:$askSemester
   - which group or section is mine, when the schedule shows several groups of the same course (for example two practice groups at different times); list only mine;
   - meetings whose day or time you can't read, which meetings are held every other week if that's unclear, and whether those start in the semester's first week or the second.
   If you ask me something, add these to the same message and say I can skip them:
   - each course's number (course code), if it isn't shown;
   - whether a course requires attendance, such as at least 80% of its practices.
   If nothing in the first list is missing, don't ask: write the file right away.
2. Then reply with one JSON code block in exactly the format of the example. Add nothing else to the file.
3. Only use what the schedule shows or what I told you. Never invent a course, time, room, date, email or link, and never copy one from the example. Leave out optional details you can't find. If I didn't answer something required, write the file anyway and leave that field out: LecCheck will ask me for it.
4. Keep names and rooms exactly as written, in their original language. Put a backslash before a quotation mark inside a name, as in "חדו\\"א".

The format:
$semesterFormat
- courses: each has a "name" and its "meetings". Optional: "shortName", "code" (the course number, in quotation marks), "website", "people" and "attendance".
- people: lecturers and teaching assistants, each with a "name", a "role" ("lecturer", "assistant" or "other") and an "email" if it's shown.
- attendance: only if I said attendance is required. "minPercent" is a number from 1 to 100, and "type" is the kind of meeting it's for (leave it out for all of them). Add "recordingsCount": true if I said watching a recording counts.
- meetings: "type" is "lecture", "practice", "lab", "reception" (a lecturer's office hours) or "other". "start" and "end" use 24-hour HH:MM. "room" and "link" (a Zoom or other link to join) are optional.
- A meeting that repeats has "day" (the English weekday in lowercase). If it's held every second week, add "everyOtherWeek": true and "firstWeek": 1 or 2, where 1 is the week the semester starts in. If it's held only in part of the semester, add "firstDate" or "lastDate" as YYYY-MM-DD.
- A one-time meeting, such as a makeup class, has "date" as YYYY-MM-DD instead of "day".
- Add "recorded": false to a meeting only if I said it's never recorded.
- List one course once, with all its meetings, even if the schedule shows it on several days.

Example:
```json
$timetableExample
```
''';
}

/// Days as chatbots write them, in English or Hebrew. Numbers aren't here:
/// 1 can be Sunday or Monday.
const _weekdays = {
  'monday': 1, 'mon': 1, 'שני': 1, 'ב': 1, //
  'tuesday': 2, 'tues': 2, 'tue': 2, 'שלישי': 2, 'ג': 2,
  'wednesday': 3, 'wed': 3, 'רביעי': 3, 'ד': 3,
  'thursday': 4, 'thurs': 4, 'thur': 4, 'thu': 4, 'חמישי': 4, 'ה': 4,
  'friday': 5, 'fri': 5, 'שישי': 5, 'ו': 5,
  'saturday': 6, 'sat': 6, 'שבת': 6, 'ש': 6,
  'sunday': 7, 'sun': 7, 'ראשון': 7, 'א': 7,
};

/// Other names chatbots use for a kind of meeting.
const _types = {
  'tutorial': SessionType.practice,
  'recitation': SessionType.practice,
  'exercise': SessionType.practice,
  'office hours': SessionType.reception,
  'laboratory': SessionType.lab,
  'הרצאה': SessionType.lecture,
  'שיעור': SessionType.lecture,
  'תרגול': SessionType.practice,
  'מעבדה': SessionType.lab,
  'שעת קבלה': SessionType.reception,
  'שעות קבלה': SessionType.reception,
};

/// Something the file left out or got wrong that the user can fill in
/// before importing. [course] and [meeting] are indexes in the draft.
class TimetableGap {
  const TimetableGap(this.kind, this.message, {this.course, this.meeting});

  final TimetableGapKind kind;

  /// In English, for the chatbot (see [ParsedTimetable.parse]).
  final String message;
  final int? course;
  final int? meeting;
}

enum TimetableGapKind {
  courseName,
  semesterName,
  semesterStart,

  /// Missing, or before the start.
  semesterEnd,

  /// A repeating meeting without a valid day.
  meetingDay,

  /// A one-time meeting without a date, or outside the semester.
  meetingDate,
  meetingStart,

  /// Missing, or not after the start.
  meetingEnd,

  /// A part of the semester that starts after it ends.
  meetingFirst,

  /// A part of the semester that's over before it starts.
  meetingLast,
}

/// A meeting as read, with what's missing left null.
class MeetingDraft {
  MeetingDraft({
    required this.type,
    this.oneTime = false,
    this.weekday,
    this.date,
    this.startMin,
    this.endMin,
    this.room = '',
    this.link = '',
    this.everyOtherWeek = false,
    this.firstWeek,
    this.firstDate,
    this.lastDate,
    this.notRecorded = false,
  });

  final SessionType type;

  /// Held once, on [date] (null until known); otherwise weekly on [weekday].
  final bool oneTime;
  int? weekday;
  LocalDate? date;
  int? startMin;
  int? endMin;
  String room;
  String link;
  bool everyOtherWeek;

  /// For [everyOtherWeek], the week of the semester it starts in: 1 or 2.
  /// Null when it wasn't said, and it's then counted from the first.
  int? firstWeek;

  /// For a meeting held in part of the semester only.
  LocalDate? firstDate;
  LocalDate? lastDate;
  bool notRecorded;

  /// The meeting as it's saved, or null while something is missing.
  MeetingRule? rule(SemesterInfo semester, {String id = '', String on = ''}) {
    final start = startMin;
    final end = endMin;
    if (start == null || end == null || end <= start) return null;
    if (oneTime ? date == null : weekday == null) return null;
    return MeetingRule(
      id: id,
      courseId: on,
      type: type,
      kind: oneTime ? MeetingKind.once : MeetingKind.weekly,
      weekday: oneTime ? null : weekday,
      date: oneTime ? date : null,
      startMin: start,
      endMin: end,
      location: room,
      intervalWeeks: !oneTime && everyOtherWeek ? 2 : 1,
      validFrom: oneTime ? null : _validFrom(semester),
      validUntil: oneTime ? null : _validUntil(semester),
      links: [if (link.isNotEmpty) NamedLink(title: '', url: link)],
      notRecorded: notRecorded,
    );
  }

  /// Null when it starts with the semester; the second week for one held
  /// every other week from then, as the course editor saves it.
  LocalDate? _validFrom(SemesterInfo semester) {
    final week2 = secondWeekStart(semester);
    final first = firstDate;
    if (first == null) return everyOtherWeek && firstWeek == 2 ? week2 : null;
    if (everyOtherWeek && !first.isAfter(week2.addDays(6))) {
      // Before the semester too, only which weeks it's in matters.
      final weeks =
          startOfWeek(first, semester.weekStart).daysUntil(week2) ~/ 7;
      return weeks.isEven ? week2 : null;
    }
    final day = (weekday! - semester.start.weekday + 7) % 7;
    return first.isAfter(semester.start.addDays(day)) ? first : null;
  }

  LocalDate? _validUntil(SemesterInfo semester) {
    final last = lastDate;
    return last == null || !last.isBefore(semester.end) ? null : last;
  }
}

/// A break or another day without classes the schedule shows.
class DayOffDraft {
  DayOffDraft({required this.name, required this.start, required this.end});

  final String name;
  final LocalDate start;
  final LocalDate end;

  /// Off: the user left it out.
  bool included = true;
}

typedef AttendanceDraft = ({
  SessionType? type,
  int minPercent,
  bool recordingsCount,
});

class CourseDraft {
  CourseDraft({
    required this.name,
    this.shortName = '',
    this.code = '',
    this.website = '',
    this.people = const [],
    this.attendance = const [],
    required this.meetings,
  });

  String name;
  final String shortName;

  /// The course number: optional, but Panopto finds folders by it.
  String code;
  final String website;
  final List<CourseContact> people;
  final List<AttendanceDraft> attendance;
  final List<MeetingDraft> meetings;
}

/// What was pasted as the chatbot's reply is LecCheck's instructions: they
/// go into the chatbot, and its answer comes back.
class PastedInstructions extends FormatException {
  const PastedInstructions() : super('These are the instructions.');
}

/// A reply without a file: the chatbot asked something, or only described
/// the timetable.
class NoFileInReply extends FormatException {
  const NoFileInReply() : super('No JSON found.');
}

/// A timetable a chatbot wrote, read leniently: what's missing or doesn't
/// fit stays open for the user to fill in ([gaps]), then [build] makes the
/// semester. Nothing is saved.
class TimetableDraft {
  TimetableDraft({
    required this.semesterName,
    required this.start,
    required this.end,
    required this.weekStart,
    required this.courses,
    this.daysOff = const [],
  });

  String semesterName;
  LocalDate? start;
  LocalDate? end;
  int weekStart;
  final List<CourseDraft> courses;
  List<DayOffDraft> daysOff;

  /// A semester without courses to add the courses to, instead of a new
  /// one (set by [addTo]).
  SemesterInfo? into;

  /// Adds the courses to [semester] instead: its name, dates and week stay,
  /// and whatever the chatbot wrote about the semester is left out.
  void addTo(SemesterInfo semester) {
    into = semester;
    semesterName = semester.name;
    start = semester.start;
    end = semester.end;
    weekStart = semester.weekStart;
    daysOff = const [];
  }

  int get meetingCount => courses.fold(0, (n, c) => n + c.meetings.length);

  /// Courses without a course number (optional to fill in).
  Iterable<int> get coursesWithoutCode => [
    for (final (i, c) in courses.indexed)
      if (c.code.isEmpty) i,
  ];

  /// Meetings held every other week, as (course, meeting), when it wasn't
  /// said which week they start in (optional too).
  Iterable<(int, int)> get meetingsWithoutFirstWeek => [
    for (final (ci, c) in courses.indexed)
      for (final (mi, m) in c.meetings.indexed)
        if (m.everyOtherWeek &&
            !m.oneTime &&
            m.firstWeek == null &&
            m.firstDate == null)
          (ci, mi),
  ];

  /// The semester as far as it's known, to describe the meetings with.
  /// Null while its dates are missing.
  SemesterInfo? get semester {
    final start = this.start;
    final end = this.end;
    if (start == null || end == null || end.isBefore(start)) return null;
    return into ??
        SemesterInfo(
          id: '',
          name: semesterName.trim(),
          start: start,
          end: end,
          weekStart: weekStart,
        );
  }

  /// Reads a chatbot's reply. Throws [FormatException] only for what the
  /// user can't fix here (another format, no courses…), [NoFileInReply] when
  /// there's no JSON, and [PastedInstructions] for LecCheck's own
  /// instructions.
  factory TimetableDraft.read(String text) {
    // The instructions hold the example, which reads as a timetable.
    if (text.contains(_promptStart)) throw const PastedInstructions();
    // Chatbots wrap the JSON in a code block and a sentence or two.
    final from = text.indexOf('{');
    final to = text.lastIndexOf('}');
    if (from < 0 || to < from) throw const NoFileInReply();
    final json = decodeLooseJson(text.substring(from, to + 1));
    if (json is! Map<String, Object?>) {
      throw const FormatException('The JSON isn\'t one object.');
    }
    return _read(json);
  }

  static TimetableDraft _read(Map<String, Object?> json) {
    final rawCourses = _list(json['courses']);
    final format = _text(json['format']);
    if (format.isEmpty ? rawCourses.isEmpty : format != 'leccheck-timetable') {
      throw const FormatException('"format" isn\'t "leccheck-timetable".');
    }
    final version = _text(json['version']);
    if (version.isNotEmpty && version != '1') {
      throw const FormatException('Only "version": 1 can be read.');
    }
    if (rawCourses.isEmpty) throw const FormatException('No courses.');
    final s = json['semester'];
    final semester = s is Map<String, Object?> ? s : const <String, Object?>{};
    final weekStart = _weekday(semester['weekStart']);
    return TimetableDraft(
      semesterName: s is String ? _text(s) : _text(semester['name']),
      start: _date(semester['start']),
      end: _date(semester['end']),
      weekStart: SemesterInfo.weekStarts.contains(weekStart)
          ? weekStart!
          : DateTime.sunday,
      courses: [for (final c in rawCourses) _course(_map(c, 'course'))],
      daysOff: [for (final d in _list(semester['daysOff'])) ?_dayOff(d)],
    );
  }

  static CourseDraft _course(Map<String, Object?> c) => CourseDraft(
    name: _text(c['name']),
    shortName: _text(c['shortName']),
    code: _text(c['code']),
    website: _link(c['website']),
    people: _people(c),
    attendance: _attendance(c['attendance']),
    meetings: [
      for (final m in _list(c['meetings'])) _meeting(_map(m, 'meeting')),
    ],
  );

  /// "people", and "lecturer" as older instructions asked for it.
  static List<CourseContact> _people(Map<String, Object?> c) {
    final people = <CourseContact>[];
    void add(CourseContact p) {
      if (p.name.isEmpty && p.email.isEmpty) return;
      if (p.name.isNotEmpty && people.any((q) => q.name == p.name)) return;
      people.add(p);
    }

    for (final raw in _list(c['people'])) {
      if (raw is Map<String, Object?>) {
        add(
          CourseContact(
            name: _text(raw['name']),
            role: switch (_text(raw['role']).toLowerCase()) {
              'lecturer' || 'professor' || 'instructor' => ContactRole.lecturer,
              'assistant' ||
              'teaching assistant' ||
              'ta' => ContactRole.assistant,
              _ => ContactRole.other,
            },
            email: _email(raw['email']),
          ),
        );
      } else {
        add(CourseContact(name: _text(raw), role: ContactRole.other));
      }
    }
    add(CourseContact(name: _text(c['lecturer'])));
    return people;
  }

  /// One rule for each kind of meeting; one that can't be read is left out.
  static List<AttendanceDraft> _attendance(Object? raw) {
    final rules = <AttendanceDraft>[];
    for (final r in raw is Map ? [raw] : _list(raw)) {
      if (r is! Map<String, Object?>) continue;
      final percent = _percent(r['minPercent']);
      final kind = _text(r['type']).toLowerCase();
      final all = kind.isEmpty || kind == 'all';
      final type = all ? null : _type(kind);
      if (percent == null || type == SessionType.reception) continue;
      if (rules.any((o) => o.type == type)) continue;
      rules.add((
        type: type,
        minPercent: percent,
        recordingsCount: _yes(r['recordingsCount']),
      ));
    }
    return rules;
  }

  static DayOffDraft? _dayOff(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final start = _date(raw['start']) ?? _date(raw['date']);
    final end = _date(raw['end']) ?? start;
    if (start == null || end == null || end.isBefore(start)) return null;
    return DayOffDraft(name: _text(raw['name']), start: start, end: end);
  }

  static MeetingDraft _meeting(Map<String, Object?> m) {
    final once = _text(m['date']).isNotEmpty;
    return MeetingDraft(
      type: _type(_text(m['type']).toLowerCase()),
      oneTime: once,
      weekday: once ? null : _weekday(m['day']),
      date: once ? _date(m['date']) : null,
      startMin: _minutes(m['start']),
      endMin: _minutes(m['end']),
      room: _text(m['room']),
      link: _link(m['link']),
      everyOtherWeek: _yes(m['everyOtherWeek']),
      firstWeek: switch (_text(m['firstWeek'])) {
        '1' => 1,
        '2' => 2,
        _ => null,
      },
      firstDate: once ? null : _date(m['firstDate']),
      lastDate: once ? null : _date(m['lastDate']),
      notRecorded: _text(m['recorded']).toLowerCase() == 'false',
    );
  }

  /// What must be filled in before [build], in reading order.
  List<TimetableGap> get gaps {
    final start = this.start;
    final end = this.end;
    return [
      if (semesterName.trim().isEmpty)
        const TimetableGap(
          TimetableGapKind.semesterName,
          'The semester has no name.',
        ),
      if (start == null)
        const TimetableGap(
          TimetableGapKind.semesterStart,
          'The date of the semester start isn\'t YYYY-MM-DD.',
        ),
      if (end == null)
        const TimetableGap(
          TimetableGapKind.semesterEnd,
          'The date of the semester end isn\'t YYYY-MM-DD.',
        )
      else if (start != null && end.isBefore(start))
        const TimetableGap(
          TimetableGapKind.semesterEnd,
          'The semester ends before it starts.',
        ),
      for (final (ci, c) in courses.indexed) ...[
        if (c.name.trim().isEmpty)
          TimetableGap(
            TimetableGapKind.courseName,
            'Course ${ci + 1} has no name.',
            course: ci,
          ),
        for (final (mi, m) in c.meetings.indexed) ...[
          if (m.oneTime ? !_inSemester(m.date, start, end) : m.weekday == null)
            TimetableGap(
              m.oneTime
                  ? TimetableGapKind.meetingDate
                  : TimetableGapKind.meetingDay,
              m.oneTime
                  ? 'A meeting of "${c.name}" has no date in the semester.'
                  : 'A meeting of "${c.name}" has no valid "day".',
              course: ci,
              meeting: mi,
            ),
          if (m.startMin == null)
            TimetableGap(
              TimetableGapKind.meetingStart,
              'A meeting of "${c.name}" has a bad time.',
              course: ci,
              meeting: mi,
            ),
          if (m.endMin == null)
            TimetableGap(
              TimetableGapKind.meetingEnd,
              'A meeting of "${c.name}" has a bad time.',
              course: ci,
              meeting: mi,
            )
          else if (m.startMin != null && m.endMin! <= m.startMin!)
            TimetableGap(
              TimetableGapKind.meetingEnd,
              'A meeting of "${c.name}" ends before it starts.',
              course: ci,
              meeting: mi,
            ),
          if (_after(m.firstDate, end))
            TimetableGap(
              TimetableGapKind.meetingFirst,
              'A meeting of "${c.name}" starts after the semester ends.',
              course: ci,
              meeting: mi,
            ),
          if (_after(start, m.lastDate) || _after(m.firstDate, m.lastDate))
            TimetableGap(
              TimetableGapKind.meetingLast,
              'A meeting of "${c.name}" has a "lastDate" before it starts.',
              course: ci,
              meeting: mi,
            ),
        ],
      ],
    ];
  }

  static bool _after(LocalDate? a, LocalDate? b) =>
      a != null && b != null && a.isAfter(b);

  /// A one-time meeting's date is known and, once the semester's dates
  /// are, within them.
  static bool _inSemester(LocalDate? date, LocalDate? start, LocalDate? end) =>
      date != null &&
      (start == null || !date.isBefore(start)) &&
      (end == null || !date.isAfter(end));

  /// The semester and its courses, with new ids. Throws [StateError] while
  /// [gaps] isn't empty.
  ParsedTimetable build() {
    if (gaps.isNotEmpty) throw StateError('Fill in the gaps first');
    final into = this.into;
    final known = semester!;
    final semesterId = into?.id ?? ScheduleRepository.newId();
    final palette = coursePaletteSeeds.keys.toList();
    final days = into != null
        ? {...into.visibleDays}
        : weekStart == DateTime.monday
        ? {1, 2, 3, 4, 5}
        : {7, 1, 2, 3, 4};
    final built = <ParsedCourse>[];
    for (final (i, c) in courses.indexed) {
      final id = ScheduleRepository.newId();
      final meetings = [
        for (final m in c.meetings)
          m.rule(known, id: ScheduleRepository.newId(), on: id)!,
      ];
      for (final m in meetings) {
        days.add(m.weekday ?? m.date!.weekday);
      }
      built.add((
        course: CourseInfo(
          id: id,
          semesterId: semesterId,
          name: c.name.trim(),
          shortName: c.shortName,
          code: c.code.trim(),
          lecturer: lecturerNames(c.people),
          contacts: c.people,
          website: c.website,
          colorKey: palette[i % palette.length],
          sortOrder: i,
        ),
        meetings: meetings,
        requirements: [
          for (final a in c.attendance)
            AttendanceRequirement(
              id: ScheduleRepository.newId(),
              courseId: id,
              type: a.type,
              minPercent: a.minPercent,
              recordingsCount: a.recordingsCount,
            ),
        ],
      ));
    }
    return ParsedTimetable(
      SemesterInfo(
        id: semesterId,
        name: semesterName.trim(),
        start: start!,
        end: end!,
        weekStart: weekStart,
        visibleDays: days,
      ),
      built,
      base: into,
      daysOff: [
        for (final d in daysOff)
          if (d.included)
            NoClassRange(
              id: ScheduleRepository.newId(),
              semesterId: semesterId,
              start: d.start,
              end: d.end,
              label: d.name,
            ),
      ],
    );
  }

  static List<Object?> _list(Object? value) => value is List ? value : const [];

  static Map<String, Object?> _map(Object? value, String what) =>
      value is Map<String, Object?>
      ? value
      : throw FormatException('A $what isn\'t an object with its details.');

  /// Direction marks a chatbot adds around names; they'd stay in them.
  static final _marks = RegExp(
    r'[\u200B\u200E\u200F\u202A-\u202E\u2066-\u2069]',
  );

  /// A text, or a number written without quotation marks (a course number).
  static String _text(Object? value) => switch (value) {
    String() => value.replaceAll(_marks, '').trim(),
    int() || bool() => '$value',
    double() when value == value.roundToDouble() => '${value.toInt()}',
    double() => '$value',
    _ => '',
  };

  static bool _yes(Object? value) =>
      const {'true', 'yes'}.contains(_text(value).toLowerCase());

  static SessionType _type(String key) =>
      _types[key] ?? SessionType.fromKey(key);

  /// "sunday", "Sun", "יום ראשון" or "א׳".
  static int? _weekday(Object? value) =>
      _weekdays[_text(value)
          .toLowerCase()
          .replaceFirst(RegExp(r'^יום\s+'), '')
          .replaceFirst(RegExp(r"['׳’.]$"), '')];

  /// YYYY-MM-DD, also with one digit, other separators or a time after it.
  /// Days written first aren't read: 01/12 can be December or January.
  static LocalDate? _date(Object? value) {
    final match = RegExp(r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})(?:[T ].*)?$')
        .firstMatch(_text(value));
    if (match == null) return null;
    // No such date, like February 31, is null too.
    return LocalDate.tryParse(
      '${match[1]}-${match[2]!.padLeft(2, '0')}-${match[3]!.padLeft(2, '0')}',
    );
  }

  /// 10:00, also 10.00, 10:00:00 or 10:00 AM.
  static int? _minutes(Object? value) {
    final match = RegExp(
      r'^(\d{1,2})[:.](\d{2})(?::\d{2})?\s*(?:([ap])\.?m\.?)?$',
      caseSensitive: false,
    ).firstMatch(_text(value));
    var hours = int.tryParse(match?[1] ?? '');
    final minutes = int.tryParse(match?[2] ?? '');
    if (hours == null || minutes == null || hours > 23 || minutes > 59) {
      return null;
    }
    final half = match![3]?.toLowerCase();
    if (half != null) {
      if (hours < 1 || hours > 12) return null;
      hours = hours % 12 + (half == 'p' ? 12 : 0);
    }
    return hours * 60 + minutes;
  }

  /// 80, "80%" or 0.8.
  static int? _percent(Object? value) {
    final number = double.tryParse(_text(value).replaceAll('%', '').trim());
    if (number == null) return null;
    final percent = (number > 0 && number < 1 ? number * 100 : number).round();
    return percent >= 1 && percent <= 100 ? percent : null;
  }

  /// What's inside a Markdown link, which chatbots make of any address.
  static String _address(Object? value) {
    final text = _text(value);
    return RegExp(r'\]\(([^)\s]+)\)').firstMatch(text)?[1] ?? text;
  }

  static String _email(Object? value) {
    final text = _address(value).replaceFirst(RegExp('^mailto:'), '');
    return isEmailAddress(text) ? text : '';
  }

  /// A web address, or nothing.
  static String _link(Object? value) {
    final text = _address(value);
    final web = RegExp(r'^(https?://)?[^\s/:@]+\.[^\s/:@]+(:\d+)?([/?#]\S*)?$');
    return web.hasMatch(text) ? text : '';
  }
}

typedef ParsedCourse = ({
  CourseInfo course,
  List<MeetingRule> meetings,
  List<AttendanceRequirement> requirements,
});

/// A timetable ready to save: a semester and its courses.
class ParsedTimetable {
  const ParsedTimetable(
    this.semester,
    this.courses, {
    this.base,
    this.daysOff = const [],
  });

  final SemesterInfo semester;

  /// The semester as it was, when the courses go into an existing one: only
  /// what changed is written (a day its meetings need shown).
  final SemesterInfo? base;
  final List<ParsedCourse> courses;
  final List<NoClassRange> daysOff;

  int get meetingCount => courses.fold(0, (n, c) => n + c.meetings.length);

  /// Reads a complete file: throws [FormatException] saying what's wrong or
  /// missing (the app's import fills gaps in with [TimetableDraft]).
  factory ParsedTimetable.parse(String text) {
    final draft = TimetableDraft.read(text);
    final gaps = draft.gaps;
    if (gaps.isNotEmpty) throw FormatException(gaps.first.message);
    return draft.build();
  }

  /// Adds everything as a new semester, or the courses to [base]: existing
  /// data isn't touched. All of it, with the [holidays] (days without
  /// classes, by name), or nothing.
  Future<void> save(
    ScheduleRepository repo, {
    Map<LocalDate, String> holidays = const {},
  }) => repo.db.transaction(() async {
    await repo.saveSemester(semester, base: base);
    for (final c in courses) {
      await repo.saveCourse(
        c.course,
        meetings: c.meetings,
        requirements: c.requirements,
      );
    }
    for (final d in daysOff) {
      await repo.saveNoClassRange(d);
    }
    if (holidays.isNotEmpty) {
      await repo.applyHolidays(semester.id, add: holidays);
    }
  });
}
