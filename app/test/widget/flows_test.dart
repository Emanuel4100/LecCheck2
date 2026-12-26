import 'dart:async';
import 'dart:io';

import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:leccheck/domain/recording_match.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/last_undo.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/recordings_controller.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/app/sync_providers.dart';
import 'package:leccheck/app/update_controller.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/backup/snapshot_service.dart';
import 'package:leccheck/core/backup/timetable_import.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/core/report/report_sender.dart';
import 'package:leccheck/features/settings/report_page.dart';
import 'package:leccheck/features/onboarding/first_run.dart';
import 'package:leccheck/features/onboarding/tips.dart';
import 'package:leccheck/features/session/session_sheet.dart';
import 'package:leccheck/features/today/today_page.dart';
import 'package:leccheck/core/update/update_service.dart';
import 'package:leccheck/core/icons/lec_icons.dart';
import 'package:leccheck/domain/holidays/jewish_holidays.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:leccheck/features/session/session_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:leccheck/app/notification_controller.dart';
import 'package:leccheck/core/notifications/notification_service.dart';

import '../core/fake_reminder_os.dart';

final _now = DateTime(2026, 10, 20, 13, 0); // Tuesday, after the 10:00 lecture

Future<(ProviderContainer, AppDatabase)> _start(
  WidgetTester tester, {
  bool withSemester = true,
  bool withCourse = true,
  int? startTab,
  bool firstRun = false,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);

  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
  await prefs.setString('appearance.locale', 'en');
  if (startTab != null) await prefs.setInt('startup.tab', startTab);
  // Set up with this version's first run (the setup choice).
  if (firstRun) await prefs.setBool(FirstRun.newKey, true);
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final repo = ScheduleRepository(db);
  await tester.runAsync(() async {
    if (!withSemester) return;
    await repo.saveSemester(
      SemesterInfo(
        id: 'sem',
        name: 'Semester A',
        start: LocalDate.parse('2026-10-18'),
        end: LocalDate.parse('2027-01-22'),
      ),
    );
    if (withCourse) {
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
    }
  });

  final container = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      snapshotServiceProvider.overrideWithValue(
        SnapshotService(
          repo,
          () async => Directory.systemTemp.createTemp('flows_snapshots'),
        ),
      ),
      minuteClockProvider.overrideWith((ref) => Stream.value(_now)),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const LecCheckApp()),
  );
  await _settle(tester);
  return (container, db);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// Settles until [done], for work with real I/O (a backup snapshot).
Future<void> _settleUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 40 && !done(); i++) {
    await _settle(tester);
  }
}

/// In the chatbot import: on to its answer, [text] typed in, then (when it
/// reads) on to checking it.
Future<void> _typeAnswer(WidgetTester tester, String text) async {
  final next = find.widgetWithText(FilledButton, 'Next');
  for (var i = 0; i < 2; i++) {
    await tester.tap(next);
    await _settle(tester);
  }
  await tester.enterText(find.byType(TextField), text);
  await _settle(tester);
  if (tester.widget<FilledButton>(next).onPressed != null) {
    await tester.tap(next);
    await _settle(tester);
  }
}

Future<String?> _statusOf(WidgetTester tester, AppDatabase db) async {
  final rows = await tester.runAsync(
    () => db.select(db.sessionOverrides).get(),
  );
  return rows!.isEmpty ? null : rows.single.status;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // ignore: invalid_use_of_visible_for_testing_member
  PackageInfo.setMockInitialValues(
    appName: 'LecCheck',
    packageName: 'com.leccheck.app',
    version: '2.0.0',
    buildNumber: '12',
    buildSignature: '',
  );

  testWidgets('quick-mark a pending session, then undo', (tester) async {
    final (_, db) = await _start(tester);
    expect(find.text('Needs marking'), findsOneWidget);

    await tester.tap(find.byTooltip('Attended').first);
    await _settle(tester);
    expect(await _statusOf(tester, db), 'attended');
    expect(find.text("You're all caught up"), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect(await _statusOf(tester, db), isNull);
    expect(find.text('Needs marking'), findsOneWidget);
  });

  testWidgets('a letter that is also a shortcut reaches a text field', (
    tester,
  ) async {
    final (container, _) = await _start(tester);
    container.read(routerProvider).go('/today/sessions');
    await _settle(tester);
    await tester.tap(find.byType(SearchBar));
    await tester.pump();

    final handled = await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
    expect(handled, isFalse, reason: 'the "this week" shortcut took the key');
  });

  testWidgets('opens on the chosen tab', (tester) async {
    await _start(tester, startTab: 1);
    expect(find.textContaining(RegExp(r'^Week \d+$')), findsOneWidget);
  });

  testWidgets('a tab that no longer exists opens Today', (tester) async {
    final (container, _) = await _start(tester, startTab: 9);
    expect(container.read(startTabProvider), 0);
  });

  testWidgets('Ctrl+Z on Week undoes the last change', (tester) async {
    final (container, _) = await _start(tester, startTab: 1);
    var undone = 0;
    container.read(lastUndoProvider).remember(() => undone++);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _settle(tester);

    expect(undone, 1);
    expect(find.text('Undone'), findsOneWidget);
  });

  group('the wheel on Week', () {
    // The week LecCheck opens on follows the real date.
    int shownWeek(WidgetTester tester) {
      final title = tester.widget<Text>(
        find.textContaining(RegExp(r'^Week \d+$')),
      );
      return int.parse(title.data!.split(' ').last);
    }

    Future<void> wheel(WidgetTester tester, Offset at, Offset delta) async {
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      mouse.hover(at);
      await tester.sendEventToBinding(mouse.scroll(delta));
      await tester.pumpAndSettle();
    }

    testWidgets('Shift+wheel changes the week', (tester) async {
      await _start(tester, startTab: 1);
      final week = shownWeek(tester);
      final grid = tester.getCenter(find.byType(PageView));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await wheel(tester, grid, const Offset(0, 100));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(shownWeek(tester), week + 1);
    });

    testWidgets('a plain wheel stays on the week', (tester) async {
      await _start(tester, startTab: 1);
      final week = shownWeek(tester);
      final grid = tester.getCenter(find.byType(PageView));
      await wheel(tester, grid, const Offset(0, 100));
      expect(shownWeek(tester), week);
    });

    testWidgets('a wheel over the day names changes the week', (tester) async {
      await _start(tester, startTab: 1);
      final week = shownWeek(tester);
      final header = tester.getCenter(find.text('Tue').first);
      await wheel(tester, header, const Offset(0, 100));
      expect(shownWeek(tester), week + 1);
    });
  });

  testWidgets('the arrow beside Attended offers every status', (tester) async {
    final (_, db) = await _start(tester);
    await tester.tap(find.byTooltip('More options').first);
    await tester.pumpAndSettle();
    for (final label in ['Attended', 'Missed', 'Watched', 'Skipped']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await tester.tap(find.text('Missed'));
    await _settle(tester);
    expect(await _statusOf(tester, db), 'missed');
  });

  testWidgets('course editor requires a name', (tester) async {
    final (container, db) = await _start(tester, withCourse: false);
    container.read(routerProvider).push('/course-editor');
    await _settle(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);
    expect(find.text('Enter a course name'), findsOneWidget);
    final courses = await tester.runAsync(() => db.select(db.courses).get());
    expect(courses, isEmpty);

    await tester.enterText(find.byType(TextField).first, 'Physics');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);
    // No meetings: it would show nowhere, so it asks first.
    expect(find.text('Save without meetings?'), findsOneWidget);
    await tester.tap(find.text('Save anyway'));
    await _settle(tester);
    final saved = await tester.runAsync(() => db.select(db.courses).get());
    expect(saved!.single.name, 'Physics');
  });

  testWidgets('saving a course without meetings: Add meeting opens one', (
    tester,
  ) async {
    final (container, db) = await _start(tester, withCourse: false);
    container.read(routerProvider).push('/course-editor');
    await _settle(tester);
    await tester.enterText(find.byType(TextField).first, 'Physics');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Add meeting'),
      ),
    );
    await _settle(tester);
    expect(find.text('Save without meetings?'), findsNothing);
    // The meeting sheet, and nothing saved yet.
    expect(find.text('New meeting'), findsOneWidget);
    final saved = await tester.runAsync(() => db.select(db.courses).get());
    expect(saved, isEmpty);
  });

  testWidgets('a long name gets a suggested short name', (tester) async {
    final (container, db) = await _start(tester, withCourse: false);
    container.read(routerProvider).push('/course-editor');
    await _settle(tester);
    await tester.enterText(
      find.byType(TextField).first,
      'Introduction to Computer Science',
    );
    await tester.pump();
    await tester.tap(find.text('Use “Intr. Comp. Sci.”'));
    await tester.pump();
    expect(find.text('Use “Intr. Comp. Sci.”'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);
    await tester.tap(find.text('Save anyway'));
    await _settle(tester);
    final saved = await tester.runAsync(() => db.select(db.courses).get());
    expect(saved!.single.shortName, 'Intr. Comp. Sci.');
  });

  testWidgets('leaving the editor with changes asks first', (tester) async {
    final (container, _) = await _start(tester, withCourse: false);
    container.read(routerProvider).push('/course-editor');
    await _settle(tester);
    await tester.enterText(find.byType(TextField).first, 'Draft');
    await tester.pump();

    final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
    await navigator.maybePop();
    await _settle(tester);
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await _settle(tester);
    expect(find.text('New course'), findsOneWidget);
  });

  testWidgets('Stats explains how attendance is counted', (tester) async {
    final (container, _) = await _start(tester);
    container.read(routerProvider).go('/stats');
    await _settle(tester);
    await tester.tap(find.byTooltip("How it's counted"));
    await _settle(tester);
    expect(find.textContaining('With recordings also counts'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await _settle(tester);
    expect(find.textContaining('With recordings also counts'), findsNothing);
  });

  testWidgets('Stats shows a square for every class and opens it', (
    tester,
  ) async {
    final (container, db) = await _start(tester);
    await tester.runAsync(
      () => ScheduleRepository(db).setStatusFor(
        meetingId: 'm1',
        originalDate: LocalDate.parse('2026-10-20'),
        status: AttendanceStatus.watched,
      ),
    );
    container.read(routerProvider).go('/stats');
    await _settle(tester);
    // A watched recording isn't attendance; it gets its own line.
    expect(find.text('Attended 0 of 1'), findsOneWidget);
    expect(find.text('With recordings 1 of 1 · 100%'), findsOneWidget);
    // Tuesdays from 20 Oct to 19 Jan: 14 lectures, one per square.
    final lectures = find.bySemanticsLabel(
      'Lecture: Watched recording 1, Still to come 13',
    );
    expect(lectures, findsOneWidget);
    final first = find.byTooltip(
      'Lecture #1 · Tue, Oct 20 · Watched recording',
    );
    expect(first, findsOneWidget);
    await tester.tap(first);
    await _settle(tester);
    // That class's sheet.
    expect(find.byType(SessionSheet), findsOneWidget);
  });

  testWidgets('a day\'s classes can all be canceled and restored', (
    tester,
  ) async {
    final (container, db) = await _start(tester);
    final day = LocalDate.parse('2026-10-20'); // today, with the lecture
    container.read(routerProvider).go('/week');
    await _settle(tester);
    Future<void> openDay() async {
      await tester.tap(
        find.descendant(
          of: find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_DayHeader',
          ),
          matching: find.text('20'),
        ),
      );
      await _settle(tester);
    }

    await openDay();
    await tester.ensureVisible(find.text('Cancel all classes'));
    await tester.tap(find.text('Cancel all classes'));
    await _settle(tester);
    expect(await _statusOf(tester, db), 'canceled');
    expect(container.read(dayCanceledProvider(day)), isTrue);
    expect(find.byTooltip('All classes canceled'), findsWidgets);

    await openDay();
    await tester.ensureVisible(find.text('Restore classes'));
    await tester.tap(find.text('Restore classes'));
    await _settle(tester);
    expect(await _statusOf(tester, db), isNull);
    expect(container.read(dayCanceledProvider(day)), isFalse);
  });

  testWidgets('All sessions filters and sorts by recording', (tester) async {
    final (container, db) = await _start(tester);
    final upcoming = container
        .read(occurrenceIndexProvider)
        .all
        .where((o) => !o.hasStarted(_now))
        .toList();
    final withRecording = upcoming[2];
    await tester.runAsync(
      () =>
          ScheduleRepository(db)
              .setRecordingUrl(withRecording, 'https://example.com/rec'),
    );
    container.read(routerProvider).go('/today/sessions');
    await _settle(tester);
    await tester.tap(find.text('Coming up'));
    await _settle(tester);
    String firstTile() =>
        tester.widget<SessionTile>(find.byType(SessionTile).first).sessionId;
    expect(firstTile(), upcoming.first.id);

    await tester.ensureVisible(find.text('Oldest first'));
    await _settle(tester);
    await tester.tap(find.text('Oldest first'));
    await _settle(tester);
    await tester.tap(find.text('Recordings first').last);
    await _settle(tester);
    expect(firstTile(), withRecording.id);

    await tester.ensureVisible(find.text('Has recording'));
    await _settle(tester);
    await tester.tap(find.text('Has recording'));
    await _settle(tester);
    expect(find.byType(SessionTile), findsOneWidget);
  });

  testWidgets('a saved recording is a link with an edit button', (
    tester,
  ) async {
    final (container, db) = await _start(tester);
    final session = container.read(occurrenceIndexProvider).all.first;
    await tester.runAsync(
      () =>
          ScheduleRepository(db)
              .setRecordingUrl(session, 'https://example.com/rec'),
    );
    await _settle(tester);
    unawaited(
      showSessionSheet(tester.element(find.byType(TodayPage)), session.id),
    );
    await _settle(tester);
    await tester.ensureVisible(find.text('Recording link'));
    await _settle(tester);
    expect(find.text('Recording link'), findsOneWidget);
    // Only the subject and the notes: no field for the link.
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('https://example.com/rec'), findsNothing);

    await tester.tap(find.byTooltip('Edit'));
    await _settle(tester);
    expect(find.text('https://example.com/rec'), findsOneWidget);

    // Leaving the field saves the change and goes back to the link.
    await tester.enterText(
      find.widgetWithText(TextField, 'https://example.com/rec'),
      'https://example.com/new',
    );
    FocusManager.instance.primaryFocus!.unfocus();
    await _settle(tester);
    expect(find.text('https://example.com/new'), findsNothing);
    expect(find.byTooltip('Edit'), findsOneWidget);
    expect(
      container.read(sessionProvider(session.id))?.recordingUrl,
      'https://example.com/new',
    );
  });

  group('removing a recording link with Panopto in use', () {
    PanoptoRecording found(String id) => PanoptoRecording(
      id: id,
      name: 'Calculus',
      wallStart: (date: LocalDate.parse('2026-10-20'), minute: 600),
      durationSec: 6000,
      complete: true,
      viewerUrl: 'https://example.panopto.eu/Panopto/Pages/Viewer.aspx?id=$id',
    );

    Future<void> clearLink(WidgetTester tester, String shown) async {
      // The sheet's (Today's card behind it may have one too).
      await tester.ensureVisible(find.text('Recording link').last);
      await _settle(tester);
      await tester.tap(find.byTooltip('Edit').last);
      await _settle(tester);
      await tester.enterText(find.widgetWithText(TextField, shown), '');
      FocusManager.instance.primaryFocus!.unfocus();
      await _settle(tester);
    }

    testWidgets('a found link: Put it back shows it again', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final (container, db) = await _start(tester);
      final session = container.read(occurrenceIndexProvider).all.first;
      final rec = found('f1');
      await tester.runAsync(
        () =>
            ScheduleRepository(db)
                .setFoundRecordings([FoundRecording(session, rec)]),
      );
      await _settle(tester);
      unawaited(
        showSessionSheet(tester.element(find.byType(TodayPage)), session.id),
      );
      await _settle(tester);
      expect(find.text('Found in Panopto'), findsOneWidget);
      await clearLink(tester, rec.viewerUrl);

      expect(find.text('Was it the wrong recording?'), findsOneWidget);
      await tester.tap(find.text('Put it back'));
      await _settle(tester);
      final now = container.read(sessionProvider(session.id))!;
      expect((now.recordingUrl, now.recordingAuto), (rec.viewerUrl, true));
    });

    testWidgets('a pasted link: Leave empty keeps it removed', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final (container, db) = await _start(tester);
      final all = container.read(occurrenceIndexProvider).all;
      final repo = ScheduleRepository(db);
      // Panopto found a link elsewhere: it's in use. (One write per
      // runAsync: the app's queries wake up in between.)
      await tester.runAsync(
        () => repo.setFoundRecordings([FoundRecording(all[1], found('f2'))]),
      );
      await _settle(tester);
      await tester.runAsync(
        () => repo.setRecordingUrl(all.first, 'https://example.com/mine'),
      );
      await _settle(tester);
      unawaited(
        showSessionSheet(tester.element(find.byType(TodayPage)), all.first.id),
      );
      await _settle(tester);
      await clearLink(tester, 'https://example.com/mine');

      expect(find.text('Let Panopto find it?'), findsOneWidget);
      await tester.tap(find.text('Leave empty'));
      await _settle(tester);
      expect(container.read(sessionProvider(all.first.id))?.recordingUrl, '');
    });

    testWidgets('without Panopto nothing is asked', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final (container, db) = await _start(tester);
      final session = container.read(occurrenceIndexProvider).all.first;
      await tester.runAsync(
        () =>
            ScheduleRepository(db)
                .setRecordingUrl(session, 'https://example.com/mine'),
      );
      await _settle(tester);
      unawaited(
        showSessionSheet(tester.element(find.byType(TodayPage)), session.id),
      );
      await _settle(tester);
      await clearLink(tester, 'https://example.com/mine');
      expect(find.byType(AlertDialog), findsNothing);
      expect(container.read(sessionProvider(session.id))?.recordingUrl, '');
    });
  });

  group('reception hours', () {
    Future<(ProviderContainer, ScheduleRepository)> withHours(
      WidgetTester tester,
    ) async {
      final (container, db) = await _start(tester);
      final repo = ScheduleRepository(db);
      final course = container.read(coursesProvider).items.first;
      await tester.runAsync(
        () => repo.addMeeting(
          MeetingRule(
            id: 'hours',
            courseId: course.id,
            type: SessionType.reception,
            kind: MeetingKind.weekly,
            weekday: DateTime.wednesday,
            startMin: 13 * 60,
            endMin: 14 * 60,
          ),
        ),
      );
      await _settle(tester);
      return (container, repo);
    }

    testWidgets('are never sessions', (tester) async {
      final (container, _) = await withHours(tester);
      expect(
        container
            .read(occurrenceIndexProvider)
            .all
            .where((o) => o.type == SessionType.reception),
        isEmpty,
      );
    });

    testWidgets('show on Week only with the option on', (tester) async {
      final (container, _) = await withHours(tester);
      container.read(routerProvider).go('/week');
      await _settle(tester);
      Finder box() => find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_ReceptionBox',
      );
      expect(box(), findsNothing);
      container.read(receptionHoursProvider.notifier).set(true);
      await _settle(tester);
      expect(box(), findsOneWidget);
    });

    testWidgets('beside a class are a strip it leaves room for', (
      tester,
    ) async {
      final (container, repo) = await withHours(tester);
      // Tuesday 11:00-13:00, over the 10:00-12:00 lecture.
      await tester.runAsync(
        () => repo.addMeeting(
          const MeetingRule(
            id: 'hours2',
            courseId: 'c1',
            type: SessionType.reception,
            kind: MeetingKind.weekly,
            weekday: DateTime.tuesday,
            startMin: 11 * 60,
            endMin: 13 * 60,
          ),
        ),
      );
      container.read(receptionHoursProvider.notifier).set(true);
      container.read(routerProvider).go('/week');
      await _settle(tester);
      final strip = find.byKey(const ValueKey('reception-hours2'));
      final lecture = find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_GridTile',
      );
      expect(strip, findsOneWidget);
      expect(lecture, findsOneWidget);
      final s = tester.getRect(strip);
      final t = tester.getRect(lecture);
      expect(s.width, lessThan(10));
      expect(s.overlaps(t), isFalse);
      // Wednesday's hour has no class beside it: still a full box.
      expect(
        tester.getRect(find.byKey(const ValueKey('reception-hours'))).width,
        greaterThan(20),
      );
    });
  });

  group('first run', () {
    testWidgets('a guest imports with a chatbot, which makes the semester', (
      tester,
    ) async {
      final (_, db) = await _start(tester, withSemester: false);
      await tester.tap(find.text('Continue without an account'));
      await _settle(tester);
      expect(find.text('How do you want to add your courses?'), findsOneWidget);
      await tester.tap(find.text('Import from a screenshot'));
      await _settle(tester);
      // Still there: without a semester, the router used to send it back
      // to the welcome screen.
      expect(find.text('Import timetable with a chatbot'), findsOneWidget);
      await _typeAnswer(tester, timetableExample);
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text('Add semester'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Add semester'));
      await _settle(tester);
      await tester.tap(find.text('Add semester'));
      // A backup snapshot is written first.
      await _settleUntil(
        tester,
        () => find.text('Add semester').evaluate().isEmpty,
      );
      final semesters = await tester.runAsync(
        () => db.select(db.semesters).get(),
      );
      expect(semesters!.single.name, 'Semester A 2026/27');
      expect(find.text('How do you want to add your courses?'), findsNothing);

      // It started on Sunday: that lecture already happened.
      expect(find.text('1 class already happened'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Mark all attended'));
      await _settle(tester);
      expect(find.text('1 class already happened'), findsNothing);
      final marks = await tester.runAsync(
        () => db.select(db.sessionOverrides).get(),
      );
      expect(marks!.single.status, 'attended');
    });

    testWidgets('past classes, one at a time', (tester) async {
      final (container, db) = await _start(tester);
      await tester.runAsync(
        () => ScheduleRepository(db).addMeeting(
          const MeetingRule(
            id: 'm2',
            courseId: 'c1',
            type: SessionType.practice,
            kind: MeetingKind.weekly,
            weekday: DateTime.sunday,
            startMin: 9 * 60,
            endMin: 10 * 60,
          ),
        ),
      );
      // A course whose classes haven't started: nothing to ask.
      container.read(pastClassesProvider.notifier).ask('sem', ['later']);
      await _settle(tester);
      expect(find.textContaining('already happened'), findsNothing);
      // As after adding Calculus (any time, not only a first setup).
      container.read(pastClassesProvider.notifier).ask('sem', ['c1']);
      await _settle(tester);
      expect(find.text('2 classes already happened'), findsOneWidget);
      expect(
        find.text(
          'They happened before you added Calculus to LecCheck. '
          'What should happen with them?',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Go through them'));
      await _settle(tester);
      // Oldest first: Sunday's practice.
      expect(find.text('1 of 2'), findsOneWidget);
      expect(find.textContaining('Practice'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Missed'));
      await _settle(tester);
      expect(find.text('2 of 2'), findsOneWidget);
      // Back changes the one before.
      await tester.tap(find.text('Back'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Attended'));
      await _settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Watched'));
      await _settle(tester);
      expect(find.text("That's all of them"), findsOneWidget);
      final marks = await tester.runAsync(
        () => db.select(db.sessionOverrides).get(),
      );
      expect(
        {for (final m in marks!) m.originalDate: m.status},
        {'2026-10-18': 'attended', '2026-10-20': 'watched'},
      );
      await tester.tap(find.text('Done'));
      await _settle(tester);
      // Asked once.
      expect(find.text('2 classes already happened'), findsNothing);
      expect(container.read(pastClassesProvider), isEmpty);
    });

    testWidgets('a first setup asked about by an older version', (
      tester,
    ) async {
      final (container, _) = await _start(tester);
      final prefs = container.read(sharedPrefsProvider);
      await prefs.setString(FirstRun.pastKey, 'sem');
      await prefs.setInt(
        FirstRun.pastAtKey,
        _now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
      );
      container.invalidate(pastClassesProvider);
      await _settle(tester);
      // Every course's classes before then: Tuesday's lecture at 10:00.
      expect(find.text('1 class already happened'), findsOneWidget);
      expect(
        find.text(
          'They happened before you added Calculus to LecCheck. '
          'What should happen with them?',
        ),
        findsOneWidget,
      );
      // Moved to the new key.
      expect(prefs.getString(FirstRun.pastKey), isNull);
      expect(prefs.getString(PastClassesController.key), isNotNull);
      await tester.tap(find.text('Leave them for now'));
      await _settle(tester);
      expect(find.text('1 class already happened'), findsNothing);
      expect(prefs.getString(PastClassesController.key), isNull);
    });

    testWidgets('by hand: the semester, then a course at a time', (
      tester,
    ) async {
      final (_, db) = await _start(tester, withSemester: false);
      await tester.tap(find.text('Continue without an account'));
      await _settle(tester);
      await tester.tap(find.text('Add them myself'));
      await _settle(tester);
      expect(find.text('Set up your semester'), findsOneWidget);
      await tester.tap(find.text('Create semester'));
      await _settle(tester);

      FilledButton next() => tester.widget<FilledButton>(
        find.descendant(
          of: find.byType(SafeArea).last,
          matching: find.byType(FilledButton),
        ),
      );
      Future<void> tapNext() async {
        next().onPressed!();
        await _settle(tester);
      }

      expect(find.text("What's the course called?"), findsOneWidget);
      expect(next().onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'Algebra');
      await _settle(tester);
      await tapNext();
      // The number is optional: Skip.
      expect(find.text('Skip'), findsOneWidget);
      await tapNext();

      expect(find.text('When are its lectures?'), findsOneWidget);
      // A lecture time waits for its day and hours: until then, Skip.
      expect(find.text('Skip'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('weekday-1')));
      await tester.tap(find.byKey(const ValueKey('weekday-3')));
      await _settle(tester);
      for (final label in ['Start', 'End']) {
        await tester.tap(find.widgetWithText(InputDecorator, label));
        await _settle(tester);
        await tester.tap(find.text('OK'));
        await _settle(tester);
      }
      await tapNext();
      expect(find.text('Does it have practices?'), findsOneWidget);
      await tapNext();
      expect(find.text('And labs?'), findsOneWidget);
      expect(find.text('Add course'), findsOneWidget);
      await tapNext();

      expect(find.text('Algebra is in your timetable'), findsOneWidget);
      final (courses, meetings) = (await tester.runAsync(
        () async => (
          await db.select(db.courses).get(),
          await db.select(db.meetings).get(),
        ),
      ))!;
      expect(courses.single.name, 'Algebra');
      // One meeting a day, 10:00–11:30 from the pickers.
      expect(meetings.map((m) => m.weekday), unorderedEquals([1, 3]));
      expect(meetings.map((m) => (m.startMin, m.endMin)).toSet(), {(600, 690)});

      await tester.tap(find.text("That's all"));
      await _settle(tester);
      expect(find.text('No courses yet'), findsNothing);
    });
  });

  group('tips', () {
    testWidgets('not for devices set up before', (tester) async {
      await _start(tester);
      expect(find.textContaining('How was class?'), findsNothing);
    });

    testWidgets('one per screen, until Got it; Show the tips again', (
      tester,
    ) async {
      final (container, _) = await _start(tester, firstRun: true);
      // Today: under the class to mark, instead of the swipe hint.
      expect(find.textContaining('How was class?'), findsOneWidget);
      expect(
        find.text('Swipe right for attended, left for missed'),
        findsNothing,
      );
      await tester.tap(find.text('Got it'));
      await _settle(tester);
      expect(find.textContaining('How was class?'), findsNothing);

      container.read(routerProvider).go('/week');
      await _settle(tester);
      expect(find.textContaining('Tap an empty spot'), findsOneWidget);
      await tester.tap(find.text('Got it'));
      await _settle(tester);
      expect(find.textContaining('Tap an empty spot'), findsNothing);

      container.read(tipsProvider.notifier).again();
      container.read(routerProvider).go('/today');
      await _settle(tester);
      expect(find.textContaining('How was class?'), findsOneWidget);
    });
  });

  group('Add course', () {
    FilledButton next(WidgetTester tester) => tester.widget<FilledButton>(
      find.descendant(
        of: find.byType(SafeArea).last,
        matching: find.byType(FilledButton),
      ),
    );
    Future<void> tapNext(WidgetTester tester) async {
      next(tester).onPressed!();
      await _settle(tester);
    }

    /// From Courses' add button to the builder's first question.
    Future<void> openBuilder(WidgetTester tester, ProviderContainer c) async {
      c.read(routerProvider).go('/courses');
      await _settle(tester);
      await tester.tap(find.byTooltip('Add'));
      await _settle(tester);
      await tester.tap(find.text('Add course'));
      await _settle(tester);
      expect(find.text("What's the course called?"), findsOneWidget);
    }

    testWidgets('opens the builder, which goes back to Courses; Home asks '
        'about its classes that already happened', (tester) async {
      final (container, db) = await _start(tester);
      await openBuilder(tester, container);
      await tester.enterText(find.byType(TextField), 'Algebra');
      await _settle(tester);
      await tapNext(tester);
      await tapNext(tester);
      // Sundays, 10:00–11:30: last Sunday's already happened.
      await tester.tap(find.byKey(const ValueKey('weekday-7')));
      await _settle(tester);
      for (final label in ['Start', 'End']) {
        await tester.tap(find.widgetWithText(InputDecorator, label));
        await _settle(tester);
        await tester.tap(find.text('OK'));
        await _settle(tester);
      }
      await tapNext(tester);
      await tapNext(tester);
      await tapNext(tester);
      expect(find.text('Algebra is in your timetable'), findsOneWidget);

      // Edit details: the full editor on the course just added.
      await tester.tap(find.text('Edit details'));
      await _settle(tester);
      expect(find.text('Edit course'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Algebra'), findsOneWidget);
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).last,
      );
      await navigator.maybePop();
      await _settle(tester);
      expect(find.text('Algebra is in your timetable'), findsOneWidget);

      await tester.tap(find.text("That's all"));
      await _settle(tester);
      expect(container.read(routerProvider).state.uri.path, '/courses');
      final courses = await tester.runAsync(() => db.select(db.courses).get());
      expect(
        courses!.map((c) => c.name),
        unorderedEquals(['Calculus', 'Algebra']),
      );

      container.read(routerProvider).go('/today');
      await _settle(tester);
      // Only Algebra's: Calculus was there before.
      expect(find.text('1 class already happened'), findsOneWidget);
      expect(
        find.text(
          'They happened before you added Algebra to LecCheck. '
          'What should happen with them?',
        ),
        findsOneWidget,
      );
    });

    testWidgets('asks before adding a course with no meetings', (tester) async {
      final (container, db) = await _start(tester);
      await openBuilder(tester, container);
      await tester.enterText(find.byType(TextField), 'Seminar');
      await _settle(tester);
      await tapNext(tester);
      await tapNext(tester);
      Future<void> skipMeetings() async {
        // No lectures: the time waiting to be filled in goes.
        await tester.tap(find.byTooltip('Remove'));
        await _settle(tester);
        for (var i = 0; i < 3; i++) {
          await tapNext(tester);
        }
      }

      await skipMeetings();
      expect(find.text('Save without meetings?'), findsOneWidget);
      // Add meeting: back to the lectures, with a time to fill in.
      await tester.tap(find.widgetWithText(FilledButton, 'Add meeting'));
      await _settle(tester);
      expect(find.text('When are its lectures?'), findsOneWidget);
      expect(find.byTooltip('Remove'), findsOneWidget);

      await skipMeetings();
      await tester.tap(find.text('Save anyway'));
      await _settle(tester);
      expect(find.text('Seminar is in your timetable'), findsOneWidget);
      final (courses, meetings) = (await tester.runAsync(
        () async => (
          await db.select(db.courses).get(),
          await db.select(db.meetings).get(),
        ),
      ))!;
      expect(courses.map((c) => c.name), contains('Seminar'));
      expect(meetings.where((m) => m.courseId != 'c1'), isEmpty);
    });

    testWidgets('a half-filled time says what is missing; an untouched one '
        'is skipped', (tester) async {
      final (container, db) = await _start(tester);
      await openBuilder(tester, container);
      await tester.enterText(find.byType(TextField), 'Lab');
      await _settle(tester);
      await tapNext(tester);
      await tapNext(tester);

      // The lecture time waiting to be filled in, left as it is: Skip.
      Finder button(String label) => find.widgetWithText(FilledButton, label);
      expect(button('Skip'), findsOneWidget);
      await tapNext(tester);
      expect(find.text('Does it have practices?'), findsOneWidget);
      await tapNext(tester);

      // Labs: several times, the first with a day only.
      expect(find.text('And labs?'), findsOneWidget);
      Future<void> add(String label) async {
        final b = find.text(label);
        await tester.ensureVisible(b);
        await _settle(tester);
        await tester.tap(b);
        await _settle(tester);
      }

      await add('Add a time');
      await tester.tap(find.byKey(const ValueKey('weekday-1')));
      await _settle(tester);
      for (var i = 0; i < 3; i++) {
        await add('Another time');
      }
      expect(find.text('Choose a time'), findsNothing);
      final first = find.byKey(const ValueKey('weekday-1')).first;
      expect(first.hitTestable(), findsNothing);

      await tapNext(tester);
      expect(find.text('And labs?'), findsOneWidget);
      // Scrolled back to it: start and end are missing, the day isn't, and
      // the untouched times say nothing.
      expect(first.hitTestable(), findsOneWidget);
      expect(find.text('Choose a time'), findsNWidgets(2));
      expect(find.text('Choose at least one day'), findsNothing);

      // Hours, but no day any more: said right away, as it was pointed out.
      await tester.tap(first);
      await _settle(tester);
      expect(find.text('Choose at least one day'), findsOneWidget);
      for (final label in ['Start', 'End']) {
        await tester.tap(find.widgetWithText(InputDecorator, label).first);
        await _settle(tester);
        await tester.tap(find.text('OK'));
        await _settle(tester);
      }
      await tapNext(tester);
      expect(find.text('Choose at least one day'), findsOneWidget);
      expect(find.text('Choose a time'), findsNothing);

      await tester.tap(first);
      await _settle(tester);
      expect(find.text('Choose at least one day'), findsNothing);
      await tapNext(tester);
      expect(find.text('Lab is in your timetable'), findsOneWidget);
      final meetings = await tester.runAsync(
        () => db.select(db.meetings).get(),
      );
      final added = meetings!.where((m) => m.courseId != 'c1').toList();
      expect(added.map((m) => (m.type, m.weekday)), [('lab', 1)]);
    });

    testWidgets('closing with a course half done asks first', (tester) async {
      final (container, db) = await _start(tester);
      await openBuilder(tester, container);
      await tester.enterText(find.byType(TextField), 'Draft');
      await _settle(tester);
      await tester.tap(find.byTooltip('Close'));
      await _settle(tester);
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await _settle(tester);
      expect(find.text("What's the course called?"), findsOneWidget);

      await tester.tap(find.byTooltip('Close'));
      await _settle(tester);
      await tester.tap(find.text('Discard'));
      await _settle(tester);
      expect(container.read(routerProvider).state.uri.path, '/courses');
      final courses = await tester.runAsync(() => db.select(db.courses).get());
      expect(courses!.map((c) => c.name), ['Calculus']);
    });
  });

  group('Get started', () {
    const redirect = 'https://sync.example/v1/panopto/done';

    testWidgets('not for devices set up before', (tester) async {
      await _start(
        tester,
        overrides: [panoptoRedirectProvider.overrideWithValue(redirect)],
      );
      expect(find.text('Get started'), findsNothing);
    });

    testWidgets("what's left, each a tap away; closed for good", (
      tester,
    ) async {
      final (container, _) = await _start(
        tester,
        firstRun: true,
        overrides: [panoptoRedirectProvider.overrideWithValue(redirect)],
      );
      expect(find.text('Get started'), findsOneWidget);
      expect(find.text('1 of 3 done'), findsOneWidget);

      // Panopto in plain words first; this university doesn't use it.
      await tester.tap(find.text('Find class recordings'));
      await _settle(tester);
      expect(find.text('Recordings from Panopto'), findsOneWidget);
      await tester.tap(find.text("My university doesn't use it"));
      await _settle(tester);
      expect(find.text('Find class recordings'), findsNothing);
      expect(find.text('1 of 2 done'), findsOneWidget);

      // Reminders: the settings themselves, in a sheet.
      await tester.tap(find.text('Turn on reminders'));
      await _settle(tester);
      expect(find.text('Before class'), findsOneWidget);
      await tester.tapAt(const Offset(20, 20));
      await _settle(tester);

      await tester.tap(find.byTooltip('Close'));
      await _settle(tester);
      expect(find.text('Get started'), findsNothing);
      expect(
        container.read(sharedPrefsProvider).getBool(FirstRun.cardKey),
        isTrue,
      );
    });
  });

  group('timetable import', () {
    testWidgets('from an empty semester, fills it instead of adding one', (
      tester,
    ) async {
      final (_, db) = await _start(tester, withCourse: false);
      await tester.tap(find.text('Import from a screenshot'));
      await _settle(tester);
      await _typeAnswer(tester, timetableExample);
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text('Add courses'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('This adds the courses to Semester A. Nothing else changes.'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Add courses'));
      await _settle(tester);
      await tester.tap(find.text('Add courses'));
      // A backup snapshot is written first.
      await _settleUntil(
        tester,
        () => find.text('Add courses').evaluate().isEmpty,
      );
      final (semesters, courses) = (await tester.runAsync(
        () async => (
          await db.select(db.semesters).get(),
          await db.select(db.courses).get(),
        ),
      ))!;
      // The semester as it was: its name and dates, not the chatbot's.
      expect(semesters.single.id, 'sem');
      expect(semesters.single.name, 'Semester A');
      expect(courses.single.semesterId, 'sem');
      expect(find.text('No courses yet'), findsNothing);
    });

    testWidgets('the reply is previewed, then adds a new semester', (
      tester,
    ) async {
      final (container, db) = await _start(tester);
      final before = container.read(semesterDataProvider).value!.semester.id;
      final existing = await tester.runAsync(
        () => ScheduleRepository(db).exportRows(includeDeleted: false),
      );
      container.read(routerProvider).push('/timetable-import');
      await _settle(tester);
      await _typeAnswer(tester, 'Here it is:\n```json\n$timetableExample\n```');
      await _settle(tester);
      final page = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Add semester'),
        200,
        scrollable: page,
      );
      expect(find.text('Calculus 1'), findsOneWidget);
      expect(find.text('4 meetings'), findsOneWidget);
      await tester.ensureVisible(find.text('Add semester'));
      await _settle(tester);
      await tester.tap(find.text('Add semester'));
      // A real snapshot is written first.
      for (var i = 0; i < 40; i++) {
        await _settle(tester);
        if (container.read(semesterDataProvider).value?.semester.id != before) {
          break;
        }
      }
      final after = container.read(semesterDataProvider).value!;
      expect(after.semester.name, 'Semester A 2026/27');
      expect(after.semester.id, isNot(before));

      // Everything from before is still there, unchanged.
      final rows = await tester.runAsync(
        () => ScheduleRepository(db).exportRows(includeDeleted: false),
      );
      for (final table in existing!.keys) {
        expect(
          rows![table]!.map(jsonEncode),
          containsAll(existing[table]!.map(jsonEncode)),
        );
      }
    });

    testWidgets('people, attendance, days off and holidays are saved too', (
      tester,
    ) async {
      final (container, db) = await _start(tester);
      final before = container.read(semesterDataProvider).value!.semester.id;
      final json = jsonDecode(timetableExample) as Map<String, dynamic>;
      json['semester']
        ..['start'] = '2027-03-14'
        ..['end'] = '2027-06-25'
        ..['daysOff'] = [
          {'name': 'Student day', 'start': '2027-06-02'},
        ];
      ((json['courses'] as List).first as Map<String, dynamic>)['meetings'] = [
        {'type': 'lecture', 'day': 'sunday', 'start': '10:00', 'end': '12:00'},
      ];
      container.read(routerProvider).push('/timetable-import');
      await _settle(tester);
      await _typeAnswer(tester, jsonEncode(json));
      await _settle(tester);
      for (final target in [
        find.text('Add Jewish and Israeli holidays'),
        find.text('Add semester'),
      ]) {
        await tester.scrollUntilVisible(
          target,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(target);
        await _settle(tester);
        await tester.tap(target);
        await _settle(tester);
      }
      for (var i = 0; i < 40; i++) {
        await _settle(tester);
        if (container.read(semesterDataProvider).value?.semester.id != before) {
          break;
        }
      }
      final data = container.read(semesterDataProvider).value!;
      expect(data.semester.id, isNot(before));
      final course = data.courses.single;
      expect(course.contacts.map((c) => c.name), [
        'Dr. Dana Levi',
        'Noam Katz',
      ]);
      expect(data.requirementsOf(course.id).single.minPercent, 80);
      final off = data.noClassRanges;
      expect(
        off.where((r) => !isGeneratedHoliday(r)).single.label,
        'Student day',
      );
      // Passover, Independence Day…
      expect(off.where(isGeneratedHoliday), isNotEmpty);
    });

    testWidgets('asks for what the chatbot left out before adding', (
      tester,
    ) async {
      final (container, _) = await _start(tester);
      final json = jsonDecode(timetableExample) as Map<String, dynamic>;
      final semester = json['semester'] as Map<String, dynamic>
        ..remove('start')
        ..remove('end');
      final course = (json['courses'] as List).first as Map<String, dynamic>
        ..remove('code');
      ((course['meetings'] as List).first as Map<String, dynamic>).remove(
        'end',
      );
      // Picking today for both dates leaves no room for the one-time class,
      // nor for reception hours that end on a date of their own.
      (course['meetings'] as List)
        ..removeLast()
        ..removeLast();
      container.read(routerProvider).push('/timetable-import');
      await _settle(tester);
      await _typeAnswer(tester, jsonEncode(json));
      await _settle(tester);
      final page = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Add semester'),
        200,
        scrollable: page,
      );
      expect(find.text('A few things are missing'), findsOneWidget);
      expect(find.text('Course numbers (optional)'), findsOneWidget);
      FilledButton add() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Add semester'),
      );
      expect(add().onPressed, isNull);

      Future<void> choose(String label) async {
        final field = find.widgetWithText(InputDecorator, label);
        await tester.ensureVisible(field);
        await _settle(tester);
        await tester.tap(field);
        await _settle(tester);
        await tester.tap(find.text('OK'));
        await _settle(tester);
      }

      await choose('Start date');
      await choose('End date');
      await choose('End');
      expect(semester, isNotEmpty);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Calculus 1'),
        '104031',
      );
      await _settle(tester);
      // What was filled in stays on screen, and Add is ready.
      expect(find.widgetWithText(InputDecorator, 'Start date'), findsOneWidget);
      expect(
        find.text("Fill in what's missing to add the semester."),
        findsNothing,
      );
      expect(add().onPressed, isNotNull);
    });

    testWidgets('says what is wrong and offers no Add button', (tester) async {
      final (container, _) = await _start(tester);
      container.read(routerProvider).push('/timetable-import');
      await _settle(tester);
      await _typeAnswer(tester, '{"format": "other"}');
      await _settle(tester);
      expect(find.textContaining("can't read this answer"), findsOneWidget);
      expect(find.text('Add semester'), findsNothing);
    });

    testWidgets('✕ clears a wrong paste and what it said', (tester) async {
      final (container, _) = await _start(tester);
      container.read(routerProvider).push('/timetable-import');
      await _settle(tester);
      // Nothing to clear yet.
      final next = find.widgetWithText(FilledButton, 'Next');
      for (var i = 0; i < 2; i++) {
        await tester.tap(next);
        await _settle(tester);
      }
      expect(find.byTooltip('Clear'), findsNothing);

      await tester.enterText(find.byType(TextField), '{"format": "other"}');
      await _settle(tester);
      expect(find.textContaining("can't read this answer"), findsOneWidget);
      await tester.tap(find.byTooltip('Clear'));
      await _settle(tester);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.textContaining("can't read this answer"), findsNothing);
      expect(find.byTooltip('Clear'), findsNothing);

      // A good answer still reads after it.
      await tester.enterText(find.byType(TextField), timetableExample);
      await _settle(tester);
      expect(tester.widget<FilledButton>(next).onPressed, isNotNull);
    });
  });

  testWidgets('empty semester shows the add-course call to action', (
    tester,
  ) async {
    await _start(tester, withCourse: false);
    expect(find.text('No courses yet'), findsOneWidget);
    expect(find.byIcon(LecIcons.add), findsWidgets);
  });

  testWidgets('Needs marking by course; Mark all asks first', (tester) async {
    final (_, db) = await _start(tester);
    await tester.runAsync(
      () => ScheduleRepository(db).saveCourse(
        const CourseInfo(id: 'c2', semesterId: 'sem', name: 'Physics'),
        meetings: const [
          MeetingRule(
            id: 'm2',
            courseId: 'c2',
            type: SessionType.lecture,
            kind: MeetingKind.weekly,
            weekday: DateTime.sunday,
            startMin: 600,
            endMin: 720,
          ),
          MeetingRule(
            id: 'm3',
            courseId: 'c2',
            type: SessionType.practice,
            kind: MeetingKind.weekly,
            weekday: DateTime.monday,
            startMin: 600,
            endMin: 720,
          ),
        ],
        requirements: const [],
      ),
    );
    await _settle(tester);
    final chips = find.byKey(const ValueKey('needs-marking-courses'));
    expect(chips, findsOneWidget);
    expect(
      find.descendant(of: chips, matching: find.byType(ChoiceChip)),
      findsNWidgets(3),
    );
    expect(find.text('3 sessions'), findsOneWidget);

    final physics = find.descendant(of: chips, matching: find.text('Physics'));
    // A short name needs no tooltip.
    expect(
      find.ancestor(of: physics, matching: find.byType(Tooltip)),
      findsNothing,
    );
    await tester.tap(physics);
    await _settle(tester);
    expect(find.text('2 sessions'), findsOneWidget);

    await tester.tap(find.text('Mark all attended'));
    await _settle(tester);
    expect(find.text('Mark 2 classes as attended?'), findsOneWidget);
    expect(find.textContaining('Every Physics class'), findsOneWidget);
    await tester.tap(find.text('Mark all attended').last);
    await _settle(tester);

    final rows = await tester.runAsync(
      () => db.select(db.sessionOverrides).get(),
    );
    expect(
      {for (final r in rows!) r.meetingId: r.status},
      {'m2': 'attended', 'm3': 'attended'},
    );
    // Only Calculus is left: no chips for one course.
    expect(chips, findsNothing);
    expect(find.text('1 session'), findsOneWidget);
  });

  testWidgets('tapping "How was class?" opens that class', (tester) async {
    final (container, _) = await _start(tester);
    final controller = NotificationController(
      container,
      service: NotificationService.forTesting(FakeReminderOs()),
    );
    String payload(String kind) => jsonEncode({
      'kind': kind,
      'session': 'm1_20261020',
      'meeting': 'm1',
      'date': '2026-10-20',
      'sig': '',
    });
    NotificationResponse tap(String kind) => NotificationResponse(
      notificationResponseType: NotificationResponseType.selectedNotification,
      payload: payload(kind),
    );

    // Before class: just the day's sessions.
    unawaited(controller.respond(tap('before')));
    await _settle(tester);
    expect(find.byType(SessionSheet), findsNothing);

    unawaited(controller.respond(tap('after')));
    await _settle(tester);
    expect(find.byType(SessionSheet), findsOneWidget);
  });

  testWidgets('Watch later marks nothing and stays on the screen it is on', (
    tester,
  ) async {
    final (container, db) = await _start(tester);
    final controller = NotificationController(
      container,
      service: NotificationService.forTesting(FakeReminderOs()),
    );
    container.read(routerProvider).go('/courses');
    await _settle(tester);
    unawaited(
      controller.respond(
        NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          actionId: 'watch_later',
          payload: jsonEncode({
            'kind': 'after',
            'session': 'm1_20261020',
            'meeting': 'm1',
            'date': '2026-10-20',
            'sig': '',
          }),
        ),
      ),
    );
    await _settle(tester);
    expect(container.read(routerProvider).state.uri.path, '/courses');
    expect(find.byType(SessionSheet), findsNothing);
    final rows = await tester.runAsync(
      () => db.select(db.sessionOverrides).get(),
    );
    expect(rows, isEmpty);
  });

  testWidgets('long course names end with … and the buttons wrap', (
    tester,
  ) async {
    final (_, db) = await _start(tester);
    const long = 'Advanced Computer Architecture and Parallel Systems';
    for (final (i, name) in [long, '$long II'].indexed) {
      await tester.runAsync(
        () => ScheduleRepository(db).saveCourse(
          CourseInfo(id: 'long$i', semesterId: 'sem', name: name),
          meetings: [
            MeetingRule(
              id: 'long-m$i',
              courseId: 'long$i',
              type: SessionType.lecture,
              kind: MeetingKind.weekly,
              weekday: DateTime.sunday,
              startMin: 600 + i * 120,
              endMin: 720 + i * 120,
            ),
          ],
          requirements: const [],
        ),
      );
    }
    await _settle(tester);
    final chips = find.byKey(const ValueKey('needs-marking-courses'));
    final labels = find.descendant(of: chips, matching: find.text(long));
    expect(labels, findsOneWidget);
    // Cut to fit, with the whole name as the tooltip.
    expect(tester.getSize(labels).width, lessThanOrEqualTo(180));
    expect(tester.widget<Text>(labels).overflow, TextOverflow.ellipsis);
    expect(
      find.descendant(
        of: chips,
        matching: find.byWidgetPredicate(
          (w) => w is Tooltip && w.message == long,
        ),
      ),
      findsOneWidget,
    );
    // Everything stays inside the screen: the buttons take more lines.
    final screen = tester.getSize(find.byType(MaterialApp).first);
    final tops = <double>{};
    for (final chip in tester.widgetList<ChoiceChip>(
      find.descendant(of: chips, matching: find.byType(ChoiceChip)),
    )) {
      final rect = tester.getRect(find.byWidget(chip));
      expect(rect.right, lessThanOrEqualTo(screen.width));
      tops.add(rect.top);
    }
    expect(tops.length, greaterThan(1));
  });

  testWidgets('Report a problem says why a report was not sent', (
    tester,
  ) async {
    var status = '{"available":false}';
    var answer = http.Response('{"error":"reports_unavailable"}', 503);
    final dir = Directory.systemTemp.createTempSync('reports');
    addTearDown(() => dir.deleteSync(recursive: true));
    final sender = ReportSender(
      endpoint: Uri.parse('https://sync.test/v1/reports'),
      directory: () async => dir,
      client: () => MockClient(
        (request) async =>
            request.method == 'GET' ? http.Response(status, 200) : answer,
      ),
    );
    final (container, _) = await _start(
      tester,
      overrides: [reportSenderProvider.overrideWithValue(sender)],
    );
    container.read(routerProvider).push('/report');
    await _settle(tester);
    // Said before anything is written.
    expect(find.byKey(const ValueKey('report-off')), findsOneWidget);
    const off = "Reports are switched off right now, so this can't be sent.";
    expect(find.text(off), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Week is empty');
    await _settle(tester);
    Future<void> send() async {
      await tester.tap(find.text('Send'));
      await _settle(tester);
    }

    await send();
    expect(find.text(off), findsNWidgets(2)); // The line and the message.
    expect(find.text('Week is empty'), findsOneWidget); // Still there.

    answer = http.Response('{"error":"rate_limited"}', 429);
    await send();
    expect(
      find.text(
        "That's the most reports for today. Please try again tomorrow.",
      ),
      findsOneWidget,
    );
    expect(find.text('Week is empty'), findsOneWidget);

    answer = http.Response('{"ok":true}', 201);
    await send();
    expect(find.text('Thanks! Your report was sent.'), findsOneWidget);
    expect(find.text('Week is empty'), findsNothing); // The page closed.
  });

  testWidgets('Report a problem warns of nothing while reports are on', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('reports');
    addTearDown(() => dir.deleteSync(recursive: true));
    final sender = ReportSender(
      endpoint: Uri.parse('https://sync.test/v1/reports'),
      directory: () async => dir,
      client: () =>
          MockClient((_) async => http.Response('{"available":true}', 200)),
    );
    final (container, _) = await _start(
      tester,
      overrides: [reportSenderProvider.overrideWithValue(sender)],
    );
    container.read(routerProvider).push('/report');
    await _settle(tester);
    expect(find.byKey(const ValueKey('report-off')), findsNothing);
  });

  testWidgets('deleting a semester names it and its courses', (tester) async {
    final (container, db) = await _start(tester);
    container.read(routerProvider).push('/settings');
    await _settle(tester);
    await tester.tap(find.text('Semester').first);
    await _settle(tester);
    await tester.tap(find.byType(PopupMenuButton<String>).first);
    await _settle(tester);
    await tester.tap(find.text('Delete').last);
    await _settle(tester);
    expect(find.text('Delete “Semester A”?'), findsOneWidget);
    expect(
      find.text(
        'Its course and marked sessions will be removed. '
        'You can undo right after.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    final left = await tester.runAsync(() => db.select(db.semesters).get());
    expect(left!.single.deleted, isFalse);
  });

  testWidgets('tapping the version 7 times opens developer mode', (
    tester,
  ) async {
    final (container, _) = await _start(tester);
    container.read(routerProvider).push('/settings');
    await _settle(tester);
    expect(find.text('Developer'), findsNothing);
    await tester.tap(find.text('About'));
    await _settle(tester);
    await tester.scrollUntilVisible(
      find.text('Version'),
      300,
      scrollable: find.byType(Scrollable).last,
    );

    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('Version'));
      await tester.pump();
    }
    expect(find.text('1 more tap to turn on developer mode'), findsOneWidget);
    await tester.tap(find.text('Version'));
    await _settle(tester);
    expect(find.text('Developer mode is on'), findsOneWidget);
    expect(container.read(sharedPrefsProvider).getBool('dev.mode'), isTrue);

    // Its category joins the list behind this page.
    await tester.pageBack();
    await _settle(tester);
    await tester.tap(find.text('Developer'));
    await _settle(tester);
    await tester.tap(find.text('Developer tools'));
    await _settle(tester);
    expect(find.text('Show a notification now'), findsOneWidget);
    expect(find.text('After-class reminder in 1 minute'), findsOneWidget);
  });

  testWidgets('after a sign-in brings semesters, asks which one to open', (
    tester,
  ) async {
    final (container, _) = await _start(tester);
    container.read(semesterChoiceProvider.notifier).ask();
    await _settle(tester);
    expect(find.text('Which semester?'), findsOneWidget);
    expect(find.text('Semester A'), findsOneWidget);
    expect(find.text('Start a new semester'), findsOneWidget);
    expect(container.read(semesterChoiceProvider), isFalse);

    await tester.tap(find.text('Semester A'));
    await _settle(tester);
    expect(find.text('Which semester?'), findsNothing);
    expect(container.read(activeSemesterChoiceProvider), 'sem');
    expect(find.text('Calculus'), findsWidgets);
  });

  group('Check now', () {
    Future<void> checkNow(WidgetTester tester, {required int offered}) async {
      PackageInfo.setMockInitialValues(
        appName: 'LecCheck',
        packageName: 'com.leccheck.app',
        version: '2.0.0-beta.7',
        buildNumber: '2015',
        buildSignature: '',
      );
      addTearDown(
        () => PackageInfo.setMockInitialValues(
          appName: 'LecCheck',
          packageName: 'com.leccheck.app',
          version: '2.0.0',
          buildNumber: '12',
          buildSignature: '',
        ),
      );
      final manifest = jsonEncode({
        'beta': {
          'version': '2.0.0-beta.$offered',
          'build': offered + 8,
          'notesUrl': 'https://example.com/notes',
        },
      });
      // Signed with a throwaway key standing in for the release workflow's.
      final realKey = updatePublicKey;
      final signature = await tester.runAsync(() async {
        final keys = await Ed25519().newKeyPair();
        updatePublicKey = base64.encode((await keys.extractPublicKey()).bytes);
        return base64.encode(
          (await Ed25519().sign(utf8.encode(manifest), keyPair: keys)).bytes,
        );
      });
      UpdateController.client = () => MockClient(
        (request) async => http.Response(
          request.url.path.endsWith('.sig') ? signature! : manifest,
          200,
        ),
      );
      addTearDown(() {
        UpdateController.client = http.Client.new;
        updatePublicKey = realKey;
      });
      final (container, _) = await _start(tester);
      container.read(routerProvider).push('/settings');
      await _settle(tester);
      await tester.tap(find.text('About'));
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text('Check now'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text('Check now'));
      await tester.pump();
      await tester.tap(find.text('Check now'));
      await tester.pump();
      // Asking GitHub can take a while: the row shows it's working.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await _settle(tester);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    }

    testWidgets('says when LecCheck is up to date', (tester) async {
      await checkNow(tester, offered: 7);
      expect(find.text('LecCheck is up to date'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('a newer release shows here, not only at the top', (
      tester,
    ) async {
      await checkNow(tester, offered: 8);
      expect(find.text('LecCheck 2.0.0-beta.8 is available'), findsWidgets);
      // No hash in this manifest: the browser.
      expect(find.widgetWithText(SnackBarAction, 'Download'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  });
}
