import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:leccheck/app/theme/app_theme.dart';
import 'package:leccheck/app/theme/colors.dart';
import 'package:leccheck/domain/schedule_types.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

double _distance(Color a, Color b) =>
    sqrt(pow(a.r - b.r, 2) + pow(a.g - b.g, 2) + pow(a.b - b.b, 2));

/// Every text, icon and stripe of [s] stands out from what it's on.
void _checkReadable(ColorScheme s, String theme) {
  void check(String what, Color text, Color on, [double least = 4.5]) => expect(
    _contrast(text, on),
    greaterThanOrEqualTo(least),
    reason: '$theme: $what',
  );
  final backgrounds = {
    'page': s.surface,
    'card': s.surfaceContainerLow,
    'bar': s.surfaceContainer,
    'dialog': s.surfaceContainerHigh,
    'field': s.surfaceContainerHighest,
  };
  for (final MapEntry(key: name, value: on) in backgrounds.entries) {
    check('text on $name', s.onSurface, on);
    check('second text on $name', s.onSurfaceVariant, on);
    check('accent on $name', s.primary, on);
    check('error on $name', s.error, on);
  }
  check('on accent', s.onPrimary, s.primary);
  check('chosen', s.onSecondaryContainer, s.secondaryContainer);
  check('primary container', s.onPrimaryContainer, s.primaryContainer);
  check('snackbar', s.onInverseSurface, s.inverseSurface);
  check('snackbar button', s.inversePrimary, s.inverseSurface);

  final status = StatusColors.build(s);
  for (final a in AttendanceStatus.values) {
    check('$a icon', status[a].accent, s.surfaceContainerLow, 3);
    check('$a text', status[a].onContainer, status[a].container);
  }
  final courses = CourseColors.build(s.brightness);
  for (final key in courses.keys) {
    final tone = courses.tone(key);
    check('$key stripe', tone.accent, s.surfaceContainerLow, 3);
    check('$key text', tone.onContainer, tone.container);
  }
}

void main() {
  final looks = [
    for (final p in ThemePreset.values)
      if (p.look != null && p != ThemePreset.wallpaper) p,
  ];
  const modes = [
    ('light', Brightness.light, false),
    ('dark', Brightness.dark, false),
    ('pure black', Brightness.dark, true),
  ];

  for (final preset in looks) {
    for (final (mode, brightness, black) in modes) {
      test('${preset.name}, $mode: everything can be read', () {
        _checkReadable(
          AppTheme.scheme(
            preset: preset,
            brightness: brightness,
            pureBlack: black,
          ),
          preset.name,
        );
      });
    }
  }

  for (final (mode, brightness, black) in modes) {
    test('any custom color or system accent, $mode: everything can be '
        'read', () {
      final seeds = [
        for (var hue = 0; hue < 360; hue += 15)
          for (final (saturation, value) in [
            (1.0, 1.0),
            (0.6, 0.5),
            (0.2, 0.9),
          ])
            HSVColor.fromAHSV(1, hue.toDouble(), saturation, value).toColor(),
        Colors.black,
        Colors.white,
        Colors.grey,
      ];
      for (final seed in seeds) {
        final custom = AppTheme.scheme(
          preset: ThemePreset.custom,
          brightness: brightness,
          customSeed: seed,
          pureBlack: black,
        );
        _checkReadable(custom, '$seed');
        // The system's accent is treated the same.
        expect(
          AppTheme.scheme(
            preset: ThemePreset.wallpaper,
            brightness: brightness,
            wallpaperScheme: const ColorScheme.light().copyWith(primary: seed),
            pureBlack: black,
          ),
          custom,
        );
      }
    });
  }

  test('a custom color tints the page and cards; gray stays gray', () {
    double tint(Color c) => max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
    for (final (mode, brightness, black) in modes) {
      ColorScheme custom(Color seed) => AppTheme.scheme(
        preset: ThemePreset.custom,
        brightness: brightness,
        customSeed: seed,
        pureBlack: black,
      );
      final orange = custom(const Color(0xFFF0623A));
      expect(
        tint(orange.surfaceContainerLow),
        greaterThan(0.015),
        reason: mode,
      );
      if (black) {
        expect(orange.surface, Colors.black);
      } else {
        expect(tint(orange.surface), greaterThan(0.05), reason: mode);
      }
      final gray = custom(Colors.grey);
      expect(tint(gray.surface), lessThan(0.02), reason: mode);
      expect(tint(gray.surfaceContainerLow), lessThan(0.02), reason: mode);
    }
  });

  test('course and status colors are the same in every theme', () {
    for (final (mode, brightness, black) in modes) {
      final themes = [
        for (final p in ThemePreset.values)
          AppTheme.build(preset: p, brightness: brightness, pureBlack: black),
      ];
      final courses = themes.first.extension<CourseColors>()!;
      final status = themes.first.extension<StatusColors>()!;
      for (final t in themes) {
        for (final key in courses.keys) {
          expect(
            t.extension<CourseColors>()!.tone(key).container,
            courses.tone(key).container,
            reason: '$key, $mode',
          );
        }
        for (final s in AttendanceStatus.values) {
          if (s == AttendanceStatus.pending) continue; // the theme's accent
          expect(
            t.extension<StatusColors>()![s].accent,
            status[s].accent,
            reason: '$s, $mode',
          );
        }
      }
    }
  });

  test('no two looks share a page and card, in any mode', () {
    for (final (mode, brightness, black) in modes) {
      final cards = {
        for (final p in looks)
          p.name: AppTheme.scheme(
            preset: p,
            brightness: brightness,
            pureBlack: black,
          ).surfaceContainerLow,
      };
      for (final a in cards.keys) {
        for (final b in cards.keys) {
          if (a == b) continue;
          expect(
            _distance(cards[a]!, cards[b]!),
            greaterThan(0.02),
            reason: '$a and $b, $mode',
          );
        }
      }
    }
  });
}
