import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/recordings_controller.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/core/recordings/panopto_connection.dart';
import 'package:leccheck/core/recordings/recording_linker.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/occurrence.dart';
import 'package:leccheck/domain/recording_match.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:leccheck/features/session/session_sheet.dart';
import 'package:leccheck/features/today/today_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../core/fake_panopto.dart';

final _now = DateTime(2026, 10, 20, 13); // Tuesday, after the 10:00 lecture

/// Panopto's ids are GUIDs; [n] tells them apart.
PanoptoRecording _recording(int n, {String? group}) => PanoptoRecording(
  id: '0000000$n-1111-4222-8333-444455556666',
  name: 'Calculus $n',
  description: group == null ? '' : 'Calculus\nשעור $group',
  wallStart: (date: LocalDate.parse('2026-10-20'), minute: 600),
  durationSec: 6000,
  complete: true,
  viewerUrl:
      'https://example.panopto.eu/Panopto/Pages/Viewer.aspx?id='
      '0000000$n-1111-4222-8333-444455556666',
);

/// This device connected to Panopto (or not), without signing in: the
/// scripted linker answers for Panopto.
class _Connection extends PanoptoConnection {
  _Connection({required this.connected}) : super(lock: MemoryLock());

  final bool connected;

  @override
  Future<PanoptoStatus> status() async =>
      connected ? PanoptoStatus.connected : PanoptoStatus.off;

  @override
  Future<PanoptoInfo> info() async => connected
      ? const PanoptoInfo(PanoptoStatus.connected, site: FakePanopto.site)
      : PanoptoInfo.off;
}

/// A linker whose answer each test scripts; it never looks by itself.
class _ScriptedLinker extends RecordingLinker {
  _ScriptedLinker({
    required super.repo,
    required super.connection,
    required super.prefs,
  });

  Future<SessionCheck> Function(Occurrence session) answer = (_) async =>
      const SessionCheck(outcome: SessionOutcome.noRecording);

  List<GroupOption> groups = const [];

  @override
  Future<SessionCheck> check(Occurrence session) => answer(session);

  @override
  Future<List<GroupOption>> groupOptions(
    String courseId,
    String meetingId,
  ) async => groups;

  /// What a look does; by default nothing.
  Future<LinkerReport?> Function(void Function(LookProgress)? onProgress)?
  onRun;
  LinkerReport fixedReport = const LinkerReport();
  List<FoundEntry> fixedFound = const [];

  List<String> fixedSubfolders = const [];

  @override
  LinkerReport get report => fixedReport;

  @override
  Future<List<String>> subfolders(List<PanoptoFolderRef> folders) async =>
      fixedSubfolders;

  @override
  List<FoundEntry> get found => fixedFound;

  @override
  Future<LinkerReport?> run({
    bool force = false,
    String? courseId,
    LookMode? mode,
    bool afterClass = false,
    void Function(LookProgress)? onProgress,
  }) async => onRun?.call(onProgress);
}

Future<(ProviderContainer, ScheduleRepository, _ScriptedLinker)> _start(
  WidgetTester tester, {
  bool connected = true,
  String? server,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  FlutterSecureStorage.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
  await prefs.setString('appearance.locale', 'en');
  // Seen once: no warning before the first look.
  await prefs.setBool(PanoptoController.warnedKey, true);
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final repo = ScheduleRepository(db);
  final connection = _Connection(connected: connected);
  await tester.runAsync(() async {
    await repo.saveSemester(
      SemesterInfo(
        id: 'sem',
        name: 'Semester A',
        start: LocalDate.parse('2026-10-18'),
        end: LocalDate.parse('2027-01-22'),
      ),
    );
    await repo.saveCourse(
      const CourseInfo(id: 'c1', semesterId: 'sem', name: 'Calculus'),
      meetings: const [
        MeetingRule(
          id: 'm1',
          courseId: 'c1',
          type: SessionType.lecture,
          kind: MeetingKind.weekly,
          weekday: DateTime.tuesday,
          startMin: 600,
          endMin: 720,
        ),
      ],
      requirements: const [],
    );
  });
  final linker = _ScriptedLinker(
    repo: repo,
    connection: connection,
    prefs: prefs,
  );
  final container = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      minuteClockProvider.overrideWith((ref) => Stream.value(_now)),
      panoptoConnectionProvider.overrideWithValue(connection),
      recordingLinkerProvider.overrideWithValue(linker),
      if (server != null) panoptoRedirectProvider.overrideWithValue(server),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const LecCheckApp()),
  );
  await _settle(tester);
  return (container, repo, linker);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Today's session (Tuesday 10:00, over), with its sheet open.
Future<Occurrence> _openSheet(
  WidgetTester tester,
  ProviderContainer container,
) async {
  final session = container
      .read(occurrenceIndexProvider)
      .all
      .firstWhere((o) => o.date == LocalDate.parse('2026-10-20'));
  unawaited(
    showSessionSheet(tester.element(find.byType(TodayPage)), session.id),
  );
  await _settle(tester);
  return session;
}

Future<void> _tapFind(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('find-in-panopto'));
  await tester.ensureVisible(button.last);
  await _settle(tester);
  await tester.tap(button.last);
  await _settle(tester);
}

void main() {
  testWidgets('a build without a server: no button', (tester) async {
    final (container, _, _) = await _start(tester, connected: false);
    await _openSheet(tester, container);
    expect(find.byKey(const ValueKey('find-in-panopto')), findsNothing);
  });

  testWidgets('not set up: the button says so and offers the setup', (
    tester,
  ) async {
    final (container, _, linker) = await _start(
      tester,
      connected: false,
      server: 'https://sync.example/v1/panopto/done',
    );
    var asked = false;
    linker.answer = (_) async {
      asked = true;
      return const SessionCheck(outcome: SessionOutcome.noRecording);
    };
    await _openSheet(tester, container);
    await _tapFind(tester);
    expect(find.text("Panopto isn't set up yet"), findsOneWidget);
    expect(find.text('Set up'), findsOneWidget);
    expect(asked, isFalse);
    await tester.tap(find.text('Not now'));
    await _settle(tester);
    expect(find.text("Panopto isn't set up yet"), findsNothing);
  });

  testWidgets('found: fills the empty link', (tester) async {
    final (container, _, linker) = await _start(tester);
    final rec = _recording(1);
    linker.answer = (_) async =>
        SessionCheck(found: rec, outcome: SessionOutcome.found);
    final session = await _openSheet(tester, container);
    await _tapFind(tester);
    final now = container.read(sessionProvider(session.id))!;
    expect((now.recordingUrl, now.recordingAuto), (rec.viewerUrl, true));
    expect(find.text('Found in Panopto'), findsOneWidget);
  });

  testWidgets('a pasted link is replaced only when asked', (tester) async {
    final (container, repo, linker) = await _start(tester);
    final rec = _recording(1);
    linker.answer = (_) async =>
        SessionCheck(found: rec, outcome: SessionOutcome.found);
    var session = await _openSheet(tester, container);
    await tester.runAsync(
      () => repo.setRecordingUrl(session, 'https://example.com/mine'),
    );
    await _settle(tester);

    await _tapFind(tester);
    expect(find.text('Replace your link?'), findsOneWidget);
    await tester.tap(find.text('Keep mine'));
    await _settle(tester);
    session = container.read(sessionProvider(session.id))!;
    expect(session.recordingUrl, 'https://example.com/mine');

    await _tapFind(tester);
    await tester.tap(find.text('Replace'));
    await _settle(tester);
    session = container.read(sessionProvider(session.id))!;
    expect(
      (session.recordingUrl, session.recordingAuto),
      (rec.viewerUrl, true),
    );
  });

  testWidgets('a pasted link that is the same recording', (tester) async {
    final (container, repo, linker) = await _start(tester);
    final rec = _recording(1);
    linker.answer = (_) async =>
        SessionCheck(found: rec, outcome: SessionOutcome.found);
    final session = await _openSheet(tester, container);
    await tester.runAsync(() => repo.setRecordingUrl(session, rec.viewerUrl));
    await _settle(tester);
    await _tapFind(tester);
    // In the sheet itself, not a snack bar behind it.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('find-note')),
        matching: find.text("Your link is this class's recording in Panopto"),
      ),
      findsOneWidget,
    );
    expect(find.byType(SnackBar), findsNothing);
    expect(container.read(sessionProvider(session.id))!.recordingAuto, false);
  });

  testWidgets('an automatic look that finds it too soon shows nothing', (
    tester,
  ) async {
    final (container, _, _) = await _start(tester);
    final busy = <bool>[];
    container.listen(
      panoptoProvider.select((v) => v.busy),
      (_, b) => busy.add(b),
    );
    // The scripted linker doesn't look (too soon), like most focus changes.
    await tester.runAsync(
      () => container.read(panoptoProvider.notifier).lookIfDue(),
    );
    await _settle(tester);
    expect(busy, isNot(contains(true)));
  });

  testWidgets('several groups: asks, saves the group, fills the link', (
    tester,
  ) async {
    final (container, repo, linker) = await _start(tester);
    final mine = _recording(2, group: 'ב');
    linker.answer = (_) async => (await repo.panoptoGroups())['m1'] == 'ב'
        ? SessionCheck(found: mine, outcome: SessionOutcome.found)
        : const SessionCheck(
            outcome: SessionOutcome.askGroup,
            question: GroupQuestion(
              meetingId: 'm1',
              options: [
                GroupOption(group: 'א', room: 'Room 1'),
                GroupOption(group: 'ב', room: 'Room 2'),
              ],
            ),
          );
    final session = await _openSheet(tester, container);
    await _tapFind(tester);
    expect(find.text('Which group are you in?'), findsOneWidget);
    await tester.tap(find.text('Group ב · Room 2'));
    await _settle(tester);
    await tester.tap(find.text('Save'));
    await _settle(tester);
    await _settle(tester);

    final groups = await tester.runAsync(repo.panoptoGroups);
    expect(groups!['m1'], 'ב');
    final now = container.read(sessionProvider(session.id))!;
    expect(now.recordingUrl, mine.viewerUrl);
  });

  testWidgets('nothing fits: says why, and a recording can be picked', (
    tester,
  ) async {
    final (container, _, linker) = await _start(tester);
    final other = _recording(3, group: 'ג');
    linker.answer = (_) async => SessionCheck(
      outcome: SessionOutcome.otherGroup,
      sameDay: [
        RecordingDetail(other, other.wallStart, RecordingOutcome.otherGroup),
      ],
    );
    final session = await _openSheet(tester, container);
    await _tapFind(tester);
    expect(find.text('No recording for this class'), findsOneWidget);
    expect(
      find.textContaining("Only another group's recording"),
      findsOneWidget,
    );
    await tester.tap(find.text('Pick a recording'));
    await _settle(tester);
    await tester.tap(find.text('Calculus 3'));
    await _settle(tester);
    final now = container.read(sessionProvider(session.id))!;
    // Picked by hand: the user's own link.
    expect((now.recordingUrl, now.recordingAuto), (other.viewerUrl, false));
  });

  testWidgets('a meeting set as never recorded: the switch, the course page, '
      'and Find says why', (tester) async {
    final (container, repo, linker) = await _start(tester);
    container.read(routerProvider).push('/course-editor?id=c1');
    await _settle(tester);
    final row = find.textContaining('Tuesday');
    await tester.ensureVisible(row.first);
    await _settle(tester);
    await tester.tap(row.first);
    await _settle(tester);
    final toggle = find.byKey(const ValueKey('never-recorded'));
    await tester.ensureVisible(toggle);
    await _settle(tester);
    await tester.tap(toggle);
    await _settle(tester);
    await tester.ensureVisible(find.text('Done'));
    await _settle(tester);
    await tester.tap(find.text('Done'));
    await _settle(tester);
    await tester.tap(find.text('Save'));
    await _settle(tester);
    final data = await tester.runAsync(() => repo.loadSemesterData('sem'));
    expect(data!.meetings.single.notRecorded, isTrue);

    container.read(routerProvider).go('/courses/c1');
    await _settle(tester);
    expect(find.text('Never recorded'), findsOneWidget);
    // No group to choose for it.
    expect(find.text('Choose group'), findsNothing);

    container.read(routerProvider).go('/today');
    await _settle(tester);
    linker.answer = (_) async =>
        const SessionCheck(outcome: SessionOutcome.notRecorded);
    await _openSheet(tester, container);
    await _tapFind(tester);
    expect(find.textContaining('set as never recorded'), findsOneWidget);
  });

  testWidgets('without Panopto the meeting has no such switch', (tester) async {
    final (container, _, _) = await _start(tester, connected: false);
    container.read(routerProvider).push('/course-editor?id=c1');
    await _settle(tester);
    final row = find.textContaining('Tuesday');
    await tester.ensureVisible(row.first);
    await _settle(tester);
    await tester.tap(row.first);
    await _settle(tester);
    expect(find.text('Done'), findsOneWidget);
    expect(find.byKey(const ValueKey('never-recorded')), findsNothing);
  });

  testWidgets('course page: Change switches the meeting to another group', (
    tester,
  ) async {
    final (container, repo, linker) = await _start(tester);
    linker.groups = const [
      GroupOption(group: 'א', room: 'Room 1'),
      GroupOption(group: 'ב', room: 'Room 2'),
    ];
    await tester.runAsync(() => repo.setPanoptoGroup('m1', 'א'));
    container.read(routerProvider).push('/courses/c1');
    await _settle(tester);
    final change = find.text('Change').last;
    await tester.ensureVisible(change);
    await _settle(tester);
    await tester.tap(change);
    await _settle(tester);
    expect(find.text('Group א · Room 1'), findsOneWidget);
    await tester.tap(find.text('Group ב · Room 2'));
    await _settle(tester);
    await tester.tap(find.text('Save'));
    await _settle(tester);
    final groups = await tester.runAsync(repo.panoptoGroups);
    expect(groups!['m1'], 'ב');
  });

  testWidgets('Settings: progress while looking, then what was found', (
    tester,
  ) async {
    final (container, _, linker) = await _start(tester);
    final session = container
        .read(occurrenceIndexProvider)
        .all
        .firstWhere((o) => o.date == LocalDate.parse('2026-10-20'));
    final done = Completer<void>();
    linker.onRun = (onProgress) async {
      onProgress?.call(
        const LookProgress(
          course: 0,
          courses: 2,
          courseName: 'Calculus',
          step: LookStep.reading,
          folder: 'Lectures › Week 1',
          foldersDone: 1,
          folders: 3,
        ),
      );
      await done.future;
      linker
        ..fixedReport = LinkerReport(at: _now, written: 1)
        ..fixedFound = [
          FoundEntry(
            sessionId: session.id,
            courseId: 'c1',
            courseName: 'Calculus',
            date: session.date,
            startMin: session.startMin,
            type: session.type,
            at: _now,
          ),
        ];
      return linker.fixedReport;
    };
    container.read(routerProvider).go('/settings');
    await _settle(tester);
    await tester.tap(find.text('Panopto recordings'));
    await _settle(tester);
    expect(find.byKey(const ValueKey('panoptoResult')), findsNothing);
    await tester.tap(find.text('Look for recordings now'));
    await _settle(tester);
    expect(find.text('Looking for recordings…'), findsOneWidget);
    expect(find.text('1 of 2 courses'), findsOneWidget);
    expect(find.text('Calculus · reading "Lectures › Week 1"'), findsOneWidget);
    done.complete();
    await _settle(tester);
    expect(find.text('1 of 2 courses'), findsNothing);
    expect(find.textContaining('Found 1 new link · '), findsOneWidget);
    await tester.tap(find.textContaining('Found 1 new link'));
    await _settle(tester);
    expect(find.text('Found recently'), findsOneWidget);
    expect(find.textContaining('Lecture · '), findsOneWidget);
    await tester.tap(find.textContaining('Lecture · '));
    await _settle(tester);
    expect(find.byType(SessionSheet), findsOneWidget);
  });

  testWidgets('Settings: a look that found nothing says so', (tester) async {
    final (container, _, linker) = await _start(tester);
    linker.fixedReport = LinkerReport(at: _now);
    container.read(routerProvider).go('/settings');
    await _settle(tester);
    await tester.tap(find.text('Panopto recordings'));
    await _settle(tester);
    await container.read(panoptoProvider.notifier).reload();
    await _settle(tester);
    expect(find.textContaining('Nothing new · '), findsOneWidget);
  });

  testWidgets('the course page says which sub-folders it reads', (
    tester,
  ) async {
    final (container, repo, linker) = await _start(tester);
    linker.fixedSubfolders = const [
      'Lectures',
      'Recitations',
      'Lectures › Week 1',
    ];
    await tester.runAsync(
      () => repo.setPanoptoFolders('c1', const [
        PanoptoFolderRef(
          id: '11111111-2222-4333-8444-555555555555',
          name: '2026-27 -> 67504_1-אלגוריתמים',
        ),
      ]),
    );
    container.read(routerProvider).go('/courses/c1');
    await _settle(tester);
    await tester.scrollUntilVisible(
      find.textContaining('Also reads'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Also reads: Lectures, Recitations'),
      findsOneWidget,
    );
    expect(find.textContaining('Week 1'), findsNothing);
  });
}
