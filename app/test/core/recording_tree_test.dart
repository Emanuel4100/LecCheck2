import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/core/recordings/match_report.dart';
import 'package:leccheck/core/recordings/panopto_connection.dart';
import 'package:leccheck/core/recordings/recording_cache.dart';
import 'package:leccheck/core/recordings/recording_linker.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/occurrence.dart';
import 'package:leccheck/domain/occurrence_engine.dart';
import 'package:leccheck/domain/recording_match.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'fake_panopto.dart';

/// Course 67504 (Algorithms) as the owner's screenshots of 2026-11-30 show
/// it: the course folder holds `Lectures` and `Recitations`, each with a
/// folder per week, and nothing else; recordings are named by hand.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late ScheduleRepository repo;
  late FakePanopto panopto;
  late PanoptoConnection connection;
  late RecordingCache cache;
  late RecordingLinker linker;
  late SharedPreferencesWithCache prefs;
  late DateTime now;

  late FakeFolder course;
  late FakeFolder lectures;
  late FakeFolder recitations;
  final lectureWeeks = <int, FakeFolder>{};
  final recitationWeeks = <int, FakeFolder>{};

  final semester = SemesterInfo(
    id: 'sem',
    name: 'Semester A',
    start: LocalDate.parse('2026-10-11'),
    end: LocalDate.parse('2027-01-22'),
  );
  const algorithms = CourseInfo(
    id: 'c67504',
    semesterId: 'sem',
    name: 'אלגוריתמים',
    code: '67504',
  );
  MeetingRule meeting(String id, SessionType type, int weekday, int start) =>
      MeetingRule(
        id: id,
        courseId: algorithms.id,
        type: type,
        kind: MeetingKind.weekly,
        weekday: weekday,
        startMin: start,
        endMin: start + 105,
      );
  // Sunday 14:00 lecture, Wednesday 12:00 recitation.
  final meetings = [
    meeting('sunLecture', SessionType.lecture, DateTime.sunday, 14 * 60),
    meeting('wedRecitation', SessionType.practice, DateTime.wednesday, 720),
  ];

  /// Semester week [w]'s Sunday, plus [days], at [hour] (built from its
  /// fields: 25 October is 25 hours long).
  DateTime sunday(int w, {int days = 0, int hour = 0}) =>
      DateTime(2026, 10, 11 + 7 * (w - 1) + days, hour);

  FakeFolder weekOf(Map<int, FakeFolder> weeks, FakeFolder parent, int w) =>
      weeks[w] ??= panopto.addFolder('Week $w', parent: parent);

  /// Week [w]'s lecture, named by hand without its type ("Lectures" says
  /// it), and its recitation, unless [recitation] is false.
  void week(int w, {bool recitation = true}) {
    final s = sunday(w, hour: 14);
    panopto.addRecording(
      weekOf(lectureWeeks, lectures, w),
      'אלגוריתמים ${s.day}/${s.month}',
      s,
    );
    if (recitation) {
      panopto.addRecording(
        weekOf(recitationWeeks, recitations, w),
        'Recitation $w',
        sunday(w, days: 3, hour: 12),
      );
    }
  }

  Future<List<Occurrence>> sessions() async {
    final d = (await repo.loadSemesterData('sem'))!;
    return OccurrenceEngine.expand(
      semester: d.semester,
      meetings: d.meetings,
      overrides: d.overrides,
    ).all;
  }

  /// "meetingId date" of every session with a found link.
  Future<List<String>> linked() async => [
    for (final s in await sessions())
      if (s.recordingAuto && (s.recordingUrl ?? '').isNotEmpty)
        '${s.meetingId} ${s.date}',
  ]..sort();

  /// A look at 67504 now (never held back by the 3 hours).
  Future<LinkerReport> look({
    LookMode mode = LookMode.newOnly,
    void Function(LookProgress)? onProgress,
  }) async => (await linker.run(
    force: true,
    mode: mode,
    courseId: algorithms.id,
    onProgress: onProgress,
  ))!;

  int requests() => panopto.apiRequests.length;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    db = AppDatabase(NativeDatabase.memory());
    repo = ScheduleRepository(db);
    await repo.saveSemester(semester);
    await repo.saveCourse(
      algorithms,
      meetings: meetings,
      requirements: const [],
    );
    panopto = FakePanopto();
    lectureWeeks.clear();
    recitationWeeks.clear();
    course = panopto.addFolder('2026-27 -> 67504_1-אלגוריתמים');
    lectures = panopto.addFolder('Lectures', parent: course);
    recitations = panopto.addFolder('Recitations', parent: course);
    // Monday of week 6.
    now = DateTime(2026, 11, 16, 20);
    connection = PanoptoConnection(
      lock: MemoryLock(),
      client: panopto.client,
      browser: panopto.browser,
      clock: () => now,
      redirectUrl: 'https://sync.example/v1/panopto/done',
      networkRetry: Duration.zero,
    );
    prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    cache = RecordingCache();
    linker = RecordingLinker(
      repo: repo,
      connection: connection,
      prefs: prefs,
      cache: cache,
      clock: () => now,
    );
    await connection.connect(FakePanopto.setup);
  });

  tearDown(() => db.close());

  test('recordings in week folders are found, typed by their folder', () async {
    for (var w = 1; w <= 5; w++) {
      week(w);
    }
    week(6, recitation: false); // Wednesday of week 6 is still ahead.
    // A recitation of another group at the lecture's time, longer: only
    // its folder says it isn't a lecture.
    panopto.addRecording(
      weekOf(recitationWeeks, recitations, 3),
      'אלגוריתמים 25/10 קבוצה 2',
      sunday(3, hour: 14),
      minutes: 120,
    );
    final report = await look(mode: LookMode.full);
    expect(report.error, isNull);
    expect(await linked(), [
      'sunLecture 2026-10-11',
      'sunLecture 2026-10-18',
      'sunLecture 2026-10-25',
      'sunLecture 2026-11-01',
      'sunLecture 2026-11-08',
      'sunLecture 2026-11-15',
      'wedRecitation 2026-10-14',
      'wedRecitation 2026-10-21',
      'wedRecitation 2026-10-28',
      'wedRecitation 2026-11-04',
      'wedRecitation 2026-11-11',
    ]);
    final s25 = (await sessions()).firstWhere(
      (s) => s.meetingId == 'sunLecture' && s.date == LocalDate(2026, 10, 25),
    );
    final lecture3 = lectureWeeks[3]!.recordings.single['Urls']! as Map;
    expect(s25.recordingUrl, lecture3['ViewerUrl']);
    final courseLook = report.courses.single;
    expect(courseLook.read, 'whole lists');
    expect(
      courseLook.folderLooks.map((f) => f.path),
      containsAll([
        '2026-27 -> 67504_1-אלגוריתמים',
        'Lectures',
        'Recitations',
        'Lectures › Week 1',
        'Recitations › Week 5',
      ]),
    );
    expect(
      await linker.subfolders([
        PanoptoFolderRef(id: course.id, name: course.name),
      ]),
      containsAll(['Lectures', 'Recitations', 'Lectures › Week 6']),
    );
    final text = lookReportText(report.courses);
    expect(text, contains('Read: whole lists, '));
    expect(text, contains('  Recitations › Week 1: 1 recording (whole list)'));
    expect(
      text,
      contains('practice from folder "Recitations", group 2 from name'),
    );
    expect(text, contains('in Recitations › Week 3'));
  });

  test('links found are listed for 7 days, once per class', () async {
    week(1);
    await look(mode: LookMode.full);
    expect(linker.found, hasLength(2));
    expect(linker.found.first.courseName, 'אלגוריתמים');
    // Found again (after the user's "Put it back", say): one entry.
    await repo.clearFoundRecordings(courseId: algorithms.id);
    now = now.add(const Duration(days: 3));
    await look(mode: LookMode.full);
    expect(linker.found, hasLength(2));
    expect(linker.found.every((e) => e.at == now), isTrue);
    now = now.add(const Duration(days: 8));
    expect(linker.found, isEmpty);
  });

  test(
    'the folder search finds the course folder, not one inside it',
    () async {
      panopto.addFolder('67504 extra', parent: course);
      week(1);
      await look(mode: LookMode.full);
      expect(
        (await repo.panoptoFolders())[algorithms.id]!.single.id,
        course.id,
      );
    },
  );

  group('automatic looks read only what may be new', () {
    setUp(() async {
      for (var w = 1; w <= 4; w++) {
        week(w);
      }
      week(5, recitation: false); // Not uploaded yet: Wednesday 11/11 waits.
      week(6, recitation: false);
      weekOf(recitationWeeks, recitations, 5);
      weekOf(recitationWeeks, recitations, 6); // Made ahead, empty.
      await look(mode: LookMode.full);
      panopto.requests.clear();
      now = now.add(const Duration(hours: 1));
    });

    test(
      'recent and empty week folders only, then the new recording',
      () async {
        var report = await look();
        expect(report.courses.single.read, 'only what\'s new');
        // Lectures weeks 5–6 (recent), recitations week 4 (recent) and the
        // empty weeks 5–6; no sub-folder lists (asked an hour ago).
        final read = {
          for (final f in report.courses.single.folderLooks)
            if (f.read != FolderRead.remembered) f.path,
        };
        expect(read, {
          'Lectures › Week 5',
          'Lectures › Week 6',
          'Recitations › Week 4',
          'Recitations › Week 5',
          'Recitations › Week 6',
        });
        expect(requests(), 5);
        expect(report.written, 0);

        panopto.addRecording(
          recitationWeeks[5]!,
          'Recitation 5',
          DateTime(2026, 11, 11, 12),
        );
        panopto.requests.clear();
        report = await look();
        expect(report.written, 1);
        expect(await linked(), contains('wedRecitation 2026-11-11'));
        expect(requests(), 5);
      },
    );

    test('nothing waiting: no request at all', () async {
      panopto.addRecording(
        recitationWeeks[5]!,
        'Recitation 5',
        DateTime(2026, 11, 11, 12),
      );
      await look(mode: LookMode.full);
      panopto.requests.clear();
      final report = await look();
      expect(requests(), 0);
      expect(report.courses.single.read, contains('from memory'));
      // Matched from what's remembered: the links stay.
      expect(await linked(), hasLength(11));
    });

    test('a new week folder is noticed the next day', () async {
      final week7 = panopto.addFolder('Week 7', parent: recitations);
      await look();
      expect(panopto.requestsFor(week7, 'sessions'), 0);
      now = now.add(const Duration(hours: 24));
      panopto.addRecording(week7, 'Recitation 5', DateTime(2026, 11, 11, 12));
      panopto.requests.clear();
      final report = await look();
      expect(panopto.requestsFor(week7, 'sessions'), 1);
      expect(panopto.requestsFor(recitations, 'children'), 1);
      // Leaf folders aren't asked for sub-folders again.
      expect(panopto.requestsFor(recitationWeeks[4]!, 'children'), 0);
      expect(report.written, 1);
    });

    test('a full read forgets a deleted recording', () async {
      final gone = lectureWeeks[6]!.recordings.removeLast();
      expect(gone, isNotNull);
      await look(); // Only new: still remembered, still linked.
      expect(await linked(), contains('sunLecture 2026-11-15'));
      await repo.clearFoundRecordings(courseId: algorithms.id);
      await look(mode: LookMode.full);
      expect(await linked(), isNot(contains('sunLecture 2026-11-15')));
    });

    test('a recording still processing is asked for again', () async {
      final json = panopto.addRecording(
        recitationWeeks[5]!,
        'Recitation 5',
        DateTime(2026, 11, 11, 12),
        status: 3,
      );
      await look();
      expect(await linked(), isNot(contains('wedRecitation 2026-11-11')));
      json['Status'] = 4;
      final report = await look();
      expect(report.written, 1);
    });
  });

  test('an unreadable memory file means reading everything', () async {
    final dir = Directory.systemTemp.createTempSync('leccheck_cache');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/panopto_recordings.json')
      ..writeAsStringSync('{not json');
    linker = RecordingLinker(
      repo: repo,
      connection: connection,
      prefs: prefs,
      cache: RecordingCache(file: () async => file),
      clock: () => now,
    );
    week(1);
    final report = await look();
    expect(report.error, isNull);
    expect(report.courses.single.folderLooks.first.read, FolderRead.whole);
    expect(await linked(), hasLength(2));
    // Saved whole this time, and read back by the next linker.
    final again = RecordingLinker(
      repo: repo,
      connection: connection,
      prefs: prefs,
      cache: RecordingCache(file: () async => file),
      clock: () => now,
    );
    expect(
      await again.subfolders([
        PanoptoFolderRef(id: course.id, name: course.name),
      ]),
      ['Lectures', 'Recitations', 'Lectures › Week 1', 'Recitations › Week 1'],
    );
  });

  test('at most 80 folders are read', () async {
    for (var i = 0; i < 100; i++) {
      panopto.addFolder('Extra $i', parent: recitations);
    }
    final report = await look(mode: LookMode.full);
    expect(report.courses.single.folderLooks, hasLength(80));
    expect(report.courses.single.capped, isTrue);
  });

  test('too soon: an automatic look asks the account nothing', () async {
    final counting = _CountingConnection(
      lock: MemoryLock(),
      client: panopto.client,
      browser: panopto.browser,
      clock: () => now,
      redirectUrl: 'https://sync.example/v1/panopto/done',
      networkRetry: Duration.zero,
    );
    await counting.connect(FakePanopto.setup);
    linker = RecordingLinker(
      repo: repo,
      connection: counting,
      prefs: prefs,
      cache: cache,
      clock: () => now,
    );
    week(1);
    expect(await linker.run(courseId: algorithms.id), isNotNull);
    expect(counting.claims, 1);
    // Within 3 hours of this device's look (a window getting the focus).
    now = now.add(const Duration(hours: 1));
    expect(await linker.run(courseId: algorithms.id), isNull);
    expect(counting.claims, 1);
    // Later, another device has looked: asked once, then not for 30 min.
    now = now.add(const Duration(hours: 3));
    counting.open = false;
    expect(await linker.run(courseId: algorithms.id), isNull);
    now = now.add(const Duration(minutes: 10));
    expect(await linker.run(courseId: algorithms.id), isNull);
    expect(counting.claims, 2);
    now = now.add(const Duration(minutes: 25));
    counting.open = true;
    expect(await linker.run(courseId: algorithms.id), isNotNull);
    expect(counting.claims, 3);
  });

  test('a look after class neither waits for nor delays the others', () async {
    week(1);
    expect(await linker.run(courseId: algorithms.id), isNotNull);
    // Within 3 hours: an automatic look doesn't run, one after class does.
    expect(await linker.run(courseId: algorithms.id), isNull);
    expect(
      await linker.run(courseId: algorithms.id, afterClass: true),
      isNotNull,
    );
  });

  test('progress goes course by course and folder by folder', () async {
    week(1);
    week(2);
    final steps = <LookProgress>[];
    await look(mode: LookMode.full, onProgress: steps.add);
    expect(steps.first.step, LookStep.folders);
    expect(steps.last.step, LookStep.matching);
    expect(
      steps.map((p) => p.folder),
      containsAll(['Recitations › Week 2', 'Lectures › Week 1']),
    );
    final fractions = [for (final p in steps) p.fraction];
    for (var i = 1; i < fractions.length; i++) {
      expect(fractions[i], greaterThanOrEqualTo(fractions[i - 1]));
    }
    expect(fractions.last, lessThanOrEqualTo(1));
    expect(
      steps.every((p) => p.courses == 1 && p.courseName == 'אלגוריתמים'),
      isTrue,
    );
  });
}

/// A connection with an account vault whose looks are counted: [open] says
/// whether the account lets this device look now.
class _CountingConnection extends PanoptoConnection {
  _CountingConnection({
    required super.lock,
    super.client,
    super.browser,
    super.clock,
    super.redirectUrl,
    super.networkRetry,
  });

  var claims = 0;
  var open = true;

  @override
  Future<SharedLook?> claimLook({required bool force}) async {
    claims++;
    return SharedLook(open || force ? 1 : null, null);
  }
}
