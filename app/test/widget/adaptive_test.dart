import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoAlertDialog, CupertinoDatePicker;
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kSecondaryMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:leccheck/features/courses/course_page.dart';
import 'package:leccheck/features/session/session_sheet.dart';
import 'package:leccheck/features/session/session_tile.dart';
import 'package:leccheck/features/today/today_page.dart';
import 'package:leccheck/features/week/mini_calendar.dart';
import 'package:leccheck/features/week/week_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final _now = DateTime(2026, 10, 20, 13, 0); // Tuesday, after the 10:00 lecture

const _desktop = Size(1440, 900);
const _phone = Size(412, 915);

Future<(ProviderContainer, AppDatabase)> _start(
  WidgetTester tester, {
  Size size = _desktop,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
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
      ],
      requirements: const [],
    );
  });

  final container = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      minuteClockProvider.overrideWith((ref) => Stream.value(_now)),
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

Future<String?> _statusOf(WidgetTester tester, AppDatabase db) async {
  final rows = await tester.runAsync(
    () => db.select(db.sessionOverrides).get(),
  );
  return rows!.isEmpty ? null : rows.single.status;
}

Future<void> _rightClick(WidgetTester tester, Finder target) async {
  final gesture = await tester.startGesture(
    tester.getCenter(target),
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryMouseButton,
  );
  await gesture.up();
  await _settle(tester);
}

/// [text] in the open right-click menu.
Finder _inMenu(String text) => find.descendant(
  of: find.byWidgetPredicate((w) => w is PopupMenuItem),
  matching: find.text(text),
);

/// Show in Week's ring around the class of 2026-10-20.
final _ring = find.byWidgetPredicate(
  (w) => w is WeekPulseRing && w.sessionId == 'm1_20261020',
);

Future<void> _ctrl(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await _settle(tester);
}

// Desktop behavior, the same on Linux and Windows.
final _desktopPlatforms = TargetPlatformVariant({
  TargetPlatform.linux,
  TargetPlatform.windows,
});
final _iOS = TargetPlatformVariant.only(TargetPlatform.iOS);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  // ignore: invalid_use_of_visible_for_testing_member
  PackageInfo.setMockInitialValues(
    appName: 'LecCheck',
    packageName: 'com.leccheck.app',
    version: '2.0.0',
    buildNumber: '10',
    buildSignature: '',
  );

  group('desktop', () {
    testWidgets('sidebar with Create, a month to jump to a week; keys switch '
        'tabs and weeks', (tester) async {
      await _start(tester);
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isTrue);
      expect(find.text('LecCheck'), findsOneWidget);

      await tester.tap(find.text('Create'));
      await _settle(tester);
      expect(find.text('Add one-time session'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);

      // Saturday, October 31: week 2. Week opens on it from any tab.
      expect(find.text('October 2026'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(MiniCalendar),
          matching: find.text('31'),
        ),
      );
      await _settle(tester);
      expect(find.text('Week 2'), findsOneWidget);
      await tester.tap(find.byTooltip('Go to today'));
      await _settle(tester);

      await _ctrl(tester, LogicalKeyboardKey.digit2);
      expect(find.text('Week 1'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await _settle(tester);
      expect(find.text('Week 2'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous week'));
      await _settle(tester);
      expect(find.text('Week 1'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.f1);
      await _settle(tester);
      expect(find.text('Keyboard shortcuts'), findsOneWidget);
    }, variant: _desktopPlatforms);

    testWidgets('right-click a session: no statuses, but Show in Week', (
      tester,
    ) async {
      final (container, _) = await _start(tester);
      expect(find.byType(Dismissible), findsNothing);

      final tile = find.descendant(
        of: find.byType(SessionTile),
        matching: find.text('Calculus'),
      );
      await _rightClick(tester, tile.first);
      expect(_inMenu('Go to course'), findsOneWidget);
      expect(_inMenu('Counts toward attendance'), findsOneWidget);
      for (final status in [
        'Attended',
        'Missed',
        'Watched',
        'Read summary',
        'Skipped',
        'Canceled',
        'Clear status',
      ]) {
        expect(_inMenu(status), findsNothing, reason: status);
      }

      // Week at its week, the class in the side panel, a ring around it.
      await tester.tap(_inMenu('Show in Week'));
      await _settle(tester);
      expect(container.read(routerProvider).state.matchedLocation, '/week');
      expect(find.text('Week 1'), findsOneWidget);
      expect(find.text('Details'), findsOneWidget); // the side panel
      expect(_ring, findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(_ring, findsNothing);

      // In Week itself, neither the menu nor the panel offers it.
      expect(find.text('Show in Week'), findsNothing);
      // The tile (the panel's heading comes after it).
      await _rightClick(tester, find.text('Calculus').first);
      expect(_inMenu('Go to course'), findsOneWidget);
      expect(_inMenu('Show in Week'), findsNothing);
    }, variant: _desktopPlatforms);

    testWidgets('number keys mark the open session, but not while typing', (
      tester,
    ) async {
      final (_, db) = await _start(tester);
      await tester.tap(find.text('Calculus').last);
      await _settle(tester);
      expect(find.text('Details'), findsNothing); // dialog, not the panel

      await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
      await _settle(tester);
      expect(await _statusOf(tester, db), 'attended');

      await tester.tap(find.byType(TextField).first);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await _settle(tester);
      expect(await _statusOf(tester, db), 'attended');
    }, variant: _desktopPlatforms);

    testWidgets('Courses side by side; Settings in two panes', (tester) async {
      final (container, _) = await _start(tester);
      container.read(routerProvider).go('/courses');
      await _settle(tester);
      // The list and, beside it, the selected course.
      expect(find.byType(CourseDetailView), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(CourseDetailView),
          matching: find.text('Weekly schedule'),
        ),
        findsOneWidget,
      );

      container.read(routerProvider).push('/settings');
      await _settle(tester);
      await tester.tap(find.text('This device'));
      await _settle(tester);
      expect(find.text('Keyboard shortcuts'), findsOneWidget);
    }, variant: _desktopPlatforms);
  });

  group('iPhone', () {
    testWidgets('native switches, dialogs and date picker', (tester) async {
      final (container, _) = await _start(tester, size: _phone);
      final router = container.read(routerProvider);

      // material_ui draws adaptive switches in the iOS style itself (no
      // CupertinoSwitch widget); the iPhone golden shows them.
      router.push('/settings');
      await _settle(tester);
      expect(find.text('Wallpaper'), findsNothing);
      router.pop();
      await _settle(tester);

      router.push('/semester?id=sem');
      await _settle(tester);
      await tester.tap(
        find.ancestor(
          of: find.text('Start date'),
          matching: find.byType(InkWell),
        ),
      );
      await _settle(tester);
      expect(find.byType(CupertinoDatePicker), findsOneWidget);
      await tester.tap(find.text('Done'));
      await _settle(tester);
      router.pop();
      await _settle(tester);

      router.push('/course-editor');
      await _settle(tester);
      await tester.enterText(find.byType(TextField).first, 'Draft');
      await tester.pump();
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).last,
      );
      await navigator.maybePop();
      await _settle(tester);
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await _settle(tester);
      expect(find.text('New course'), findsOneWidget);
    }, variant: _iOS);
  });

  testWidgets('phone: swipe still marks', (tester) async {
    final (_, db) = await _start(tester, size: _phone);
    await tester.drag(find.byType(Dismissible).first, const Offset(300, 0));
    await _settle(tester);
    expect(await _statusOf(tester, db), 'attended');
  });

  group('Show in Week on a phone', () {
    testWidgets("from a class's details: its week, a ring, then gone", (
      tester,
    ) async {
      final (container, _) = await _start(tester, size: _phone);
      // Lecture #3, two weeks on.
      unawaited(
        showSessionSheet(tester.element(find.byType(TodayPage)), 'm1_20261103'),
      );
      await _settle(tester);
      await tester.tap(find.text('Show in Week'));
      await _settle(tester);
      expect(find.byType(SessionSheet), findsNothing);
      expect(container.read(routerProvider).state.matchedLocation, '/week');
      expect(find.text('Week 3'), findsOneWidget);
      final ring = find.byWidgetPredicate(
        (w) => w is WeekPulseRing && w.sessionId == 'm1_20261103',
      );
      expect(ring, findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(ring, findsNothing);
    });

    testWidgets("a class's details opened in Week don't offer it", (
      tester,
    ) async {
      final (container, _) = await _start(tester, size: _phone);
      container.read(routerProvider).go('/week');
      await _settle(tester);
      await tester.tap(find.text('Calc.')); // the tile's short name
      await _settle(tester);
      expect(find.byType(SessionSheet), findsOneWidget);
      expect(find.text('Show in Week'), findsNothing);
    });
  });
}
