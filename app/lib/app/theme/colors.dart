import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/schedule_types.dart';
import 'looks.dart';

/// The themes, in the picker's order (saved by name, so the order can
/// change). [wallpaper] uses Material You colors where the platform provides
/// them and falls back to [paper]; [custom] is built from the color the user
/// picked (`AppearanceSettings.customSeed`), [defaultSeed] until then.
enum ThemePreset {
  wallpaper(ThemeLook.paper),
  paper(ThemeLook.paper),
  lagoon(ThemeLook.lagoon),
  forest(ThemeLook.forest),
  blossom(ThemeLook.blossom),
  grape(ThemeLook.grape),
  custom(null);

  const ThemePreset(this.look);

  /// Null: made from the user's color.
  final ThemeLook? look;

  static const defaultSeed = Color(0xFF2A7BCC);

  /// The themes until 2.5.0-beta, by saved name, and the look each became.
  static const _before = {
    'ocean': paper,
    'indigo': paper,
    'mono': paper,
    'teal': lagoon,
    'rose': blossom,
  };

  /// The themes until 2.5.0-beta with no look close to them: they became
  /// [custom] with the color they had.
  static const customBefore = {'amber': 0xFFE2A013, 'sunset': 0xFFF0623A};

  static ThemePreset fromName(String? name) =>
      ThemePreset.values.asNameMap()[name] ??
      _before[name] ??
      (customBefore.containsKey(name) ? custom : paper);
}

/// Accent / container / on-container triple for one semantic color.
@immutable
class ToneSet {
  const ToneSet(this.accent, this.container, this.onContainer);
  final Color accent;
  final Color container;
  final Color onContainer;

  static ToneSet lerp(ToneSet a, ToneSet b, double t) => ToneSet(
    Color.lerp(a.accent, b.accent, t)!,
    Color.lerp(a.container, b.container, t)!,
    Color.lerp(a.onContainer, b.onContainer, t)!,
  );
}

/// Course and status colors are the same in every theme, so a course is known
/// by its color: harmonized with this blue (Ocean's, the default theme until
/// 2.5.0-beta), not with the theme's accent, which turned greens olive and
/// yellows orange.
int _reference(Brightness brightness) =>
    brightness == Brightness.dark ? 0xFFA3C9FE : 0xFF3A608F;

ToneSet _toneSet(int argb, Brightness brightness) {
  final harmonized = Blend.harmonize(argb, _reference(brightness));
  final hct = Hct.fromInt(harmonized);
  final dark = brightness == Brightness.dark;
  Color tone(double chroma, double t) =>
      Color(Hct.from(hct.hue, chroma, t).toInt());
  final chroma = hct.chroma.clamp(16.0, 56.0);
  return dark
      ? ToneSet(tone(chroma, 78), tone(chroma * 0.6, 30), tone(16, 92))
      : ToneSet(tone(chroma, 42), tone(chroma * 0.5, 90), tone(chroma, 18));
}

/// One status color set used everywhere: cards, grid, charts, widget
/// (v1 used different colors for the same status on each screen).
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors(this._tones);

  factory StatusColors.build(ColorScheme scheme) {
    ToneSet t(int argb) => _toneSet(argb, scheme.brightness);
    return StatusColors({
      AttendanceStatus.attended: t(0xFF2E9D4F),
      AttendanceStatus.watched: t(0xFF1E88B8),
      AttendanceStatus.summary: t(0xFFB4457E),
      AttendanceStatus.missed: t(0xFFD3363A),
      AttendanceStatus.skipped: t(0xFFC98A12),
      AttendanceStatus.canceled: t(0xFF7E6BB0),
      AttendanceStatus.pending: ToneSet(
        scheme.primary,
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
    });
  }

  final Map<AttendanceStatus, ToneSet> _tones;

  ToneSet operator [](AttendanceStatus status) => _tones[status]!;

  static StatusColors of(BuildContext context) =>
      Theme.of(context).extension<StatusColors>()!;

  @override
  StatusColors copyWith() => this;

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors({
      for (final s in AttendanceStatus.values)
        s: ToneSet.lerp(this[s], other[s], t),
    });
  }
}

/// Curated course colors, keyed by stable names stored in the database.
const coursePaletteSeeds = <String, int>{
  'ocean': 0xFF2A7BCC,
  'sky': 0xFF1FA2DB,
  'teal': 0xFF0F9E8E,
  'mint': 0xFF35A86A,
  'lime': 0xFF84A824,
  'sun': 0xFFE2A013,
  'orange': 0xFFEE7B25,
  'coral': 0xFFE85A4A,
  'rose': 0xFFD9467A,
  'berry': 0xFFB23A9E,
  'grape': 0xFF7B52D3,
  'indigo': 0xFF4858D6,
  'steel': 0xFF3D7E9A,
  'olive': 0xFF6F7C35,
  'cocoa': 0xFF8B5A43,
  'slate': 0xFF5C6B7A,
};

@immutable
class CourseColors extends ThemeExtension<CourseColors> {
  const CourseColors(this._tones);

  /// Light's or dark's colors, the same in every theme (made once each).
  factory CourseColors.build(Brightness brightness) =>
      brightness == Brightness.dark ? _dark : _light;

  static final _light = _make(Brightness.light);
  static final _dark = _make(Brightness.dark);

  static CourseColors _make(Brightness brightness) => CourseColors({
    for (final e in coursePaletteSeeds.entries)
      e.key: _toneSet(e.value, brightness),
  });

  final Map<String, ToneSet> _tones;

  Iterable<String> get keys => _tones.keys;

  ToneSet tone(String key) => _tones[key] ?? _tones['ocean']!;

  static CourseColors of(BuildContext context) =>
      Theme.of(context).extension<CourseColors>()!;

  @override
  CourseColors copyWith() => this;

  @override
  CourseColors lerp(CourseColors? other, double t) {
    if (other == null) return this;
    return CourseColors({
      for (final k in _tones.keys) k: ToneSet.lerp(tone(k), other.tone(k), t),
    });
  }
}
