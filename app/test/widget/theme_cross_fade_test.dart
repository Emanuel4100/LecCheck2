// Switching between light and dark (or another color theme) builds the new
// look once and fades a picture of the old one out (ThemeCrossFade), since
// MaterialApp's own theme animation rebuilt the whole app on every frame.
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/app/theme/colors.dart';
import 'package:leccheck/app/theme/theme_cross_fade.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The app on a phone, on Settings → Appearance, in light.
Future<ProviderContainer> _appearance(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 915);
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
  await tester.runAsync(
    () => ScheduleRepository(db).saveSemester(
      SemesterInfo(
        id: 'sem',
        name: 'Semester A',
        start: LocalDate.parse('2026-10-18'),
        end: LocalDate.parse('2027-01-22'),
      ),
    ),
  );
  final container = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      minuteClockProvider.overrideWith(
        (ref) => Stream.value(DateTime(2026, 10, 20, 13)),
      ),
    ],
  );
  addTearDown(container.dispose);
  container.read(appearanceProvider.notifier).setMode(ThemeMode.light);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const LecCheckApp()),
  );
  await _settle(tester);
  container.read(routerProvider).push('/settings');
  await _settle(tester);
  await tester.tap(find.text('Appearance'));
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

/// The picture of the old look, while it fades.
final _picture = find.descendant(
  of: find.byType(ThemeCrossFade),
  matching: find.byType(RawImage),
);

double _opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find.ancestor(of: _picture, matching: find.byType(FadeTransition)),
    )
    .opacity
    .value;

/// The Appearance page (on a phone, a page of its own over Settings).
final _page = find.byType(Scaffold).last;

Brightness _brightness(WidgetTester tester) =>
    Theme.of(tester.element(_page)).brightness;

void main() {
  testWidgets('a switch is built at once, and the old look fades out', (
    tester,
  ) async {
    final container = await _appearance(tester);
    final page = tester.element(_page);
    expect(_picture, findsNothing);

    await tester.tap(find.text('Dark'));
    await tester.pump();
    // No theme animation: the page is dark under the picture already.
    expect(_brightness(tester), Brightness.dark);
    expect(_picture, findsOneWidget);
    expect(_opacity(tester), 1);

    await tester.pump(const Duration(milliseconds: 200));
    expect(_opacity(tester), inExclusiveRange(0, 1));
    // Taps reach the app through the picture: back to light mid-fade, from
    // a new picture of what was on screen.
    await tester.tap(find.text('Light'));
    await tester.pump();
    expect(container.read(appearanceProvider).mode, ThemeMode.light);
    expect(_brightness(tester), Brightness.light);
    expect(_picture, findsOneWidget);
    expect(_opacity(tester), 1);

    await tester.pump(const Duration(milliseconds: 450));
    expect(_picture, findsNothing);
    // The app below wasn't built again from scratch.
    expect(tester.element(_page), same(page));
    await _settle(tester);
  });

  testWidgets('another color theme fades too; a language change does not', (
    tester,
  ) async {
    final container = await _appearance(tester);
    container.read(appearanceProvider.notifier).setPreset(ThemePreset.lagoon);
    await tester.pump();
    expect(_picture, findsOneWidget);
    await _settle(tester);
    expect(_picture, findsNothing);

    container.read(appearanceProvider.notifier).setLocale('he');
    await tester.pump();
    expect(_picture, findsNothing);
    await _settle(tester);
  });

  testWidgets('with reduced motion the colors change at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _appearance(tester);
    await tester.tap(find.text('Dark'));
    await tester.pump();
    expect(_brightness(tester), Brightness.dark);
    expect(_picture, findsNothing);
    await _settle(tester);
  });
}
