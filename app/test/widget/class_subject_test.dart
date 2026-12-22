// A subject for each class (docs/future/class-subject/PLAN.md): typed in the
// class's sheet, shown on Home's card and the class cards, found by search.
import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:leccheck/features/session/session_sheet.dart';
import 'package:leccheck/features/session/session_tile.dart';
import 'package:leccheck/features/today/today_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Home on a phone at Tuesday 2026-10-27 08:00, with "Calculus": lectures
/// Tuesdays 10:00–12:00 and practices Tuesdays 14:00–16:00, from Sunday
/// 2026-10-18. [subjects]: (meeting, date, subject) set before the start.
Future<(ProviderContainer, ScheduleRepository)> _start(
  WidgetTester tester, {
  List<(String, String, String)> subjects = const [],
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
    for (final (meeting, date, subject) in subjects) {
      // Through a record, as the sheet writes it.
      await repo.setStatusFor(
        meetingId: meeting,
        originalDate: LocalDate.parse(date),
        status: null,
      );
      await db.customStatement(
        "UPDATE session_overrides SET subject = ? WHERE id = ?",
        [subject, sessionId(meeting, LocalDate.parse(date))],
      );
    }
  });

  final container = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      minuteClockProvider.overrideWith(
        (ref) => Stream.value(DateTime(2026, 10, 27, 8)),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const LecCheckApp()),
  );
  await _settle(tester);
  return (container, repo);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 300));
  }
}

String _id(String meeting, String date) =>
    sessionId(meeting, LocalDate.parse(date));

Finder _tile(String id) =>
    find.byWidgetPredicate((w) => w is SessionTile && w.sessionId == id);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  PackageInfo.setMockInitialValues(
    appName: 'LecCheck',
    packageName: 'com.leccheck.app',
    version: '2.0.0',
    buildNumber: '17',
    buildSignature: '',
  );

  testWidgets('typed in the sheet, saved trimmed once typing stops', (
    tester,
  ) async {
    final (c, _) = await _start(tester);
    final lecture = _id('m1', '2026-10-27');
    unawaited(
      showSessionSheet(tester.element(find.byType(TodayPage)), lecture),
    );
    await _settle(tester);

    final field = find.widgetWithText(TextField, 'Subject');
    expect(field, findsOneWidget);
    await tester.enterText(field, '  Chapter 3 ');
    await _settle(tester);
    expect(c.read(sessionProvider(lecture))?.subject, 'Chapter 3');
  });

  testWidgets('closing the sheet right after typing keeps the subject', (
    tester,
  ) async {
    final (c, _) = await _start(tester);
    final lecture = _id('m1', '2026-10-27');
    unawaited(
      showSessionSheet(tester.element(find.byType(TodayPage)), lecture),
    );
    await _settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Subject'), 'Limits');
    // Closed before the 0.6 s wait is over.
    Navigator.of(tester.element(find.text('Subject'))).pop();
    await _settle(tester);
    expect(c.read(sessionProvider(lecture))?.subject, 'Limits');
  });

  testWidgets("on Home's card and on a class card", (tester) async {
    await _start(
      tester,
      subjects: [
        ('m1', '2026-10-27', 'Chapter 3'),
        ('m2', '2026-10-27', 'Exercise 3'),
      ],
    );
    // Lecture #2 is in the big card, practice #2 in today's list.
    expect(find.text('Chapter 3'), findsOneWidget);
    final practice = _tile(_id('m2', '2026-10-27'));
    await tester.scrollUntilVisible(
      practice,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(of: practice, matching: find.text('Exercise 3')),
      findsOneWidget,
    );
  });

  testWidgets('All sessions finds a class by its subject', (tester) async {
    final (c, _) = await _start(
      tester,
      subjects: [
        ('m1', '2026-10-20', 'Limits'),
        ('m2', '2026-10-20', 'Derivatives'),
      ],
    );
    c.read(routerProvider).go('/today/sessions');
    await _settle(tester);
    expect(_tile(_id('m2', '2026-10-20')), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'limit');
    await _settle(tester);
    expect(_tile(_id('m1', '2026-10-20')), findsOneWidget);
    expect(_tile(_id('m2', '2026-10-20')), findsNothing);
  });
}
