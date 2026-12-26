import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/app/theme/colors.dart';
import 'package:leccheck/app/theme/looks.dart';
import 'package:leccheck/app/week_direction.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

Future<SharedPreferencesWithCache> _prefs() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
  await prefs.setString('appearance.locale', 'en');
  return prefs;
}

/// The app on a phone, on Settings → Appearance.
Future<ProviderContainer> _appearance(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final prefs = await _prefs();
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

Future<void> _openCustom(WidgetTester tester) async {
  final tile = find.byKey(const ValueKey('preset-custom'));
  await tester.tap(tile);
  await _settle(tester);
  expect(find.text('Your color'), findsOneWidget);
}

/// The app's primary color, as the Appearance page has it.
Color _primary(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).last)).colorScheme.primary;

void main() {
  testWidgets('Week direction is a menu, kept on this device', (tester) async {
    final container = await _appearance(tester);
    final menu = find.byKey(const ValueKey('week-direction'));
    await tester.scrollUntilVisible(
      menu,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Week direction'), findsOneWidget);
    expect(find.text('Automatic (follows the language)'), findsOneWidget);
    await tester.tap(menu);
    await _settle(tester);
    expect(find.text('Left to right'), findsWidgets);
    await tester.tap(find.text('Right to left').last);
    await _settle(tester);
    expect(container.read(weekDirectionProvider), WeekDirection.rtl);
    final prefs = container.read(sharedPrefsProvider);
    expect(prefs.getString('week.direction'), 'rtl');

    // Automatic leaves nothing behind.
    await tester.tap(menu);
    await _settle(tester);
    await tester.tap(find.text('Automatic (follows the language)').last);
    await _settle(tester);
    expect(container.read(weekDirectionProvider), WeekDirection.auto);
    expect(prefs.getString('week.direction'), isNull);
  });

  testWidgets('every theme is in view; a tap picks it', (tester) async {
    final container = await _appearance(tester);
    for (final name in [
      'Wallpaper',
      'Paper',
      'Lagoon',
      'Forest',
      'Blossom',
      'Grape',
      'Custom',
    ]) {
      final tile = tester.getRect(find.text(name));
      expect(tile.left, greaterThanOrEqualTo(0), reason: name);
      expect(tile.right, lessThanOrEqualTo(412), reason: name);
    }
    await tester.tap(find.byKey(const ValueKey('preset-lagoon')));
    await _settle(tester);
    expect(container.read(appearanceProvider).preset, ThemePreset.lagoon);
    expect(_primary(tester), ThemeLook.lagoon.light.accent);
  });

  testWidgets('Custom: Save picks the color, Cancel changes nothing', (
    tester,
  ) async {
    final container = await _appearance(tester);
    final paper = _primary(tester);

    await _openCustom(tester);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(container.read(appearanceProvider).preset, ThemePreset.paper);
    expect(container.read(appearanceProvider).customSeed, isNull);

    await _openCustom(tester);
    // The first color is blue; the slider's start is red.
    await tester.drag(find.byType(Slider), const Offset(-400, 0));
    await _settle(tester);
    await tester.tap(find.text('Save'));
    await _settle(tester);

    final appearance = container.read(appearanceProvider);
    expect(appearance.preset, ThemePreset.custom);
    expect(appearance.customSeed, isNotNull);
    expect(_primary(tester), isNot(paper));
  });

  test('the custom color and preset are saved', () async {
    final prefs = await _prefs();
    final first = ProviderContainer(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    );
    first.read(appearanceProvider.notifier).setCustom(const Color(0xFF33AA55));
    // Another preset keeps the custom color for later.
    first.read(appearanceProvider.notifier).setPreset(ThemePreset.lagoon);
    first.dispose();

    final again = ProviderContainer(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(again.dispose);
    final appearance = again.read(appearanceProvider);
    expect(appearance.preset, ThemePreset.lagoon);
    expect(appearance.customSeed, 0xFF33AA55);
  });

  Future<(AppearanceSettings, SharedPreferencesWithCache)> savedAs(
    String name, {
    int? customSeed,
  }) async {
    final prefs = await _prefs();
    await prefs.setString('appearance.preset', name);
    if (customSeed != null) {
      await prefs.setInt('appearance.customSeed', customSeed);
    }
    final c = ProviderContainer(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
    );
    addTearDown(c.dispose);
    return (c.read(appearanceProvider), prefs);
  }

  test('themes until 2.5.0-beta became the closest look', () async {
    for (final (old, now) in [
      ('ocean', ThemePreset.paper),
      ('indigo', ThemePreset.paper),
      ('mono', ThemePreset.paper),
      ('teal', ThemePreset.lagoon),
      ('forest', ThemePreset.forest),
      ('rose', ThemePreset.blossom),
      ('grape', ThemePreset.grape),
      ('wallpaper', ThemePreset.wallpaper),
      ('custom', ThemePreset.custom),
    ]) {
      final (appearance, _) = await savedAs(old, customSeed: 0xFF33AA55);
      expect(appearance.preset, now, reason: old);
      expect(appearance.customSeed, 0xFF33AA55, reason: old);
    }
  });

  test('Amber and Sunset became Custom with their color, saved', () async {
    for (final (old, color) in [
      ('amber', 0xFFE2A013),
      ('sunset', 0xFFF0623A),
    ]) {
      final (appearance, prefs) = await savedAs(old);
      expect(appearance.preset, ThemePreset.custom);
      expect(appearance.customSeed, color);
      expect(prefs.getString('appearance.preset'), 'custom');
      expect(prefs.getInt('appearance.customSeed'), color);
    }
  });
}
