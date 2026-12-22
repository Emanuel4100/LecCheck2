// Measures switching between light and dark: runs LecCheck on sample data,
// flips Settings → Appearance's theme mode a few times on a few screens, and
// prints every frame's build and raster time during each switch. Run by
// scripts/frame_pacing/theme_switch.sh, which builds it into the profile
// bundle (flutter build linux --profile -t test_frame_pacing/theme_flip.dart)
// and runs it in a headless sway.
import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leccheck/app/app.dart';
import 'package:leccheck/app/providers.dart';
import 'package:leccheck/app/router.dart';
import 'package:leccheck/app/theme/app_theme.dart';
import 'package:leccheck/app/theme/colors.dart';
import 'package:leccheck/core/db/app_database.dart';
import 'package:leccheck/core/db/schedule_repository.dart';
import 'package:leccheck/domain/local_date.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _frames = <FrameTiming>[];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SchedulerBinding.instance.addTimingsCallback(_frames.addAll);

  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
  await prefs.setString('appearance.locale', 'en');
  await prefs.setBool('update.check', false);
  final db = AppDatabase(NativeDatabase.memory());
  await _seed(ScheduleRepository(db));

  final container = ProviderContainer(
    overrides: [
      sharedPrefsProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
    ],
  );
  container.read(appearanceProvider.notifier).setMode(ThemeMode.light);
  runApp(
    UncontrolledProviderScope(container: container, child: const LecCheckApp()),
  );
  unawaited(_measure(container));
}

Future<void> _measure(ProviderContainer c) async {
  await _wait(4000);
  _microbenchmarks();
  final view = PlatformDispatcher.instance.views.first;
  _out(
    'display ${view.display.refreshRate.toStringAsFixed(1)} Hz, '
    'window ${view.physicalSize.width.round()}x${view.physicalSize.height.round()} '
    'at ${view.devicePixelRatio}',
  );

  final screens =
      Platform.environment['THEME_FLIP_SCREENS']?.split(',') ??
      ['appearance', '/today', '/week'];
  for (final screen in screens) {
    if (screen == 'appearance') {
      c.read(routerProvider).go('/settings');
      await _wait(1500);
      await _tapText('Appearance');
    } else {
      c.read(routerProvider).go(screen);
    }
    await _wait(1500);
    for (var i = 0; i < 4; i++) {
      final mode = i.isEven ? ThemeMode.dark : ThemeMode.light;
      // Switch 2 splits the time by phase, switch 3 by widget (slower).
      final phases = i == 1, widgets = i == 2;
      _profile(phases || widgets, widgets: widgets);
      _frames.clear();
      c.read(appearanceProvider.notifier).setMode(mode);
      // THEME_FLIP_SHOTS=folder: screenshots during the first switch on
      // each screen (needs grim; the times are approximate).
      final shots = Platform.environment['THEME_FLIP_SHOTS'];
      if (shots != null && i == 0) {
        final name = screen.replaceAll('/', '');
        var at = 0;
        for (final ms in [0, 100, 200, 300, 700]) {
          await _wait(ms - at);
          at = ms;
          await Process.run('grim', [
            '$shots/$name-${ms.toString().padLeft(3, '0')}.png',
          ]);
        }
        await _wait(1500 - at);
      } else {
        await _wait(1500);
      }
      final label =
          '$screen → ${mode.name}'
          '${phases
              ? ' (timing phases)'
              : widgets
              ? ' (timing widgets)'
              : ''}';
      _report(label, view.display.refreshRate);
      if (phases || widgets) _collect(widgets: widgets);
      _profile(false, widgets: false);
    }
    _out('$screen: ${_countElements()} elements');
  }
  await stdout.flush();
  exit(0);
}

void _report(String what, double hz) {
  if (_frames.isEmpty) {
    _out('$what: no frames');
    return;
  }
  final budget = 1000 / hz;
  double ms(Duration d) => d.inMicroseconds / 1000;
  final build = [for (final f in _frames) ms(f.buildDuration)];
  final raster = [for (final f in _frames) ms(f.rasterDuration)];
  final total = [for (final f in _frames) ms(f.totalSpan)];
  final over = [
    for (final f in _frames)
      if (ms(f.buildDuration) > budget || ms(f.rasterDuration) > budget) f,
  ].length;
  final first = _frames.first.timestampInMicroseconds(FramePhase.vsyncStart);
  final last = _frames.last.timestampInMicroseconds(FramePhase.rasterFinish);
  String list(List<double> v) => v.map((x) => x.toStringAsFixed(1)).join(' ');
  _out(
    '$what: ${_frames.length} frames in '
    '${((last - first) / 1000).toStringAsFixed(0)} ms, '
    '$over over the ${budget.toStringAsFixed(1)} ms budget\n'
    '  build  ${list(build)}\n'
    '  raster ${list(raster)}\n'
    '  total  ${list(total)}',
  );
}

void _profile(bool on, {required bool widgets}) {
  debugProfileBuildsEnabled = widgets;
  debugProfileLayoutsEnabled = widgets;
  debugProfilePaintsEnabled = widgets;
  FlutterTimeline.debugCollectionEnabled = on;
}

/// Prints where the switch's time went: each block's own time (without the
/// blocks inside it), summed by name.
void _collect({required bool widgets}) {
  final blocks = FlutterTimeline.debugCollect().timedBlocks.toList()
    ..sort((a, b) {
      final byStart = a.start.compareTo(b.start);
      return byStart != 0 ? byStart : b.end.compareTo(a.end);
    });
  final self = <String, double>{}, count = <String, int>{};
  final stack = <TimedBlock>[];
  for (final b in blocks) {
    while (stack.isNotEmpty && stack.last.end <= b.start) {
      stack.removeLast();
    }
    if (stack.isNotEmpty) {
      self.update(stack.last.name, (v) => v - b.duration);
    }
    self.update(b.name, (v) => v + b.duration, ifAbsent: () => b.duration);
    count.update(b.name, (v) => v + 1, ifAbsent: () => 1);
    stack.add(b);
  }
  final top = self.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final total = self.values.fold(0.0, (a, b) => a + b);
  _out(
    '  ${widgets ? 'own time by widget/render object' : 'time by phase'}'
    ' (all frames, ${(total / 1000).toStringAsFixed(1)} ms):',
  );
  for (final e in top.take(widgets ? 30 : 12)) {
    _out(
      '    ${(e.value / 1000).toStringAsFixed(2).padLeft(7)} ms '
      '${count[e.key].toString().padLeft(6)}× ${e.key}',
    );
  }
}

int _countElements() {
  var n = 0;
  void visit(Element e) {
    n++;
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement!.visitChildren(visit);
  return n;
}

/// What each frame of the switch pays before any widget builds.
void _microbenchmarks() {
  final light = AppTheme.build(
    preset: ThemePreset.ocean,
    brightness: Brightness.light,
  );
  final dark = AppTheme.build(
    preset: ThemePreset.ocean,
    brightness: Brightness.dark,
  );
  double time(int n, void Function(int i) run) {
    for (var i = 0; i < 20; i++) {
      run(i);
    }
    final watch = Stopwatch()..start();
    for (var i = 0; i < n; i++) {
      run(i);
    }
    return watch.elapsedMicroseconds / n / 1000;
  }

  final lerp = time(200, (i) => ThemeData.lerp(light, dark, (i % 10) / 10));
  // Like material_ui's MaterialUiCompatibilityBridge: a whole
  // package:flutter/material ThemeData each time the theme changes.
  final legacyTheme = time(
    200,
    (i) => legacy.ThemeData(
      colorScheme: legacy.ColorScheme.fromSeed(
        seedColor: Color(0xFF000000 + i),
        brightness: i.isEven ? Brightness.light : Brightness.dark,
      ),
    ),
  );
  final legacyFixed = time(
    200,
    (i) => legacy.ThemeData(
      colorScheme: i.isEven
          ? const legacy.ColorScheme.light()
          : const legacy.ColorScheme.dark(),
    ),
  );
  _out(
    'per frame: ThemeData.lerp ${lerp.toStringAsFixed(3)} ms; '
    'legacy ThemeData ${legacyFixed.toStringAsFixed(3)} ms '
    '(with fromSeed ${legacyTheme.toStringAsFixed(3)} ms)',
  );
}

/// Taps the first [Text] showing [text], as a finger would.
Future<void> _tapText(String text) async {
  Element? found;
  void visit(Element e) {
    if (found != null) return;
    final w = e.widget;
    if (w is Text && w.data == text) {
      found = e;
      return;
    }
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement!.visitChildren(visit);
  final box = found?.renderObject as RenderBox?;
  if (box == null) {
    _out('no "$text" to tap');
    return;
  }
  final at = box.localToGlobal(box.size.center(Offset.zero));
  final gestures = GestureBinding.instance;
  gestures.handlePointerEvent(
    PointerDownEvent(position: at, pointer: 77, kind: PointerDeviceKind.touch),
  );
  await _wait(60);
  gestures.handlePointerEvent(
    PointerUpEvent(position: at, pointer: 77, kind: PointerDeviceKind.touch),
  );
}

Future<void> _wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

void _out(String line) => stdout.writeln('theme-flip $line');

Future<void> _seed(ScheduleRepository repo) async {
  final semester = SemesterInfo(
    id: 'sem',
    name: 'Semester A',
    start: LocalDate.parse('2026-10-18'),
    end: LocalDate.parse('2027-02-26'),
  );
  await repo.saveSemester(semester);
  const courses = [
    ('calc', 'Calculus 1', 'ocean', 7, 2),
    ('ds', 'Data Structures', 'grape', 2, 4),
    ('la', 'Linear Algebra', 'mint', 4, 7),
    ('phys', 'Physics 1M', 'sun', 1, 3),
  ];
  for (final (id, name, color, lecture, practice) in courses) {
    await repo.saveCourse(
      CourseInfo(id: id, semesterId: 'sem', name: name, colorKey: color),
      meetings: [
        MeetingRule(
          id: '$id-l',
          courseId: id,
          type: SessionType.lecture,
          kind: MeetingKind.weekly,
          weekday: lecture,
          startMin: 600,
          endMin: 720,
          location: 'Room 1',
        ),
        MeetingRule(
          id: '$id-p',
          courseId: id,
          type: SessionType.practice,
          kind: MeetingKind.weekly,
          weekday: practice,
          startMin: 840,
          endMin: 930,
          location: 'Room 2',
        ),
      ],
      requirements: const [],
    );
  }
}
