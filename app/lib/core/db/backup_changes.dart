import 'dart:convert';

/// Rows by table name, then by id: one state of the data.
typedef DataState = Map<String, Map<String, Map<String, Object?>>>;

enum ChangeKind { added, removed, changed }

/// A semester that comes, goes or changes (its name, dates or week).
class SemesterChange {
  const SemesterChange(this.kind, this.name);

  final ChangeKind kind;
  final String name;
}

/// A course that comes, goes or changes, with how much of it does.
class CourseChange {
  const CourseChange({
    required this.kind,
    required this.name,
    required this.semester,
    required this.colorKey,
    this.details = false,
    this.meetings = 0,
    this.marks = 0,
    this.classDetails = 0,
  });

  final ChangeKind kind;
  final String name;
  final String semester;
  final String colorKey;

  /// Its own fields or attendance requirements differ.
  final bool details;

  /// Meetings that come, go or differ.
  final int meetings;

  /// Classes whose mark differs (one without a mark counts as one).
  final int marks;

  /// Classes whose mark stays, but whose notes, subject, recording, time,
  /// room or counting toward attendance differs.
  final int classDetails;
}

/// What a restore or an import does to the data the student sees. Rows of
/// deleted semesters, courses and meetings don't count: nothing shows them.
class BackupChanges {
  const BackupChanges({
    this.semesters = const [],
    this.courses = const [],
    this.noClassDays = false,
    this.settings = false,
    this.skipped = 0,
  });

  factory BackupChanges.between(
    DataState before,
    DataState after, {
    int skipped = 0,
  }) {
    final a = _Live(before);
    final b = _Live(after);

    final semesters = <SemesterChange>[];
    for (final id in {...a.semesters.keys, ...b.semesters.keys}) {
      final old = a.semesters[id];
      final next = b.semesters[id];
      final kind = _kind(old, next);
      if (kind == null) continue;
      semesters.add(SemesterChange(kind, (next ?? old)!['name']! as String));
    }

    final courses = <CourseChange>[];
    for (final id in {...a.courses.keys, ...b.courses.keys}) {
      final old = a.courses[id];
      final next = b.courses[id];
      final meetings = _differing(a.meetingsOf(id), b.meetingsOf(id));
      final oldClasses = a.classesOf(id);
      final newClasses = b.classesOf(id);
      var marks = 0;
      var classDetails = 0;
      for (final c in {...oldClasses.keys, ...newClasses.keys}) {
        final was = oldClasses[c];
        final now = newClasses[c];
        if (was?['status'] != now?['status']) {
          marks++;
        } else if (_classDetails(was) != _classDetails(now)) {
          classDetails++;
        }
      }
      final details =
          _differs(old, next) ||
          _differing(a.requirementsOf(id), b.requirementsOf(id)) > 0;
      if (!details && meetings + marks + classDetails == 0) continue;
      final shown = (next ?? old)!;
      courses.add(
        CourseChange(
          kind: old == null
              ? ChangeKind.added
              : next == null
              ? ChangeKind.removed
              : ChangeKind.changed,
          name: shown['name']! as String,
          semester:
              (next == null ? a : b).semesters[shown['semesterId']]!['name']!
                  as String,
          colorKey: shown['colorKey']! as String,
          details: details,
          meetings: meetings,
          marks: marks,
          classDetails: classDetails,
        ),
      );
    }

    // Days of a semester that comes or goes are part of that semester.
    bool stays(Map<String, Object?> r) =>
        a.semesters.containsKey(r['semesterId']) &&
        b.semesters.containsKey(r['semesterId']);
    return BackupChanges(
      semesters: semesters,
      courses: courses,
      noClassDays:
          _differing(_where(a.noClass, stays), _where(b.noClass, stays)) > 0,
      settings: _settings(before) != _settings(after),
      skipped: skipped,
    );
  }

  final List<SemesterChange> semesters;
  final List<CourseChange> courses;

  /// Holidays and no-class days differ in a semester that stays.
  final bool noClassDays;

  /// The synced settings (24-hour time, session numbers) differ.
  final bool settings;

  /// Rows this version can't read, left out.
  final int skipped;

  bool get isEmpty =>
      semesters.isEmpty && courses.isEmpty && !noClassDays && !settings;

  static ChangeKind? _kind(
    Map<String, Object?>? old,
    Map<String, Object?>? next,
  ) => old == null
      ? ChangeKind.added
      : next == null
      ? ChangeKind.removed
      : _differs(old, next)
      ? ChangeKind.changed
      : null;

  static bool _differs(Map<String, Object?>? a, Map<String, Object?>? b) {
    if (a == null || b == null) return !identical(a, b);
    return {...a.keys, ...b.keys}.any((k) => a[k] != b[k]);
  }

  static int _differing(
    Map<String, Map<String, Object?>> a,
    Map<String, Map<String, Object?>> b,
  ) => {...a.keys, ...b.keys}.where((id) => _differs(a[id], b[id])).length;

  /// What a class has besides its mark. A class nothing was saved for and
  /// one whose row holds only defaults look the same.
  static String _classDetails(Map<String, Object?>? row) => jsonEncode([
    row?['notes'] ?? '',
    row?['subject'] ?? '',
    row?['recordingUrl'],
    row?['recordingFound'],
    row?['movedDate'],
    row?['movedStartMin'],
    row?['movedEndMin'],
    row?['movedLocation'],
    row?['excluded'] ?? false,
  ]);

  static (Object?, Object?) _settings(DataState state) {
    final rows = _live(state['user_settings']).values;
    final row = rows.isEmpty ? null : rows.first;
    return (row?['use24h'], row?['meetingNumbers'] ?? true);
  }
}

Map<String, Map<String, Object?>> _where(
  Map<String, Map<String, Object?>> rows,
  bool Function(Map<String, Object?> row) test,
) => {
  for (final e in rows.entries)
    if (test(e.value)) e.key: e.value,
};

Map<String, Map<String, Object?>> _live(
  Map<String, Map<String, Object?>>? rows,
) => _where(rows ?? const {}, (r) => r['deleted'] != true);

/// The rows of a state that show: not deleted, nor inside something that is.
class _Live {
  _Live(DataState state)
    : semesters = _live(state['semesters']),
      noClass = _live(state['no_class_ranges']) {
    courses = _where(
      _live(state['courses']),
      (r) => semesters.containsKey(r['semesterId']),
    );
    for (final MapEntry(key: id, value: r) in _live(
      state['meetings'],
    ).entries) {
      if (courses.containsKey(r['courseId'])) {
        (_meetings[r['courseId']! as String] ??= {})[id] = r;
        _courseOf[id] = r['courseId']! as String;
      }
    }
    for (final MapEntry(key: id, value: r) in _live(
      state['requirements'],
    ).entries) {
      (_requirements[r['courseId']! as String] ??= {})[id] = r;
    }
    for (final MapEntry(key: id, value: r) in _live(
      state['session_overrides'],
    ).entries) {
      final course = _courseOf[r['meetingId']];
      if (course != null) (_classes[course] ??= {})[id] = r;
    }
  }

  final Map<String, Map<String, Object?>> semesters;
  final Map<String, Map<String, Object?>> noClass;
  late final Map<String, Map<String, Object?>> courses;
  final _courseOf = <String, String>{};
  final _meetings = <String, Map<String, Map<String, Object?>>>{};
  final _requirements = <String, Map<String, Map<String, Object?>>>{};
  final _classes = <String, Map<String, Map<String, Object?>>>{};

  Map<String, Map<String, Object?>> meetingsOf(String course) =>
      _meetings[course] ?? const {};
  Map<String, Map<String, Object?>> requirementsOf(String course) =>
      courses.containsKey(course)
      ? _requirements[course] ?? const {}
      : const {};
  Map<String, Map<String, Object?>> classesOf(String course) =>
      _classes[course] ?? const {};
}
