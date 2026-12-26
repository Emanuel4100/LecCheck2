import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/local_date.dart';
import '../../domain/occurrence.dart';
import '../../domain/recording_match.dart';
import '../../domain/schedule_types.dart';
import '../../domain/semester_data.dart';
import '../db/schedule_repository.dart';
import '../dev/dev_log.dart';
import 'match_report.dart';
import 'panopto_api.dart';
import 'panopto_connection.dart';
import 'recording_cache.dart';

/// A group question from the last look, with its course.
class OpenGroupQuestion {
  const OpenGroupQuestion(this.courseId, this.question);

  factory OpenGroupQuestion.fromJson(Map<String, Object?> json) {
    final options = json['options'] as List? ?? const [];
    final hint = json['hint'] as String?;
    return OpenGroupQuestion(
      json['courseId'] as String? ?? '',
      GroupQuestion(
        meetingId: json['meetingId'] as String? ?? '',
        options: [
          for (final o in options)
            if (o is Map)
              GroupOption(
                group: o['group'] as String? ?? '',
                room: o['room'] as String?,
                type: o['type'] == null
                    ? null
                    : SessionType.fromKey(o['type'] as String?),
              ),
        ],
        suggested: json['suggested'] as String?,
        hint: GroupHint.values.where((h) => h.name == hint).firstOrNull,
      ),
    );
  }

  final String courseId;
  final GroupQuestion question;

  Map<String, Object?> toJson() => {
    'courseId': courseId,
    'meetingId': question.meetingId,
    'options': [
      for (final o in question.options)
        {'group': o.group, 'room': o.room, 'type': o.type?.key},
    ],
    'suggested': question.suggested,
    'hint': question.hint?.name,
  };
}

/// What the last look found, kept on this device for Settings and the
/// course pages.
class LinkerReport {
  const LinkerReport({
    this.at,
    this.written = 0,
    this.error,
    this.questions = const [],
    this.chooseFolder = const [],
    this.courses = const [],
  });

  factory LinkerReport.fromJson(Map<String, Object?> json) => LinkerReport(
    at: switch (json['at']) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => null,
    },
    written: json['written'] as int? ?? 0,
    error: json['error'] as String?,
    questions: [
      for (final q in json['questions'] as List? ?? const [])
        if (q is Map) OpenGroupQuestion.fromJson(q.cast()),
    ],
    chooseFolder: [
      for (final id in json['chooseFolder'] as List? ?? const [])
        if (id is String) id,
    ],
  );

  /// When the last look finished.
  final DateTime? at;

  /// Links it wrote.
  final int written;

  /// A [PanoptoException.code], or null when it went fine.
  final String? error;
  final List<OpenGroupQuestion> questions;

  /// Courses whose number found several folders: the user picks.
  final List<String> chooseFolder;

  /// What happened in each course, for Developer mode. Only from a look in
  /// this run of the app: never saved.
  final List<CourseLook> courses;

  Map<String, Object?> toJson() => {
    'at': at?.millisecondsSinceEpoch,
    'written': written,
    'error': error,
    'questions': [for (final q in questions) q.toJson()],
    'chooseFolder': chooseFolder,
  };
}

/// A link a look found, for "Found recently" (kept 7 days on the device).
class FoundEntry {
  const FoundEntry({
    required this.sessionId,
    required this.courseId,
    required this.courseName,
    required this.date,
    required this.startMin,
    required this.type,
    required this.at,
  });

  static FoundEntry? fromJson(Map<String, Object?> json) {
    final date = LocalDate.tryParse(json['date'] as String?);
    final at = json['at'];
    final session = json['session'];
    if (date == null || at is! int || session is! String) return null;
    return FoundEntry(
      sessionId: session,
      courseId: json['course'] as String? ?? '',
      courseName: json['name'] as String? ?? '',
      date: date,
      startMin: json['start'] as int? ?? 0,
      type: SessionType.fromKey(json['type'] as String?),
      at: DateTime.fromMillisecondsSinceEpoch(at),
    );
  }

  final String sessionId;
  final String courseId;

  /// The course's name when it was found (the course may be gone since).
  final String courseName;
  final LocalDate date;
  final int startMin;
  final SessionType type;

  /// When it was found.
  final DateTime at;

  Map<String, Object?> toJson() => {
    'session': sessionId,
    'course': courseId,
    'name': courseName,
    'date': date.toIso(),
    'start': startMin,
    'type': type.key,
    'at': at.millisecondsSinceEpoch,
  };
}

/// What Panopto has for one session ([RecordingLinker.check]).
class SessionCheck {
  const SessionCheck({
    this.found,
    this.question,
    this.outcome,
    this.sameDay = const [],
    this.noFolder = false,
  });

  /// The recording that fits the session, its own link left out.
  final PanoptoRecording? found;

  /// Several groups were recorded at its time and the meeting has none
  /// chosen: which one is the user's?
  final GroupQuestion? question;

  /// Why it has no [found] recording (or [SessionOutcome.found]).
  final SessionOutcome? outcome;

  /// The course's finished recordings on the session's date, by start, for
  /// picking one by hand.
  final List<RecordingDetail> sameDay;

  /// The course has no Panopto folder (none found by its number, or set to
  /// none).
  final bool noFolder;
}

/// How much of Panopto a look reads.
enum LookMode {
  /// Every folder's whole list: a button, or a changed folder or group.
  full,

  /// Only what's new since this device last read (automatic looks), and
  /// nothing for a course whose finished classes all have a link.
  newOnly,
}

/// What a look is doing, for the progress bar.
enum LookStep { folders, reading, matching }

class LookProgress {
  const LookProgress({
    required this.course,
    required this.courses,
    required this.courseName,
    required this.step,
    this.folder,
    this.foldersDone = 0,
    this.folders = 0,
  });

  /// The course being looked at, from 0.
  final int course;
  final int courses;
  final String courseName;
  final LookStep step;

  /// The folder being read: its path below the course's folder
  /// (`Recitations › Week 5`), or the course folder's name.
  final String? folder;
  final int foldersDone;
  final int folders;

  /// How far the whole look is, 0 to 1.
  double get fraction {
    if (courses == 0) return 0;
    final within = switch (step) {
      LookStep.folders => 0.0,
      LookStep.reading => foldersDone / (folders + 1),
      LookStep.matching => folders / (folders + 1),
    };
    return ((course + within) / courses).clamp(0.0, 1.0);
  }
}

/// A folder of a course's tree: [path] is the names below the course's
/// folder (empty for the course's folder itself).
class _TreeFolder {
  const _TreeFolder(this.ref, this.path, this.depth);
  final PanoptoFolderRef ref;
  final List<String> path;
  final int depth;

  String get label => path.isEmpty ? ref.name : path.join(' › ');
}

/// What reading a course's folders gave.
class _CourseRead {
  const _CourseRead(this.recordings, this.errors, this.folders, this.capped);
  final List<PanoptoRecording> recordings;
  final List<String> errors;
  final List<FolderLook> folders;
  final bool capped;
}

/// Finds each session's Panopto recording and fills in its link, on this
/// device (the links reach the user's other devices through sync).
class RecordingLinker {
  RecordingLinker({
    required this.repo,
    required this.connection,
    required this.prefs,
    RecordingCache? cache,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _cache = cache ?? RecordingCache.onDevice();

  final ScheduleRepository repo;
  final PanoptoConnection connection;
  final SharedPreferencesWithCache prefs;
  final RecordingCache _cache;
  final DateTime Function() _clock;

  /// Looks run by themselves at most this often.
  static const interval = Duration(hours: 3);

  /// Semesters that ended this long ago still get their links.
  static const afterSemester = Duration(days: 30);

  /// A course's folders are read this deep below its own, and at most this
  /// many in all (67504: 2 levels, about 31 folders by the semester's end).
  static const maxDepth = 4;
  static const maxFolders = 80;

  /// Requests sent side by side.
  static const parallel = 3;

  /// Automatic looks ask a folder for its sub-folders again after this
  /// (only folders that had some: where a new "Week 9" appears).
  static const treeAge = Duration(hours: 24);

  /// Automatic looks read a folder whose newest recording is this recent.
  static const recentDays = 14;

  /// … or whose recordings are this close to a class still waiting.
  static const nearDays = 3;

  /// "Found recently" shows the links found in this time.
  static const foundFor = Duration(days: 7);

  /// After the account said another device looked, automatic looks don't
  /// ask again for this long.
  static const askAgain = Duration(minutes: 30);

  static const _reportKey = 'panopto.report';
  static const _startedKey = 'panopto.started';
  static const _foundKey = 'panopto.found';
  static const _deniedKey = 'panopto.denied';

  /// The links found in the last [foundFor], newest first.
  List<FoundEntry> get found {
    final raw = prefs.getString(_foundKey);
    if (raw == null) return const [];
    try {
      final since = _clock().subtract(foundFor);
      return [
          for (final e in jsonDecode(raw) as List)
            if (e is Map) ?FoundEntry.fromJson(e.cast()),
        ].where((e) => e.at.isAfter(since)).toList()
        ..sort((a, b) => b.at.compareTo(a.at));
    } on Object {
      return const [];
    }
  }

  /// Adds the links a look wrote to [found]; a session found again keeps
  /// only its newest entry.
  Future<void> _remember(
    List<(FoundRecording, String)> written,
    DateTime at,
  ) async {
    if (written.isEmpty) return;
    final fresh = [
      for (final (f, courseName) in written)
        FoundEntry(
          sessionId: f.session.id,
          courseId: f.session.courseId,
          courseName: courseName,
          date: f.session.date,
          startMin: f.session.startMin,
          type: f.session.type,
          at: at,
        ),
    ];
    final ids = {for (final e in fresh) e.sessionId};
    final all = [
      ...fresh,
      for (final e in found)
        if (!ids.contains(e.sessionId)) e,
    ];
    await prefs.setString(
      _foundKey,
      jsonEncode([for (final e in all) e.toJson()]),
    );
  }

  LinkerReport get report {
    final raw = prefs.getString(_reportKey);
    if (raw == null) return const LinkerReport();
    try {
      return LinkerReport.fromJson((jsonDecode(raw) as Map).cast());
    } on Object {
      return const LinkerReport();
    }
  }

  Future<void> clearReport() async {
    await prefs.remove(_reportKey);
    await prefs.remove(_startedKey);
    await prefs.remove(_foundKey);
    await prefs.remove(_deniedKey);
    await _cache.clear();
  }

  /// The sub-folders this device reads with [folders] (a course's), as
  /// paths below them, from what it remembers.
  Future<List<String>> subfolders(List<PanoptoFolderRef> folders) async {
    final cache = await _cache.folders();
    final paths = <String>[];
    final seen = <String>{for (final f in folders) f.id};
    var level = [for (final f in folders) (f.id, <String>[])];
    for (var depth = 0; depth < maxDepth && level.isNotEmpty; depth++) {
      level = [
        for (final (id, path) in level)
          for (final c in cache[id]?.children ?? const <PanoptoFolderRef>[])
            if (seen.add(c.id)) (c.id, [...path, c.name]),
      ];
      paths.addAll([for (final (_, path) in level) path.join(' › ')]);
    }
    return paths;
  }

  /// Looks for recordings unless a look ran in the last [interval]
  /// ([force]: look anyway). [courseId]: only that course. [mode]: by
  /// default the whole lists when [force], only what's new otherwise.
  /// [afterClass]: a look right after a class: always runs, and neither
  /// claims the account's look nor delays the next one. Returns the
  /// report, or null when it didn't look (not connected, or too soon).
  Future<LinkerReport?> run({
    bool force = false,
    String? courseId,
    LookMode? mode,
    bool afterClass = false,
    void Function(LookProgress)? onProgress,
  }) async {
    final how = mode ?? (force ? LookMode.full : LookMode.newOnly);
    if (await connection.status() != PanoptoStatus.connected) return null;
    // Android's daily task runs in another isolate with its own cache.
    await prefs.reloadCache();
    _cache.reload();
    final now = _clock();
    SharedLook? shared;
    if (!afterClass) {
      bool within(String key, Duration d) {
        final at = prefs.getInt(key);
        return at != null && now.millisecondsSinceEpoch - at < d.inMilliseconds;
      }

      // Too soon by what this device knows: no request at all (a desktop
      // "comes back" every time its window gets the focus).
      if (!force &&
          (within(_startedKey, interval) || within(_deniedKey, askAgain))) {
        return null;
      }
      // With the account's vault, the 3 hours count for every device.
      try {
        shared = await connection.claimLook(force: force);
      } on PanoptoException catch (e) {
        // No answer: this device's own time decides, and the look shows why.
        DevLog.add('Panopto: the account\'s look not claimed ($e)');
      }
      if (shared != null && !shared.ok) {
        await prefs.setInt(_deniedKey, now.millisecondsSinceEpoch);
        return null;
      }
      // Before looking, so a second trigger meanwhile doesn't look again.
      await prefs.setInt(_startedKey, now.millisecondsSinceEpoch);
    }

    final previous = report;
    var written = 0;
    final questions = <OpenGroupQuestion>[
      // A look at one course keeps the other courses' questions.
      if (courseId != null)
        for (final q in previous.questions)
          if (q.courseId != courseId) q,
    ];
    final chooseFolder = <String>[
      if (courseId != null)
        for (final id in previous.chooseFolder)
          if (id != courseId) id,
    ];
    String? error;
    final looks = <CourseLook>[];
    final newLinks = <(FoundRecording, String)>[];
    try {
      final api = await connection.api();
      if (api == null) return null;
      final today = LocalDate.today(now);
      final window = await repo.loadWindow(
        today.addDays(-afterSemester.inDays),
        today,
      );
      final folders = await repo.panoptoFolders();
      final groups = await repo.panoptoGroups();
      final courses = [
        for (final data in window.semesters)
          for (final course in data.courses)
            if (courseId == null || course.id == courseId) (data, course),
      ];
      for (final (index, (data, course)) in courses.indexed) {
        void progress(
          LookStep step, {
          String? folder,
          int done = 0,
          int total = 0,
        }) => onProgress?.call(
          LookProgress(
            course: index,
            courses: courses.length,
            courseName: course.name,
            step: step,
            folder: folder,
            foldersDone: done,
            folders: total,
          ),
        );
        progress(LookStep.folders);
        CourseLook skip(String why) => CourseLook(
          courseId: course.id,
          courseName: course.name,
          code: course.code,
          skipped: why,
        );
        final requestsBefore = api.requests;
        final refs = await _foldersOf(api, course, data.semester, folders);
        if (refs == null) {
          final hasCode = course.code.trim().isNotEmpty;
          if (hasCode) chooseFolder.add(course.id);
          looks.add(
            skip(
              hasCode
                  ? 'no single folder found by the course number'
                  : 'no course number to find its folder by',
            ),
          );
          continue;
        }
        if (refs.isEmpty) {
          looks.add(skip('folder set to none'));
          continue;
        }
        final sessions = window.index.forCourse(course.id);
        // Nothing waiting: no request, the remembered recordings only.
        final offline =
            how == LookMode.newOnly &&
            !sessions.any((s) => RecordingMatcher.isWaiting(s, now));
        final read = await _readCourse(
          api,
          refs,
          data.semester,
          mode: how,
          offline: offline,
          sessions: sessions,
          onFolder: (label, done, total) => progress(
            LookStep.reading,
            folder: label,
            done: done,
            total: total,
          ),
        );
        progress(
          LookStep.matching,
          total: read.folders.length,
          done: read.folders.length,
        );
        final result = RecordingMatcher.match(
          recordings: read.recordings,
          sessions: sessions,
          meetings: data.meetingsOf(course.id),
          groups: groups,
          now: now,
          courseCode: course.code,
        );
        for (final MapEntry(key: meetingId, value: group)
            in result.learnedGroups.entries) {
          await repo.setPanoptoGroup(meetingId, group);
          DevLog.add('Panopto: group $group learned from pasted links');
        }
        final changed = await repo.setFoundRecordings(result.links);
        newLinks.addAll([for (final f in changed) (f, course.name)]);
        final wrote = changed.length;
        written += wrote;
        questions.addAll([
          for (final q in result.questions) OpenGroupQuestion(course.id, q),
        ]);
        looks.add(
          CourseLook(
            courseId: course.id,
            courseName: course.name,
            code: course.code,
            folders: refs,
            recordingsRead: read.recordings.length,
            error: read.errors.isEmpty ? null : read.errors.join('; '),
            details: result.details,
            written: wrote,
            read: offline
                ? 'from memory: no class waiting for a link'
                : how == LookMode.full
                ? 'whole lists'
                : 'only what\'s new',
            requests: api.requests - requestsBefore,
            folderLooks: read.folders,
            capped: read.capped,
          ),
        );
      }
    } on PanoptoException catch (e) {
      error = e.code;
      DevLog.add('Panopto look failed: $e');
      // A passing problem (no connection yet, Panopto busy) doesn't wait
      // 3 hours: the next start or return to the app looks again.
      if (e.isPassing && !afterClass) await _giveBack(shared);
    } finally {
      await _cache.save(now);
      await _remember(newLinks, _clock());
    }
    final next = LinkerReport(
      at: _clock(),
      written: written,
      error: error,
      questions: questions,
      chooseFolder: chooseFolder,
      courses: looks,
    );
    await prefs.setString(_reportKey, jsonEncode(next.toJson()));
    DevLog.add(
      'Panopto: $written links, ${questions.length} questions'
      '${error == null ? '' : ', $error'}',
    );
    return next;
  }

  /// What Panopto has for one [session], asked from its session sheet
  /// ("Find in Panopto"). The session's own link (pasted or removed) is
  /// left out, so the answer can be compared with it. Reads the course's
  /// whole lists, writes no link, and doesn't count as the account's look.
  /// Throws [PanoptoException].
  Future<SessionCheck> check(Occurrence session) async {
    final api = await connection.api();
    if (api == null) throw const PanoptoException('reconnect');
    final course = await _courseOf(session.courseId, near: session.date);
    if (course == null) return const SessionCheck(noFolder: true);
    final (:data, :sessions) = course;
    final info = data.course(session.courseId)!;
    final refs = await _foldersOf(
      api,
      info,
      data.semester,
      await repo.panoptoFolders(),
    );
    if (refs == null || refs.isEmpty) return const SessionCheck(noFolder: true);
    final recordings = await _readWhole(api, refs, data.semester, sessions);
    final result = RecordingMatcher.match(
      recordings: recordings,
      sessions: [
        for (final s in sessions)
          if (s.id == session.id) withoutLink(s) else s,
      ],
      meetings: data.meetingsOf(info.id),
      groups: await repo.panoptoGroups(),
      now: _clock(),
      courseCode: info.code,
    );
    final found = result.links
        .where((f) => f.session.id == session.id)
        .firstOrNull;
    final outcome = result.details.sessions
        .where((d) => d.session.id == session.id)
        .firstOrNull
        ?.outcome;
    return SessionCheck(
      found: found?.recording,
      question: found != null
          ? null
          : result.questions
                .where((q) => q.meetingId == session.meetingId)
                .firstOrNull,
      outcome: found != null
          ? SessionOutcome.found
          : outcome ?? SessionOutcome.notOver,
      sameDay: [
        for (final r in result.details.recordings)
          if (r.start.date == session.date &&
              r.outcome != RecordingOutcome.otherCourse &&
              r.outcome != RecordingOutcome.processing)
            r,
      ]..sort((a, b) => a.start.minute.compareTo(b.start.minute)),
    );
  }

  /// The groups recorded at [meetingId]'s times, whatever group is chosen
  /// for it now: for changing it on the course page. Throws
  /// [PanoptoException].
  Future<List<GroupOption>> groupOptions(
    String courseId,
    String meetingId,
  ) async {
    final api = await connection.api();
    if (api == null) throw const PanoptoException('reconnect');
    final course = await _courseOf(courseId);
    if (course == null) return const [];
    final (:data, :sessions) = course;
    final info = data.course(courseId)!;
    final refs = await _foldersOf(
      api,
      info,
      data.semester,
      await repo.panoptoFolders(),
    );
    if (refs == null || refs.isEmpty) return const [];
    final recordings = await _readWhole(api, refs, data.semester, sessions);
    final meetingSessions = [
      for (final s in sessions)
        // Every past session of the meeting, its own links left out, so
        // each one shows the groups recorded at its time.
        if (s.meetingId == meetingId) withoutLink(s),
    ];
    final result = RecordingMatcher.match(
      recordings: recordings,
      sessions: meetingSessions,
      meetings: data.meetingsOf(courseId),
      groups: const {},
      now: _clock(),
      courseCode: info.code,
    );
    final question = result.questions
        .where((q) => q.meetingId == meetingId)
        .firstOrNull;
    if (question != null) return question.options;
    // One group (or none named) at its times.
    final seen = <String, GroupOption>{};
    for (final f in result.links) {
      final r = f.recording;
      if (r.group == null) continue;
      seen[r.group!] = GroupOption(group: r.group!, room: r.room, type: r.type);
    }
    return seen.values.toList()..sort((a, b) => a.group.compareTo(b.group));
  }

  /// [s] as if it had no link: neither pasted, found, nor removed.
  static Occurrence withoutLink(Occurrence s) => Occurrence(
    id: s.id,
    meetingId: s.meetingId,
    courseId: s.courseId,
    type: s.type,
    originalDate: s.originalDate,
    date: s.date,
    startMin: s.startMin,
    endMin: s.endMin,
    location: s.location,
    status: s.status,
    explicitStatus: s.explicitStatus,
    noClassDay: s.noClassDay,
    isMoved: s.isMoved,
    isOneOff: s.isOneOff,
    number: s.number,
    notes: s.notes,
    recordingUrl: null,
    excluded: s.excluded,
    subject: s.subject,
    notRecorded: s.notRecorded,
  );

  /// The semester holding [courseId] (the one around [near] first, then the
  /// newest), with the course's sessions.
  Future<({SemesterData data, List<Occurrence> sessions})?> _courseOf(
    String courseId, {
    LocalDate? near,
  }) async {
    final semesters = [...await repo.semesters()]
      ..sort((a, b) => b.start.compareTo(a.start));
    final ordered = [
      if (near != null)
        for (final s in semesters)
          if (!near.isBefore(s.start) && !s.end.isBefore(near)) s,
      ...semesters,
    ];
    for (final semester in ordered) {
      final window = await repo.loadWindow(semester.start, semester.end);
      for (final data in window.semesters) {
        if (data.semester.id == semester.id && data.course(courseId) != null) {
          return (data: data, sessions: window.index.forCourse(courseId));
        }
      }
    }
    return null;
  }

  /// The course's folders: the saved ones, or found by its number (and
  /// saved). Null when there's no single folder to take.
  Future<List<PanoptoFolderRef>?> _foldersOf(
    PanoptoApi api,
    CourseInfo course,
    SemesterInfo semester,
    Map<String, List<PanoptoFolderRef>?> saved,
  ) async {
    final refs = saved[course.id];
    if (refs != null) return refs;
    final found = await _findFolders(api, course, semester);
    if (found != null) await repo.setPanoptoFolders(course.id, found);
    return found;
  }

  /// The recordings of [refs] and every folder inside them, whole lists
  /// (and remembered for the next look).
  Future<List<PanoptoRecording>> _readWhole(
    PanoptoApi api,
    List<PanoptoFolderRef> refs,
    SemesterInfo semester,
    List<Occurrence> sessions,
  ) async {
    _cache.reload();
    try {
      final read = await _readCourse(
        api,
        refs,
        semester,
        mode: LookMode.full,
        sessions: sessions,
      );
      return read.recordings;
    } finally {
      await _cache.save(_clock());
    }
  }

  /// Reads the recordings of [roots] (a course's folders) and of every
  /// folder inside them, since a week before the semester: whole lists in
  /// [LookMode.full]; otherwise only what's new, and only in folders that
  /// may have something new. [offline]: no request at all, only what this
  /// device remembers.
  Future<_CourseRead> _readCourse(
    PanoptoApi api,
    List<PanoptoFolderRef> roots,
    SemesterInfo semester, {
    required LookMode mode,
    required List<Occurrence> sessions,
    bool offline = false,
    void Function(String label, int done, int total)? onFolder,
  }) async {
    final now = _clock();
    final cache = await _cache.folders();
    final since = semester.start.addDays(-7);
    final full = mode == LookMode.full && !offline;

    // The tree, a level at a time.
    final tree = <_TreeFolder>[];
    final seen = <String>{};
    final relisted = <String>{};
    var capped = false;
    var level = [
      for (final r in roots)
        if (seen.add(r.id)) _TreeFolder(r, const [], 0),
    ];
    while (level.isNotEmpty) {
      final room = maxFolders - tree.length;
      if (level.length > room) {
        level = level.sublist(0, room);
        capped = true;
      }
      tree.addAll(level);
      final parents = [
        for (final f in level)
          if (f.depth < maxDepth) f,
      ];
      if (parents.isEmpty) break;
      final children = await _pool(parents, (f) async {
        final cached = cache[f.ref.id];
        final known = cached?.children;
        final at = cached?.childrenAt;
        final stale = at == null || now.difference(at) > treeAge;
        final ask =
            !offline && (full || known == null || (known.isNotEmpty && stale));
        if (!ask) return known ?? const <PanoptoFolderRef>[];
        final found = await _childrenOf(api, f.ref.id);
        cache.putIfAbsent(f.ref.id, CachedFolder.new)
          ..name = f.ref.name
          ..children = found
          ..childrenAt = now;
        relisted.add(f.ref.id);
        return found;
      });
      level = [
        for (final (i, f) in parents.indexed)
          for (final c in children[i])
            if (seen.add(c.id))
              _TreeFolder(c, [...f.path, c.name], f.depth + 1),
      ];
    }

    // Then each folder's recordings.
    final waiting = [
      for (final s in sessions)
        if (RecordingMatcher.isWaiting(s, now)) s.date,
    ];
    var done = 0;
    final reads = await _pool(tree, (f) async {
      onFolder?.call(f.label, done, tree.length);
      final id = f.ref.id;
      final cached = cache[id];
      final kind = offline
          ? FolderRead.remembered
          : full || cached?.readAt == null
          ? FolderRead.whole
          : _worthReading(cached!, waiting, now, relisted.contains(id))
          ? FolderRead.newOnly
          : FolderRead.remembered;
      String? problem;
      try {
        switch (kind) {
          case FolderRead.whole:
            final list = await api.folderRecordings(id, since: since);
            cache.putIfAbsent(id, CachedFolder.new)
              ..name = f.ref.name
              ..recordings = list
              ..fullAt = now
              ..readAt = now;
          case FolderRead.newOnly:
            final entry = cached!;
            final fresh = await api.newRecordings(
              id,
              known: {for (final r in entry.recordings) r.id},
              unfinished: {
                for (final r in entry.recordings)
                  if (!r.complete) r.id,
              },
              since: since,
            );
            final byId = {
              for (final r in entry.recordings) r.id: r,
              for (final r in fresh) r.id: r,
            };
            entry
              ..name = f.ref.name
              ..recordings = (byId.values.toList()
                ..sort((a, b) => _startOf(b).compareTo(_startOf(a))))
              ..readAt = now;
          case FolderRead.remembered:
          case FolderRead.failed:
        }
      } on PanoptoException catch (e) {
        // A folder that's gone or no longer visible gives no recordings;
        // other errors stop the look.
        if (e.code != 'not_found' && e.code != 'forbidden') rethrow;
        problem = e.code;
      }
      done++;
      onFolder?.call(f.label, done, tree.length);
      final recordings = problem != null
          ? const <PanoptoRecording>[]
          : [
              for (final r in cache[id]?.recordings ?? const [])
                if (!r.wallStart.date.isBefore(since)) r.inFolder(id, f.path),
            ];
      return (
        recordings,
        FolderLook(
          path: f.label,
          recordings: recordings.length,
          read: problem == null ? kind : FolderRead.failed,
          problem: problem,
        ),
      );
    });
    return _CourseRead(
      [for (final (list, _) in reads) ...list],
      [
        for (final (_, look) in reads)
          if (look.problem != null) '${look.path}: ${look.problem}',
      ],
      [for (final (_, look) in reads) look],
      capped,
    );
  }

  /// Whether an automatic look should ask a folder it read before for
  /// what's new: one with a recording still processing, a recent one, or
  /// recordings near a class still waiting for its link; an empty one
  /// with no folders inside (a week made ahead), or with folders whose
  /// list was asked for again in this look (once a day).
  static bool _worthReading(
    CachedFolder folder,
    List<LocalDate> waiting,
    DateTime now,
    bool relisted,
  ) {
    final recordings = folder.recordings;
    if (recordings.isEmpty) {
      return (folder.children?.isEmpty ?? true) || relisted;
    }
    if (recordings.any((r) => !r.complete)) return true;
    final dates = [for (final r in recordings) r.wallStart.date]
      ..sort((a, b) => a.compareTo(b));
    final today = LocalDate.today(now);
    if (dates.last.daysUntil(today) <= recentDays) return true;
    final from = dates.first.addDays(-nearDays);
    final to = dates.last.addDays(nearDays);
    return waiting.any((d) => !d.isBefore(from) && !d.isAfter(to));
  }

  static int _startOf(PanoptoRecording r) =>
      r.wallStart.date.epochDay * 1440 + r.wallStart.minute;

  /// A folder's sub-folders; none when it's gone or not visible.
  static Future<List<PanoptoFolderRef>> _childrenOf(
    PanoptoApi api,
    String id,
  ) async {
    try {
      return await api.childFolders(id);
    } on PanoptoException catch (e) {
      if (e.code == 'not_found' || e.code == 'forbidden') return const [];
      rethrow;
    }
  }

  /// [work] on each of [items], [parallel] at a time; results in order.
  static Future<List<R>> _pool<T, R>(
    List<T> items,
    Future<R> Function(T) work,
  ) async {
    final results = List<R?>.filled(items.length, null);
    var next = 0;
    Future<void> worker() async {
      while (next < items.length) {
        final i = next++;
        results[i] = await work(items[i]);
      }
    }

    await Future.wait([
      for (var i = 0; i < parallel && i < items.length; i++) worker(),
    ]);
    return [for (final r in results) r as R];
  }

  /// Lets the next start look again: gives back the account's claim, or
  /// this device's time.
  Future<void> _giveBack(SharedLook? shared) async {
    await prefs.remove(_startedKey);
    try {
      await shared?.cancel();
    } on PanoptoException catch (e) {
      DevLog.add('Panopto: the account\'s look not given back ($e)');
    }
  }

  /// The course's folders found by its number: the one folder whose name
  /// has it (a folder found with folders inside it: the top one), or the
  /// one of the semester's academic year (`2026-27`). Null when there's no
  /// number, nothing, or several to choose from; `[]` is never returned,
  /// so "none" stays the user's choice.
  static Future<List<PanoptoFolderRef>?> _findFolders(
    PanoptoApi api,
    CourseInfo course,
    SemesterInfo semester,
  ) async {
    final code = course.code.trim();
    if (code.isEmpty) return null;
    final number = RegExp('(^|\\D)${RegExp.escape(code)}(\\D|\$)');
    final matching = [
      for (final f in await api.searchFolders(code))
        if (number.hasMatch(f.name)) f,
    ];
    final ids = {for (final f in matching) f.id};
    final found = [
      for (final f in matching)
        if (!ids.contains(f.parentId)) f,
    ];
    if (found.length == 1) return found;
    final year = academicYear(semester.start);
    final thisYear = [
      for (final f in found)
        if (f.name.contains(year)) f,
    ];
    return thisYear.length == 1 ? thisYear : null;
  }

  /// HUJI's folder prefix for the academic year a semester starting on
  /// [start] belongs to: `2026-27` from August 2026 to July 2027.
  static String academicYear(LocalDate start) {
    final first = start.month >= 8 ? start.year : start.year - 1;
    return '$first-${((first + 1) % 100).toString().padLeft(2, '0')}';
  }
}
