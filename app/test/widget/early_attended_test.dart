// Marking Attended on a class that hasn't started asks first
// (docs/future/early-mark-warning/PLAN.md); every other mark, a class that
// has started, and taking a mark away don't.
import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:leccheck/features/session/session_sheet.dart';
import 'package:leccheck/features/session/session_tile.dart';
import 'package:leccheck/features/session/status_buttons.dart';
import 'package:leccheck/features/today/today_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Home on a phone at [now], with "Calculus": lectures Tuesdays 10:00–12:00
/// and practices Tuesdays 14:00–16:00, from Sunday 2026-10-18.
Future<ProviderContainer> _start(
  WidgetTester tester, {
  required DateTime now,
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
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final repo = ScheduleRepository(db);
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
        MeetingRule(
          id: 'm2',
          courseId: 'c1',
          type: SessionType.practice,
          kind: MeetingKind.weekly,
          weekday: DateTime.tuesday,
          startMin: 840,
          endMin: 960,
        ),
      ],
      requirements: const [],
    );
  });

  final container = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      minuteClockProvider.overrideWith((ref) => Stream.value(now)),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const LecCheckApp()),
  );
  await _settle(tester);
  return container;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

/// The id of [meeting]'s class on [date].
String _id(ProviderContainer c, String meeting, String date) => c
    .read(occurrenceIndexProvider)
    .all
    .firstWhere(
      (o) => o.meetingId == meeting && o.date == LocalDate.parse(date),
    )
    .id;

AttendanceStatus? _status(ProviderContainer c, String id) =>
    c.read(sessionProvider(id))?.explicitStatus;

Future<void> _openSheet(WidgetTester tester, String id) async {
  unawaited(showSessionSheet(tester.element(find.byType(TodayPage)), id));
  await _settle(tester);
}

/// Taps [label] among the sheet's status buttons.
Future<void> _tapStatus(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(StatusButtonGroup),
      matching: find.text(label),
    ),
  );
  await _settle(tester);
}

const _title = "This class hasn't started yet";

// English times are 12-hour, with a narrow no-break space before AM.

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  PackageInfo.setMockInitialValues(
    appName: 'LecCheck',
    packageName: 'com.leccheck.app',
    version: '2.0.0',
    buildNumber: '17',
    buildSignature: '',
  );

  testWidgets('Attended before the class starts asks; Cancel keeps it', (
    tester,
  ) async {
    // Tuesday 08:00: lecture #2 starts at 10:00.
    final c = await _start(tester, now: DateTime(2026, 10, 27, 8));
    final lecture = _id(c, 'm1', '2026-10-27');
    await _openSheet(tester, lecture);

    await _tapStatus(tester, 'Attended');
    expect(find.text(_title), findsOneWidget);
    expect(
      find.text(
        'It starts today at 10:00\u202fAM. Mark it as attended anyway?',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(find.text(_title), findsNothing);
    expect(_status(c, lecture), isNull);

    await _tapStatus(tester, 'Attended');
    await tester.tap(find.text('Mark attended'));
    await _settle(tester);
    expect(_status(c, lecture), AttendanceStatus.attended);

    // Taking the mark away doesn't ask.
    await _tapStatus(tester, 'Attended');
    expect(find.text(_title), findsNothing);
    expect(_status(c, lecture), isNull);
  });

  testWidgets('other marks on a class that has not started do not ask', (
    tester,
  ) async {
    final c = await _start(tester, now: DateTime(2026, 10, 27, 8));
    final lecture = _id(c, 'm1', '2026-10-27');
    await _openSheet(tester, lecture);
    for (final (label, status) in [
      ('Skipped', AttendanceStatus.skipped),
      ('Missed', AttendanceStatus.missed),
      ('Canceled', AttendanceStatus.canceled),
    ]) {
      await _tapStatus(tester, label);
      expect(find.text(_title), findsNothing);
      expect(_status(c, lecture), status);
    }
  });

  testWidgets('a class that has started is marked without asking', (
    tester,
  ) async {
    // During lecture #2.
    final c = await _start(tester, now: DateTime(2026, 10, 27, 10, 30));
    final lecture = _id(c, 'm1', '2026-10-27');
    await _openSheet(tester, lecture);
    await _tapStatus(tester, 'Attended');
    expect(find.text(_title), findsNothing);
    expect(_status(c, lecture), AttendanceStatus.attended);
  });

  testWidgets('the question says when the class starts', (tester) async {
    // Monday evening: lecture #2 is tomorrow, lecture #3 next week.
    final c = await _start(tester, now: DateTime(2026, 10, 26, 20));
    await _openSheet(tester, _id(c, 'm1', '2026-10-27'));
    await _tapStatus(tester, 'Attended');
    expect(
      find.text(
        'It starts tomorrow at 10:00\u202fAM. Mark it as attended anyway?',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    Navigator.of(tester.element(find.byType(StatusButtonGroup))).pop();
    await _settle(tester);

    await _openSheet(tester, _id(c, 'm1', '2026-11-03'));
    await _tapStatus(tester, 'Attended');
    expect(
      find.text(
        'It starts on Tue, Nov 3 at 10:00\u202fAM. Mark it as attended anyway?',
      ),
      findsOneWidget,
    );
  });

  testWidgets('swiping a later class to attended asks; Cancel puts it back', (
    tester,
  ) async {
    // Tuesday 08:00: practice #2 (14:00) is in today's list.
    final c = await _start(tester, now: DateTime(2026, 10, 27, 8));
    final practice = _id(c, 'm2', '2026-10-27');
    final tile = find.byWidgetPredicate(
      (w) => w is SessionTile && w.sessionId == practice,
    );
    await tester.scrollUntilVisible(
      tile,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(tile, const Offset(300, 0));
    await _settle(tester);
    expect(find.text(_title), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(_status(c, practice), isNull);
    expect(tile, findsOneWidget);

    await tester.drag(tile, const Offset(300, 0));
    await _settle(tester);
    await tester.tap(find.text('Mark attended'));
    await _settle(tester);
    expect(_status(c, practice), AttendanceStatus.attended);
  });
}
