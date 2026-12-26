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
        final s = AppTheme.scheme(
          preset: preset,
          brightness: brightness,
          pureBlack: black,
        );
        void check(String what, Color text, Color on, [double least = 4.5]) =>
            expect(
              _contrast(text, on),
              greaterThanOrEqualTo(least),
              reason: what,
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
        final courses = CourseColors.build(brightness);
        for (final key in courses.keys) {
          final tone = courses.tone(key);
          check('$key stripe', tone.accent, s.surfaceContainerLow, 3);
          check('$key text', tone.onContainer, tone.container);
        }
      });
    }
  }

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
