// Renders the real app offscreen with demo data and saves PNG screenshots.
//
//   flutter test test_screenshots --update-goldens
//
// Kept out of test/ because golden images differ slightly between machines.
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/data_recovery.dart';
import 'package:leccheck/core/backup/snapshot_service.dart';
import 'package:leccheck/features/settings/backup_changes_page.dart';
import 'package:leccheck/features/settings/snapshot_picker.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/app/theme/colors.dart';
import 'package:leccheck/app/move_controller.dart';
import 'package:leccheck/app/recordings_controller.dart';
import 'package:leccheck/app/update_controller.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/backup_changes.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/core/icons/lec_icons.dart';
import 'package:leccheck/core/recordings/panopto_connection.dart';
import 'package:leccheck/core/recordings/panopto_pairing.dart';
import 'package:leccheck/features/onboarding/first_run.dart';
import 'package:leccheck/features/settings/panopto_pairing.dart';
import 'package:leccheck/core/recordings/recording_linker.dart';
import 'package:leccheck/core/update/update_download.dart';
import 'package:leccheck/core/update/update_service.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/occurrence_engine.dart';
import 'package:leccheck/domain/recording_match.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:leccheck/core/backup/timetable_import.dart';
import 'package:leccheck/features/courses/panopto_course_section.dart';
import 'package:leccheck/features/settings/move_dialog.dart';
import 'package:leccheck/features/settings/update_dialog.dart';
import 'package:leccheck/features/week/week_page.dart';
import 'package:leccheck/features/onboarding/tips.dart';
import 'package:leccheck/l10n/gen/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Tuesday of week 4, during the Data Structures lecture.
final _now = DateTime(2026, 11, 10, 11, 15);

Future<void> _loadFonts() async {
  final rubik = FontLoader('Rubik');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    rubik.addFont(
      Future.value(
        ByteData.sublistView(
          File('assets/fonts/Rubik-$w.ttf').readAsBytesSync(),
        ),
      ),
    );
  }
  await rubik.load();
  var dir = File(Platform.resolvedExecutable).parent;
  late File icons;
  while (true) {
    icons = File(
      '${dir.path}/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (icons.existsSync() || dir.parent.path == dir.path) break;
    dir = dir.parent;
  }
  final loader = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
  await loader.load();
  final lec = FontLoader('LecIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(
          File('assets/fonts/LecIcons.ttf').readAsBytesSync(),
        ),
      ),
    );
  await lec.load();
}

MeetingRule _weekly(
  String id,
  String course,
  SessionType type,
  int weekday,
  int start,
  int end,
  String room, {
  int interval = 1,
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
);

/// [long]: long course names and no short names, as many users type them.
Future<void> _seed(
  ScheduleRepository repo, {
  required bool hebrew,
  bool long = false,
}) async {
  String name(String en, String he, String longEn, String longHe) =>
      hebrew ? (long ? longHe : he) : (long ? longEn : en);
  final semester = SemesterInfo(
    id: 'sem',
    name: hebrew ? 'סמסטר א׳ תשפ״ז' : 'Semester A 2026/27',
    start: LocalDate.parse('2026-10-18'),
    end: LocalDate.parse('2027-01-22'),
    weekStart: DateTime.sunday,
    visibleDays: const {7, 1, 2, 3, 4},
  );
  await repo.saveSemester(semester);
  final courses =
      <(CourseInfo, List<MeetingRule>, List<AttendanceRequirement>)>[
        (
          CourseInfo(
            id: 'calc',
            semesterId: 'sem',
            name: name(
              'Calculus 1',
              'חשבון אינפיניטסימלי 1',
              'Infinitesimal Calculus 1',
              'חשבון אינפיניטסימלי 1',
            ),
            shortName: hebrew && !long ? 'חדו״א 1' : '',
            code: '104031',
            lecturer: hebrew ? 'ד״ר כהן' : 'Dr. Cohen',
            contacts: [
              CourseContact(
                name: hebrew ? 'ד״ר כהן' : 'Dr. Cohen',
                email: 'cohen@technion.ac.il',
              ),
              CourseContact(
                name: hebrew ? 'נועה לוי' : 'Noa Levi',
                role: ContactRole.assistant,
                email: 'noa.levi@campus.technion.ac.il',
              ),
            ],
            colorKey: 'ocean',
          ),
          [
            _weekly('calc-l', 'calc', SessionType.lecture, 7, 600, 720, '201'),
            _weekly('calc-p', 'calc', SessionType.practice, 2, 840, 930, '7'),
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
            id: 'phys',
            semesterId: 'sem',
            name: name(
              'Physics 1M',
              'פיזיקה 1מ',
              'Physics for Engineers 1M',
              'פיזיקה להנדסה 1מ',
            ),
            colorKey: 'sun',
          ),
          [
            _weekly(
              'phys-l',
              'phys',
              SessionType.lecture,
              1,
              720,
              840,
              'Ullmann 1',
            ),
            _weekly(
              'phys-lab',
              'phys',
              SessionType.lab,
              3,
              540,
              720,
              'Lab 3',
              interval: 2,
            ),
          ],
          const <AttendanceRequirement>[],
        ),
        (
          CourseInfo(
            id: 'ds',
            semesterId: 'sem',
            name: name(
              'Data Structures',
              'מבני נתונים',
              'Data Structures and Algorithms',
              'מבני נתונים ואלגוריתמים',
            ),
            colorKey: 'grape',
          ),
          [
            _weekly('ds-l', 'ds', SessionType.lecture, 2, 630, 750, 'Taub 2'),
            _weekly('ds-p', 'ds', SessionType.practice, 4, 960, 1020, 'Taub 4'),
          ],
          const <AttendanceRequirement>[],
        ),
        (
          CourseInfo(
            id: 'la',
            semesterId: 'sem',
            name: name(
              'Linear Algebra',
              'אלגברה ליניארית',
              'Linear Algebra for Computer Science',
              'אלגברה ליניארית למדעי המחשב',
            ),
            colorKey: 'mint',
          ),
          [
            _weekly('la-l', 'la', SessionType.lecture, 4, 600, 720, '301'),
            _weekly('la-p', 'la', SessionType.practice, 7, 840, 900, '12'),
          ],
          const <AttendanceRequirement>[],
        ),
      ];
  for (final (c, meetings, reqs) in courses) {
    await repo.saveCourse(c, meetings: meetings, requirements: reqs);
  }

  // Mark history: mostly attended, some missed/watched, a few left pending.
  final index = OccurrenceEngine.expand(
    semester: semester,
    meetings: [for (final c in courses) ...c.$2],
  );
  var i = 0;
  for (final o in index.all) {
    if (!o.end.isBefore(_now.subtract(const Duration(hours: 20)))) continue;
    final status = switch (i++ % 9) {
      3 => AttendanceStatus.missed,
      6 => AttendanceStatus.watched,
      8 => null,
      _ => AttendanceStatus.attended,
    };
    if (status != null) await repo.setStatus(o, status);
  }
  // One canceled class later today, to show how canceled looks.
  final canceled = index.all.firstWhere(
    (o) => o.start.isAfter(_now) && o.start.day == _now.day,
  );
  await repo.setStatus(canceled, AttendanceStatus.canceled);
  // Subjects: the class now (Home's card and its details) and one waiting
  // under Needs marking (a class card).
  for (final (meeting, date, en, he) in [
    ('ds-l', '2026-11-10', 'Midterm review', 'חזרה למבחן'),
    ('phys-l', '2026-11-02', 'Chapter 3', 'פרק 3'),
  ]) {
    final lecture = index.all.firstWhere(
      (o) => o.meetingId == meeting && o.date == LocalDate.parse(date),
    );
    await repo.setSessionSubject(lecture, hebrew ? he : en);
  }
}

class _FixedRecovery extends DataRecovery {
  _FixedRecovery(this.canRead, this.updateFailed);

  final bool canRead;
  final bool updateFailed;

  @override
  Future<ReadableData?> readable() async =>
      canRead ? const ReadableData({}, []) : null;

  @override
  Future<ReadableData?> beforeUpdate() async =>
      updateFailed ? const ReadableData({}, []) : null;
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  required String locale,
  required ThemeMode mode,
  ThemePreset preset = ThemePreset.paper,
  bool pureBlack = false,
  int? customColor,
  Size size = const Size(412, 915),
  double pixelRatio = 2.6,
  bool longNames = false,
  String? weekDirection,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);

  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
  await prefs.setString('appearance.locale', locale);
  await prefs.setString('appearance.mode', mode.name);
  await prefs.setString('appearance.preset', preset.name);
  await prefs.setBool('appearance.pureBlack', pureBlack);
  if (customColor != null) {
    await prefs.setInt('appearance.customSeed', customColor);
  }
  if (weekDirection != null) {
    await prefs.setString('week.direction', weekDirection);
  }

  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await tester.runAsync(
    () =>
        _seed(ScheduleRepository(db), hebrew: locale == 'he', long: longNames),
  );

  final container = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      minuteClockProvider.overrideWith((ref) => Stream.value(_now)),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const LecCheckApp()),
  );
  await _settle(tester);
  return container;
}

/// Lets drift (real async) and animations (fake time) both finish.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.pump(const Duration(seconds: 2));
}

Future<void> _go(
  WidgetTester tester,
  ProviderContainer c,
  String location,
) async {
  c.read(routerProvider).go(location);
  await _settle(tester);
}

/// In the course editor: the sheet of its first meeting.
Future<void> _openFirstMeeting(WidgetTester tester) async {
  await tester.tap(find.byIcon(LecIcons.lecture).first);
  await _settle(tester);
}

/// Week with this Wednesday off and every class of Thursday canceled, for
/// one screenshot.
Future<void> _dayOff(
  WidgetTester tester,
  ProviderContainer c,
  String label,
  String shot,
) async {
  final repo = c.read(repositoryProvider);
  final thursday = c
      .read(occurrenceIndexProvider)
      .onDay(LocalDate.parse('2026-11-12'));
  await tester.runAsync(
    () => repo.setStatuses(thursday, AttendanceStatus.canceled),
  );
  final range = NoClassRange(
    id: 'off',
    semesterId: 'sem',
    start: LocalDate.parse('2026-11-11'),
    end: LocalDate.parse('2026-11-11'),
    label: label,
  );
  await tester.runAsync(() => repo.saveNoClassRange(range));
  await _settle(tester);
  await _shot(tester, shot);
  // One write at a time: after a write, the screens' reads hold the
  // database's lock until the test's clock runs.
  await tester.runAsync(() => repo.deleteNoClassRange(range.id));
  await _settle(tester);
  for (final o in thursday) {
    await tester.runAsync(() => repo.setStatus(o, o.explicitStatus));
    await _settle(tester);
  }
}

Future<void> _shot(WidgetTester tester, String name) => expectLater(
  find.byType(LecCheckApp),
  matchesGoldenFile('goldens/$name.png'),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // ignore: invalid_use_of_visible_for_testing_member
  PackageInfo.setMockInitialValues(
    appName: 'LecCheck',
    packageName: 'com.leccheck.app',
    version: '0.1.0',
    buildNumber: '1',
    buildSignature: '',
  );

  setUpAll(_loadFonts);

  testWidgets('a marked session', (tester) async {
    await _pumpApp(tester, locale: 'en', mode: ThemeMode.light);
    await tester.tap(find.text('Attended').first);
    await _settle(tester);
    await _shot(tester, 'en_light_today_marked');
  });

  testWidgets('reception hours and the timetable import', (tester) async {
    final c = await _pumpApp(tester, locale: 'en', mode: ThemeMode.light);
    final repo = c.read(repositoryProvider);
    await tester.runAsync(
      () => repo.addMeeting(
        const MeetingRule(
          id: 'hours',
          courseId: 'calc',
          type: SessionType.reception,
          kind: MeetingKind.weekly,
          weekday: DateTime.wednesday,
          startMin: 13 * 60,
          endMin: 14 * 60 + 30,
        ),
      ),
    );
    c.read(receptionHoursProvider.notifier).set(true);
    await _go(tester, c, '/week');
    await _shot(tester, 'en_light_week_reception');
    await _go(tester, c, '/timetable-import');
    await _shot(tester, 'en_light_timetable_picture');
    final next = find.widgetWithText(FilledButton, 'Next');
    await tester.tap(next);
    await _settle(tester);
    // The picture's last moment: the chatbot has answered.
    await tester.pump(const Duration(seconds: 3));
    await _shot(tester, 'en_light_timetable_chatbot');
    await tester.tap(next);
    await _settle(tester);
    await tester.enterText(find.byType(TextField), timetableExample);
    await _settle(tester);
    // The answer pasted, with ✕ to clear it.
    await tester.ensureVisible(find.byType(TextField));
    await _settle(tester);
    await _shot(tester, 'en_light_timetable_answer');
    await tester.tap(next);
    await _settle(tester);
    await _shot(tester, 'en_light_timetable_import');
    await tester.tap(find.text('Calculus 1'));
    await _settle(tester);
    await _shot(tester, 'en_light_timetable_course');
  });

  testWidgets('the import guide, in Hebrew and dark', (tester) async {
    final c = await _pumpApp(tester, locale: 'he', mode: ThemeMode.dark);
    await _go(tester, c, '/timetable-import');
    await _shot(tester, 'he_dark_timetable_picture');
    final next = find.byType(FilledButton).last;
    await tester.tap(next);
    // The instructions and the picture are in the message.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2600));
    await _shot(tester, 'he_dark_timetable_chatbot');
    await tester.tap(next);
    // The copied answer, beside the button it came from.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1450));
    await _shot(tester, 'he_dark_timetable_answer');

    // An answer that can't be read, then one with gaps, to its end.
    await tester.enterText(find.byType(TextField), '{"courses": 1}');
    await _settle(tester);
    await _shot(tester, 'he_dark_timetable_unreadable');
    await tester.enterText(
      find.byType(TextField),
      timetableExample
          .replaceAll('Calculus 1', 'חדו"א 1')
          .replaceAll('Calc', 'חדו"א')
          .replaceAll('"code": "104031",', '')
          .replaceAll('Winter break', 'חופשת חורף')
          .replaceAll(', "firstWeek": 2', ''),
    );
    await _settle(tester);
    await tester.tap(find.byType(FilledButton).last);
    await _settle(tester);
    await _shot(tester, 'he_dark_timetable_check');
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await _settle(tester);
    await _shot(tester, 'he_dark_timetable_check_end');
  });

  testWidgets('classes that already happened', (tester) async {
    final c = await _pumpApp(tester, locale: 'en', mode: ThemeMode.light);
    await c.read(sharedPrefsProvider).setBool(FirstRun.newKey, true);
    final semester = c.read(currentSemesterIdProvider)!;
    c.read(pastClassesProvider.notifier).ask(semester, [
      for (final course in c.read(coursesProvider).items) course.id,
    ]);
    await _go(tester, c, '/today');
    await _shot(tester, 'en_light_past_classes_card');
    await _go(tester, c, '/past-classes');
    await _shot(tester, 'en_light_past_classes');
    // Answered: what's left to set up.
    c.read(pastClassesProvider.notifier).done(semester);
    await _go(tester, c, '/today');
    await _shot(tester, 'en_light_get_started');
  });

  for (final locale in ['en', 'he']) {
    testWidgets('course builder, what is missing · $locale', (tester) async {
      final c = await _pumpApp(tester, locale: locale, mode: ThemeMode.light);
      await _go(tester, c, '/course-builder');
      await tester.enterText(
        find.byType(TextField),
        locale == 'he' ? 'אלגברה' : 'Algebra',
      );
      await _settle(tester);
      final next = find.descendant(
        of: find.byType(SafeArea).last,
        matching: find.byType(FilledButton),
      );
      for (var i = 0; i < 2; i++) {
        await tester.tap(next);
        await _settle(tester);
      }
      // A room only: no day, no hours.
      await tester.enterText(find.byType(TextField), '201');
      await _settle(tester);
      await tester.tap(next);
      await _settle(tester);
      await _shot(tester, '${locale}_light_course_builder_missing');
    });
  }

  testWidgets('course builder', (tester) async {
    final c = await _pumpApp(tester, locale: 'en', mode: ThemeMode.light);
    await _go(tester, c, '/course-builder');
    await tester.enterText(find.byType(TextField), 'Algebra');
    await _settle(tester);
    final next = find.descendant(
      of: find.byType(SafeArea).last,
      matching: find.byType(FilledButton),
    );
    await tester.tap(next);
    await _settle(tester);
    await tester.tap(next);
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('weekday-1')));
    await tester.tap(find.byKey(const ValueKey('weekday-3')));
    for (final label in ['Start', 'End']) {
      await tester.tap(find.widgetWithText(InputDecorator, label));
      await _settle(tester);
      await tester.tap(find.text('OK'));
      await _settle(tester);
    }
    await _shot(tester, 'en_light_course_builder');
    // Practices and labs skipped: added, with Edit details.
    for (var i = 0; i < 3; i++) {
      await tester.tap(next);
      await _settle(tester);
    }
    await _shot(tester, 'en_light_course_builder_done');
  });

  testWidgets('Panopto recordings', (tester) async {
    // test_screenshots isn't under test/, where this is allowed.
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({});
    const redirect =
        'https://leccheck-sync.leccheck.workers.dev/v1/panopto/done';
    final off = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.light,
      overrides: [panoptoRedirectProvider.overrideWithValue(redirect)],
    );
    await _go(tester, off, '/panopto-setup');
    await _shot(tester, 'en_light_panopto_setup');

    // Connected, with the practice's group to choose.
    final connected = PanoptoView(
      status: PanoptoStatus.connected,
      site: 'huji.cloud.panopto.eu',
      report: LinkerReport(
        at: _now.subtract(const Duration(hours: 1)),
        written: 9,
        questions: const [
          OpenGroupQuestion(
            'calc',
            GroupQuestion(
              meetingId: 'calc-p',
              options: [
                GroupOption(group: 'א', room: '7', type: SessionType.practice),
                GroupOption(group: 'ב', room: '12', type: SessionType.practice),
              ],
              suggested: 'א',
              hint: GroupHint.room,
            ),
          ),
        ],
      ),
      found: [
        for (final (meeting, date, start, type) in [
          ('calc-l', const LocalDate(2026, 11, 8), 600, SessionType.lecture),
          ('calc-p', const LocalDate(2026, 11, 3), 840, SessionType.practice),
          ('calc-l', const LocalDate(2026, 11, 1), 600, SessionType.lecture),
        ])
          FoundEntry(
            sessionId: sessionId(meeting, date),
            courseId: 'calc',
            courseName: '',
            date: date,
            startMin: start,
            type: type,
            at: _now.subtract(const Duration(hours: 1)),
          ),
      ],
    );
    final c = await _pumpApp(
      tester,
      locale: 'he',
      mode: ThemeMode.dark,
      overrides: [
        panoptoRedirectProvider.overrideWithValue(redirect),
        panoptoProvider.overrideWith(() => _FixedPanopto(connected)),
        foundRecordingCountProvider.overrideWith((ref) => Stream.value(9)),
        panoptoFoldersProvider.overrideWith(
          (ref) => Stream.value({
            'calc': const [
              PanoptoFolderRef(
                id: '11111111-2222-4333-8444-555555555555',
                name: '2026-27 -> 104031_1-חשבון אינפיניטסימלי 1',
              ),
            ],
          }),
        ),
        panoptoGroupsProvider.overrideWith(
          (ref) => Stream.value(const {'calc-l': 'א'}),
        ),
      ],
    );
    await _go(tester, c, '/settings');
    await tester.tap(find.text('הקלטות Panopto'));
    await _settle(tester);
    await _shot(tester, 'he_dark_panopto');
    await _go(tester, c, '/courses/calc');
    await tester.scrollUntilVisible(
      find.byType(PanoptoCourseSection),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byType(PanoptoCourseSection));
    await _settle(tester);
    await _shot(tester, 'he_dark_course_panopto');
    await _go(tester, c, '/panopto-found');
    await _shot(tester, 'he_dark_panopto_found');

    // A look running.
    final looking = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.light,
      overrides: [
        panoptoRedirectProvider.overrideWithValue(redirect),
        panoptoProvider.overrideWith(
          () => _FixedPanopto(
            const PanoptoView(
              status: PanoptoStatus.connected,
              site: 'huji.cloud.panopto.eu',
              busy: true,
              progress: LookProgress(
                course: 1,
                courses: 4,
                courseName: 'Data Structures',
                step: LookStep.reading,
                folder: 'Recitations › Week 5',
                foldersDone: 9,
                folders: 17,
              ),
            ),
          ),
        ),
        foundRecordingCountProvider.overrideWith((ref) => Stream.value(9)),
      ],
    );
    await _go(tester, looking, '/settings');
    await tester.tap(find.text('Panopto recordings'));
    await _settle(tester);
    await _shot(tester, 'en_light_panopto_progress');
  });

  testWidgets('Panopto on another device', (tester) async {
    // test_screenshots isn't under test/, where this is allowed.
    // ignore: invalid_use_of_visible_for_testing_member
    FlutterSecureStorage.setMockInitialValues({});
    const redirect =
        'https://leccheck-sync.leccheck.workers.dev/v1/panopto/done';
    // Set up on another device: "Use it here", and "Allow" over there.
    final e = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.light,
      overrides: [
        panoptoRedirectProvider.overrideWithValue(redirect),
        panoptoProvider.overrideWith(
          () => _FixedPanopto(
            const PanoptoView(
              status: PanoptoStatus.elsewhere,
              device: 'Android',
            ),
          ),
        ),
      ],
    );
    await _go(tester, e, '/settings');
    await tester.tap(find.text('Panopto recordings'));
    await _settle(tester);
    await _shot(tester, 'en_light_panopto_elsewhere');
    unawaited(
      showAllowPairing(
        tester.element(find.byType(Scaffold).last),
        e.read(panoptoProvider.notifier),
        const PairingPrompt(id: 'p', device: 'Linux · laptop', code: '482913'),
      ),
    );
    await _settle(tester);
    await _shot(tester, 'en_light_panopto_allow');
  });

  testWidgets('Show in Week', (tester) async {
    await _pumpApp(tester, locale: 'en', mode: ThemeMode.light);
    await tester.tap(find.text('Data Structures').first);
    await _settle(tester);
    await tester.tap(find.text('Show in Week'));
    // Week opens; then the ring at its brightest, a sixth of the way in.
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump();
    }
    await tester.pump(WeekPulseRing.duration ~/ (2 * WeekPulseRing.pulses));
    await _shot(tester, 'en_light_show_in_week');
    await tester.pump(const Duration(seconds: 3)); // the ring goes
  });

  testWidgets('English · light', (tester) async {
    final c = await _pumpApp(tester, locale: 'en', mode: ThemeMode.light);
    await _shot(tester, 'en_light_today');
    await tester.tap(find.text('Data Structures').first);
    await _settle(tester);
    await _shot(tester, 'en_light_session');
    await tester.tapAt(const Offset(200, 40));
    await _settle(tester);
    await _go(tester, c, '/week');
    await _shot(tester, 'en_light_week');
    c.read(weekCommandsProvider).step(1);
    await _settle(tester);
    await _shot(tester, 'en_light_week_next');
    c.read(weekCommandsProvider).thisWeek();
    await _settle(tester);
    await _dayOff(tester, c, 'Hanukkah', 'en_light_week_off');
    // An empty slot: Thursday 13:10 (the grid starts at 8:00, 60 px an
    // hour).
    final thursday = tester.getRect(
      find
          .byWidgetPredicate((w) => w.runtimeType.toString() == '_DayColumn')
          .at(4),
    );
    await tester.tapAt(Offset(thursday.center.dx, thursday.top + 5 * 60 + 10));
    await _settle(tester);
    await _shot(tester, 'en_light_week_add');
    await tester.tapAt(const Offset(20, 20));
    await _settle(tester);
    await _go(tester, c, '/courses');
    await _shot(tester, 'en_light_courses');
    await _go(tester, c, '/courses/calc');
    await _shot(tester, 'en_light_course');
    await _go(tester, c, '/stats');
    await _shot(tester, 'en_light_stats');
    // Further down: every course's record.
    await tester.scrollUntilVisible(
      find.text('Linear Algebra'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _settle(tester);
    await _shot(tester, 'en_light_stats_courses');
    await _go(tester, c, '/settings');
    await _shot(tester, 'en_light_settings');
    await tester.tap(find.text('Appearance'));
    await _settle(tester);
    await _shot(tester, 'en_light_settings_appearance');
    final custom = find.byKey(const ValueKey('preset-custom'));
    await tester.tap(custom);
    await _settle(tester);
    await _shot(tester, 'en_light_custom_color');
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    await tester.pageBack();
    await _settle(tester);
    await _go(tester, c, '/course-editor?id=calc');
    await _shot(tester, 'en_light_editor');
    await _openFirstMeeting(tester);
    await _shot(tester, 'en_light_meeting_sheet');
    await tester.tap(find.text('Done'));
    await _settle(tester);
    await _go(tester, c, '/today');
    await _go(tester, c, '/course-editor');
    await _shot(tester, 'en_light_editor_new');
  });

  testWidgets('Hebrew · dark', (tester) async {
    final c = await _pumpApp(
      tester,
      locale: 'he',
      mode: ThemeMode.dark,
      preset: ThemePreset.grape,
    );
    await _shot(tester, 'he_dark_today');
    await tester.tap(find.text('מבני נתונים').first);
    await _settle(tester);
    await _shot(tester, 'he_dark_session');
    await tester.tapAt(const Offset(200, 40));
    await _settle(tester);
    await _go(tester, c, '/week');
    await _shot(tester, 'he_dark_week');
    c.read(weekCommandsProvider).step(1);
    await _settle(tester);
    await _shot(tester, 'he_dark_week_next');
    c.read(weekCommandsProvider).thisWeek();
    await _settle(tester);
    await _dayOff(tester, c, 'חנוכה', 'he_dark_week_off');
    await _go(tester, c, '/stats');
    await _shot(tester, 'he_dark_stats');
    await _go(tester, c, '/settings');
    await _shot(tester, 'he_dark_settings');
    await _go(tester, c, '/course-editor?id=calc');
    await _shot(tester, 'he_dark_editor');
    await _openFirstMeeting(tester);
    await _shot(tester, 'he_dark_meeting_sheet');
  });

  // The website's dark-mode pictures (scripts/build_site.py), beside the
  // light ones above.
  testWidgets('English · dark', (tester) async {
    final c = await _pumpApp(tester, locale: 'en', mode: ThemeMode.dark);
    await _shot(tester, 'en_dark_today');
    await _go(tester, c, '/week');
    await _shot(tester, 'en_dark_week');
    await _go(tester, c, '/courses');
    await _shot(tester, 'en_dark_courses');
    await _go(tester, c, '/stats');
    await _shot(tester, 'en_dark_stats');
  });

  testWidgets('Desktop · English · dark', (tester) async {
    final c = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.dark,
      size: const Size(1440, 900),
      pixelRatio: 1,
    );
    await _go(tester, c, '/week');
    await tester.tap(find.text('Data Structures').first);
    await _settle(tester);
    await _shot(tester, 'desktop_dark_week');
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  // Every look: Home in light, Week in dark, a course in pure black.
  for (final preset in [
    for (final p in ThemePreset.values)
      if (p.look != null && p != ThemePreset.wallpaper) p,
  ]) {
    for (final (mode, black, page) in [
      (ThemeMode.light, false, '/today'),
      (ThemeMode.dark, false, '/week'),
      (ThemeMode.dark, true, '/courses'),
    ]) {
      final name = black ? 'black' : mode.name;
      testWidgets('Look · ${preset.name} · $name', (tester) async {
        final c = await _pumpApp(
          tester,
          locale: 'en',
          mode: mode,
          preset: preset,
          pureBlack: black,
          pixelRatio: 1.3,
        );
        await _go(tester, c, page);
        await _shot(tester, 'look_${preset.name}_$name');
      });
    }
  }

  // A course's page: short, with every class on a page of its own.
  for (final locale in ['en', 'he']) {
    testWidgets('Course and All classes · $locale', (tester) async {
      final c = await _pumpApp(
        tester,
        locale: locale,
        mode: ThemeMode.light,
        size: const Size(412, 1700),
      );
      await _go(tester, c, '/courses/calc');
      await _shot(tester, '${locale}_light_course_whole');
      await tester.ensureVisible(find.byKey(const ValueKey('all-classes')));
      await tester.tap(find.byKey(const ValueKey('all-classes')));
      await _settle(tester);
      await _shot(tester, '${locale}_light_all_classes');
    });
  }

  testWidgets('A new course with no past classes', (tester) async {
    final c = await _pumpApp(tester, locale: 'en', mode: ThemeMode.dark);
    await tester.runAsync(
      () => c
          .read(repositoryProvider)
          .saveCourse(
            CourseInfo(
              id: 'new',
              semesterId: c.read(currentSemesterIdProvider)!,
              name: 'Physics 2',
              colorKey: 'mint',
            ),
            meetings: [
              MeetingRule(
                id: 'new-l',
                courseId: 'new',
                type: SessionType.lecture,
                kind: MeetingKind.weekly,
                weekday: DateTime.monday,
                startMin: 600,
                endMin: 720,
                validFrom: LocalDate.fromDateTime(_now).addDays(1),
              ),
            ],
            requirements: const [],
          ),
    );
    await _settle(tester);
    await _go(tester, c, '/courses/new');
    await _shot(tester, 'en_dark_course_new');
  });

  // Where Panopto is in use, a meeting can be set as never recorded.
  for (final locale in ['en', 'he']) {
    testWidgets('Meeting, never recorded · $locale', (tester) async {
      final c = await _pumpApp(
        tester,
        locale: locale,
        mode: ThemeMode.light,
        overrides: [
          foundRecordingCountProvider.overrideWith((ref) => Stream.value(3)),
        ],
      );
      await _go(tester, c, '/course-editor?id=calc');
      await _openFirstMeeting(tester);
      final toggle = find.byKey(const ValueKey('never-recorded'));
      await tester.ensureVisible(toggle);
      await _settle(tester);
      await tester.tap(toggle);
      await _settle(tester);
      await _shot(tester, '${locale}_light_meeting_never_recorded');
    });
  }

  // A color of the user's own makes a whole look too (the system's accent
  // does the same).
  for (final (name, color) in [('orange', 0xFFF0623A), ('gray', 0xFF808080)]) {
    for (final (mode, black, page) in [
      (ThemeMode.light, false, '/today'),
      (ThemeMode.dark, false, '/week'),
      (ThemeMode.dark, true, '/courses'),
    ]) {
      final modeName = black ? 'black' : mode.name;
      testWidgets('Look · custom $name · $modeName', (tester) async {
        final c = await _pumpApp(
          tester,
          locale: 'en',
          mode: mode,
          preset: ThemePreset.custom,
          customColor: color,
          pureBlack: black,
          pixelRatio: 1.3,
        );
        await _go(tester, c, page);
        await _shot(tester, 'look_custom_${name}_$modeName');
      });
    }
  }

  // Settings → Appearance → Week direction, against the language: the days
  // and hours flip, the classes read as the language does.
  testWidgets('Week · right to left · English', (tester) async {
    final c = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.light,
      weekDirection: 'rtl',
    );
    await _go(tester, c, '/week');
    await _shot(tester, 'en_light_week_rtl');
  });

  testWidgets('Week · left to right · Hebrew', (tester) async {
    final c = await _pumpApp(
      tester,
      locale: 'he',
      mode: ThemeMode.dark,
      preset: ThemePreset.grape,
      weekDirection: 'ltr',
    );
    await _go(tester, c, '/week');
    await _shot(tester, 'he_dark_week_ltr');
  });

  testWidgets('Desktop · Week · right to left', (tester) async {
    final c = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.light,
      size: const Size(1440, 900),
      pixelRatio: 1,
      weekDirection: 'rtl',
    );
    await _go(tester, c, '/week');
    await tester.tap(find.text('Data Structures').first);
    await _settle(tester);
    await _shot(tester, 'desktop_week_rtl');
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  for (final locale in ['en', 'he']) {
    testWidgets('Desktop · Undo message · $locale', (tester) async {
      final c = await _pumpApp(
        tester,
        locale: locale,
        mode: ThemeMode.light,
        size: const Size(1440, 900),
        pixelRatio: 1,
      );
      final l = lookupAppLocalizations(Locale(locale));
      await _go(tester, c, '/week');
      ScaffoldMessenger.of(tester.element(find.text('10').first)).showSnackBar(
        SnackBar(
          content: Text(l.markedAs(l.statusAttended)),
          action: SnackBarAction(label: l.undo, onPressed: () {}),
        ),
      );
      await _settle(tester);
      await _shot(tester, 'desktop_undo_$locale');
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  }

  testWidgets('Desktop · English · light', (tester) async {
    final c = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.light,
      size: const Size(1440, 900),
      pixelRatio: 1,
    );
    await _shot(tester, 'desktop_today');
    await _go(tester, c, '/week');
    await tester.tap(find.text('Data Structures').first);
    await _settle(tester);
    await _shot(tester, 'desktop_week');
    await _go(tester, c, '/courses');
    await _shot(tester, 'desktop_courses');
    await _go(tester, c, '/stats');
    await _shot(tester, 'desktop_stats');
    await _go(tester, c, '/settings');
    await _shot(tester, 'desktop_settings');
    await _go(tester, c, '/course-editor?id=calc');
    await _shot(tester, 'desktop_editor');
    await _openFirstMeeting(tester);
    await _shot(tester, 'desktop_meeting_dialog');
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  // An update: what's new, then each step (Flatpak on Linux, the APK on
  // Android).
  const update = AppUpdate(
    version: '2.0.0-beta.15',
    build: 23,
    notesUrl: 'https://example.com/notes',
    androidUniversal: 'https://example.com/a.apk',
    flatpakRef: 'https://example.com/leccheck.flatpakref',
    notes:
        '- **Linux comes as a Flatpak** from LecCheck\'s own repository:\n'
        '  updates arrive through Flatpak, step by step in this window.\n'
        '- **A clearer update window**: the size before you download, a\n'
        '  visible check of the file, and what to do when something fails.\n'
        '- Install it once with `flatpak install --user …`; it updates\n'
        '  itself after that.\n'
        '\n'
        '### Smaller things\n'
        '- **Import backup** on the welcome screen.\n'
        '- Linux no longer needs WebKitGTK.',
  );
  const flatpak = UpdateState(update: update, via: UpdateVia.flatpak);

  Future<void> updateShot(
    WidgetTester tester,
    UpdateState state,
    String name, {
    bool phone = false,
  }) async {
    final c = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.light,
      size: phone ? const Size(412, 915) : const Size(1440, 900),
      pixelRatio: phone ? 2.6 : 1,
      overrides: [updateProvider.overrideWith(() => _FixedUpdate(state))],
    );
    showUpdateDialog(
      c.read(routerProvider).routerDelegate.navigatorKey.currentContext!,
    );
    await _settle(tester);
    await _shot(tester, name);
  }

  testWidgets(
    'Update window · available',
    (tester) => updateShot(tester, flatpak, 'desktop_update_available'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'Update window · several versions behind',
    (tester) => updateShot(
      tester,
      UpdateState(
        update: update.withPrevious(const [
          ReleaseNote(
            version: '2.0.0-beta.14',
            build: 22,
            notes:
                '- **Week like a calendar**: tap or drag out a time and quick\n'
                '  add the meeting beside it.\n'
                '- Drag sessions to move or resize them on desktop, with Undo.',
          ),
          ReleaseNote(
            version: '2.0.0-beta.13',
            build: 21,
            notes:
                '- **Reminders that follow cancels**: canceling a session drops\n'
                '  its reminder.\n'
                '\n'
                '### Fixes\n'
                '- Linux stays signed in on keyrings without a password.',
          ),
        ]),
        via: UpdateVia.flatpak,
      ),
      'desktop_update_several',
    ),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'Update window · the Flatpak portal installs it',
    (tester) => updateShot(
      tester,
      const UpdateState(
        update: update,
        via: UpdateVia.flatpak,
        phase: UpdatePhase.downloading,
        portalProgress: 0.45,
      ),
      'desktop_update_progress',
    ),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'Update window · verified by Flatpak, Restart',
    (tester) => updateShot(
      tester,
      const UpdateState(
        update: update,
        via: UpdateVia.flatpak,
        phase: UpdatePhase.restart,
        portalProgress: 1,
      ),
      'desktop_update_restart',
    ),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'Update window · Flatpak may not update LecCheck',
    (tester) => updateShot(
      tester,
      const UpdateState(
        update: update,
        via: UpdateVia.flatpak,
        phase: UpdatePhase.failed,
        failedStep: UpdateStep.download,
        failure: UpdateFailure.flatpakDenied,
      ),
      'desktop_update_denied',
    ),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'Update window · checking the file (Android)',
    (tester) => updateShot(
      tester,
      const UpdateState(
        update: update,
        via: UpdateVia.apk,
        file: UpdateFile('https://example.com/a.apk', 'hash', size: 31200000),
        phase: UpdatePhase.verifying,
        received: 31200000,
        total: 31200000,
        bytesPerSecond: 4300000,
        checked: 19000000,
      ),
      'en_light_update_check',
      phone: true,
    ),
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  Future<void> recoveryShot(
    WidgetTester tester,
    String name, {
    required String locale,
    required ThemeMode mode,
    required bool readable,
    bool updateFailed = false,
  }) async {
    final now = DateTime(2026, 11, 10, 7, 45);
    await _pumpApp(
      tester,
      locale: locale,
      mode: mode,
      overrides: [
        databaseCheckProvider.overrideWith(
          (_) => updateFailed ? DatabaseCheck.failed : DatabaseCheck.damaged,
        ),
        dataRecoveryProvider.overrideWith(
          () => _FixedRecovery(readable, updateFailed),
        ),
        snapshotsProvider.overrideWith(
          (_) => [
            for (var day = 0; day < 3; day++)
              Snapshot(
                File('$day'),
                now.subtract(Duration(days: day)),
                SnapshotReason.daily,
              ),
          ],
        ),
      ],
    );
    await _shot(tester, name);
  }

  const changes = BackupChanges(
    semesters: [],
    courses: [
      CourseChange(
        kind: ChangeKind.removed,
        name: 'לוגיקה',
        semester: 'סמסטר א׳',
        colorKey: 'berry',
        meetings: 1,
        marks: 6,
      ),
      CourseChange(
        kind: ChangeKind.changed,
        name: 'מבני נתונים',
        semester: 'סמסטר א׳',
        colorKey: 'ocean',
        marks: 14,
        meetings: 1,
        classDetails: 2,
        details: true,
      ),
      CourseChange(
        kind: ChangeKind.changed,
        name: 'פיזיקה 1',
        semester: 'סמסטר א׳',
        colorKey: 'orange',
        marks: 1,
      ),
      CourseChange(
        kind: ChangeKind.added,
        name: 'אלגברה ליניארית',
        semester: 'סמסטר א׳',
        colorKey: 'mint',
        meetings: 2,
        marks: 9,
      ),
    ],
    noClassDays: true,
  );
  testWidgets('What a restore changes · Hebrew · light', (tester) async {
    await _pumpApp(tester, locale: 'he', mode: ThemeMode.light);
    unawaited(
      showRestoreChanges(tester.element(find.byType(Scaffold).first), changes),
    );
    await _settle(tester);
    await _shot(tester, 'he_light_restore_changes');
  });

  testWidgets('What an import changes · Hebrew · dark', (tester) async {
    await _pumpApp(tester, locale: 'he', mode: ThemeMode.dark);
    unawaited(
      showImportChanges(
        tester.element(find.byType(Scaffold).first),
        merge: BackupChanges(courses: [changes.courses.last]),
        replace: changes,
      ),
    );
    await _settle(tester);
    await _shot(tester, 'he_dark_import_changes');
  });

  testWidgets(
    'An update that failed · the data from before it',
    (tester) => recoveryShot(
      tester,
      'he_light_recovery_before_update',
      locale: 'he',
      mode: ThemeMode.light,
      readable: false,
      updateFailed: true,
    ),
  );

  testWidgets(
    'Damaged data · can be repaired',
    (tester) => recoveryShot(
      tester,
      'en_light_recovery_repair',
      locale: 'en',
      mode: ThemeMode.light,
      readable: true,
    ),
  );

  testWidgets(
    'Damaged data · from a backup, Hebrew',
    (tester) => recoveryShot(
      tester,
      'he_dark_recovery_backup',
      locale: 'he',
      mode: ThemeMode.dark,
      readable: false,
    ),
  );

  Future<void> moveShot(
    WidgetTester tester,
    MoveState state,
    String name,
  ) async {
    final c = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.light,
      size: const Size(1440, 900),
      pixelRatio: 1,
      overrides: [moveProvider.overrideWith(() => _FixedMove(state))],
    );
    showMoveDialog(
      c.read(routerProvider).routerDelegate.navigatorKey.currentContext!,
    );
    await _settle(tester);
    await _shot(tester, name);
  }

  testWidgets(
    'Move to the Flatpak · why and how',
    (tester) =>
        moveShot(tester, const MoveState(offered: true), 'desktop_move'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'Move to the Flatpak · installing',
    (tester) => moveShot(
      tester,
      const MoveState(
        offered: true,
        phase: MovePhase.installing,
        backup: '/home/me/leccheck-backup-2026-11-10.json',
        output: 'Installing 2/3… runtime/org.freedesktop.Platform/x86_64/26.08',
      ),
      'desktop_move_installing',
    ),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets('iPhone · English · light', (tester) async {
    final c = await _pumpApp(tester, locale: 'en', mode: ThemeMode.light);
    await _go(tester, c, '/settings');
    await _shot(tester, 'ios_settings');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Tips', (tester) async {
    final c = await _pumpApp(tester, locale: 'en', mode: ThemeMode.light);
    c.read(tipsProvider.notifier).again();
    await _go(tester, c, '/today');
    await _shot(tester, 'en_light_tip_today');
    await _go(tester, c, '/week');
    await _shot(tester, 'en_light_tip_week');
  });

  testWidgets('Tips · Hebrew · dark', (tester) async {
    final c = await _pumpApp(
      tester,
      locale: 'he',
      mode: ThemeMode.dark,
      preset: ThemePreset.grape,
    );
    c.read(tipsProvider.notifier).again();
    await _go(tester, c, '/today');
    await _shot(tester, 'he_dark_tip_today');
  });

  testWidgets('Tips · Desktop', (tester) async {
    final c = await _pumpApp(
      tester,
      locale: 'en',
      mode: ThemeMode.light,
      size: const Size(1440, 900),
      pixelRatio: 1,
    );
    c.read(tipsProvider.notifier).again();
    await _go(tester, c, '/week');
    await _shot(tester, 'desktop_tip_week');
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

  for (final (locale, mode) in [
    ('en', ThemeMode.light),
    ('he', ThemeMode.dark),
  ]) {
    testWidgets('Week · long names · $locale', (tester) async {
      final c = await _pumpApp(
        tester,
        locale: locale,
        mode: mode,
        longNames: true,
      );
      await _go(tester, c, '/week');
      await _shot(tester, '${locale}_${mode.name}_week_long_names');
    });

    // Needs marking's course buttons wrap, long names cut with "…".
    testWidgets('Home · long names · $locale', (tester) async {
      await _pumpApp(tester, locale: locale, mode: mode, longNames: true);
      await _shot(tester, '${locale}_${mode.name}_today_long_names');
    });
  }

  testWidgets('Onboarding', (tester) async {
    tester.view.physicalSize = const Size(412 * 2.6, 915 * 2.6);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final prefs = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    await prefs.setString('appearance.locale', 'en');
    await prefs.setString('appearance.mode', 'light');
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        minuteClockProvider.overrideWith((ref) => Stream.value(_now)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LecCheckApp(),
      ),
    );
    await _settle(tester);
    await _shot(tester, 'en_light_welcome');
    await _go(tester, container, '/setup');
    await _shot(tester, 'en_light_setup_choice');
    await _go(tester, container, '/semester');
    await _shot(tester, 'en_light_semester_form');
  });
}

/// A fixed move instead of looking for install.sh's folder.
class _FixedMove extends MoveController {
  _FixedMove(this.fixed);

  final MoveState fixed;

  @override
  MoveState build() => fixed;
}

/// A fixed update state instead of checking GitHub.
class _FixedPanopto extends PanoptoController {
  _FixedPanopto(this.fixed);

  final PanoptoView fixed;

  @override
  PanoptoView build() => fixed;

  @override
  Future<void> reload() async {}
}

class _FixedUpdate extends UpdateController {
  _FixedUpdate(this.fixed);

  final UpdateState fixed;

  @override
  UpdateState build() => fixed;
}
