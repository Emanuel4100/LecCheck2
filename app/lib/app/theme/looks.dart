import 'dart:math';

import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:material_ui/material_ui.dart';

/// One mode's colors of a [ThemeLook].
@immutable
class LookColors {
  const LookColors({
    required this.page,
    required this.card,
    required this.ink,
    required this.accent,
    required this.onAccent,
  });

  /// The background.
  final Color page;
  final Color card;

  /// Text.
  final Color ink;
  final Color accent;

  /// Text on [accent].
  final Color onAccent;
}

/// A theme with colors of its own: background, cards, text and accent, in
/// light and dark. The owner picked them on 2026-12-26 from drawings
/// (docs/future/theme-looks/, whose `themes.js` has the same colors).
@immutable
class ThemeLook {
  const ThemeLook({required this.light, required this.dark});

  /// A look made from one color (the user's own, or the system's accent):
  /// as light and dark as the drawn ones, in [seed]'s hue. The grayer the
  /// color, the grayer the look.
  factory ThemeLook.fromSeed(Color seed) {
    final hct = Hct.fromInt(seed.toARGB32());
    Color tone(double tone, double maxChroma) =>
        Color(Hct.from(hct.hue, min(hct.chroma, maxChroma), tone).toInt());
    return ThemeLook(
      light: LookColors(
        page: tone(92, 12),
        card: tone(98, 5),
        ink: tone(13, 20),
        accent: tone(35, 60),
        onAccent: Colors.white,
      ),
      dark: LookColors(
        page: tone(9, 14),
        card: tone(17, 18),
        ink: tone(93, 8),
        accent: tone(80, 48),
        onAccent: tone(18, 40),
      ),
    );
  }

  final LookColors light;
  final LookColors dark;

  static const paper = ThemeLook(
    light: LookColors(
      page: Color(0xFFFBFAF5),
      card: Color(0xFFEEECE2),
      ink: Color(0xFF1B1D26),
      accent: Color(0xFF2447C8),
      onAccent: Color(0xFFFFFFFF),
    ),
    dark: LookColors(
      page: Color(0xFF15171E),
      card: Color(0xFF21242E),
      ink: Color(0xFFECEEF5),
      accent: Color(0xFFA3B6FF),
      onAccent: Color(0xFF0D1A52),
    ),
  );

  static const lagoon = ThemeLook(
    light: LookColors(
      page: Color(0xFFD9EFF0),
      card: Color(0xFFF3FBFB),
      ink: Color(0xFF08292E),
      accent: Color(0xFF00636E),
      onAccent: Color(0xFFFFFFFF),
    ),
    dark: LookColors(
      page: Color(0xFF04212A),
      card: Color(0xFF0B323D),
      ink: Color(0xFFDEF3F5),
      accent: Color(0xFF5FD8DC),
      onAccent: Color(0xFF00363B),
    ),
  );

  static const forest = ThemeLook(
    light: LookColors(
      page: Color(0xFFE0EAD6),
      card: Color(0xFFF6FAF0),
      ink: Color(0xFF17261A),
      accent: Color(0xFF28623A),
      onAccent: Color(0xFFFFFFFF),
    ),
    dark: LookColors(
      page: Color(0xFF0E1D13),
      card: Color(0xFF1A2F20),
      ink: Color(0xFFE3F0E2),
      accent: Color(0xFF93D69C),
      onAccent: Color(0xFF083817),
    ),
  );

  static const blossom = ThemeLook(
    light: LookColors(
      page: Color(0xFFFBDDE7),
      card: Color(0xFFFFF5F8),
      ink: Color(0xFF3A1024),
      accent: Color(0xFFA32459),
      onAccent: Color(0xFFFFFFFF),
    ),
    dark: LookColors(
      page: Color(0xFF270F1E),
      card: Color(0xFF3C1C30),
      ink: Color(0xFFFDE4EE),
      accent: Color(0xFFFF9DC4),
      onAccent: Color(0xFF5A0A32),
    ),
  );

  static const grape = ThemeLook(
    light: LookColors(
      page: Color(0xFFE5DCFA),
      card: Color(0xFFF8F5FF),
      ink: Color(0xFF21153F),
      accent: Color(0xFF5A35B4),
      onAccent: Color(0xFFFFFFFF),
    ),
    dark: LookColors(
      page: Color(0xFF180F30),
      card: Color(0xFF291E49),
      ink: Color(0xFFECE5FF),
      accent: Color(0xFFBDA5FF),
      onAccent: Color(0xFF2D0F70),
    ),
  );

  /// The whole color scheme. [pureBlack] (dark only) makes the page black
  /// and keeps the cards a darker tint of the look, so looks stay apart.
  ColorScheme scheme(Brightness brightness, {bool pureBlack = false}) {
    final isLight = brightness == Brightness.light;
    final colors = isLight ? light : dark;
    final black = pureBlack && !isLight;
    final page = black ? Colors.black : colors.page;
    final card = black
        ? Color.lerp(Colors.black, colors.card, 0.68)!
        : colors.card;
    Color mix(Color over, Color under, double amount) =>
        Color.lerp(under, over, amount)!;
    final ink = colors.ink;
    final accent = colors.accent;
    // What's chosen: chips, the open tab.
    final chosen = mix(accent, card, isLight ? 0.2 : 0.28);
    // Errors and the third accent come from the accent's own seed.
    return ColorScheme.fromSeed(
      seedColor: light.accent,
      brightness: brightness,
    ).copyWith(
      primary: accent,
      onPrimary: colors.onAccent,
      primaryContainer: chosen,
      onPrimaryContainer: ink,
      secondaryContainer: chosen,
      onSecondaryContainer: ink,
      // Material's red is a little too light on the colored pages.
      error: isLight ? const Color(0xFFAB1218) : null,
      surface: page,
      onSurface: ink,
      onSurfaceVariant: mix(ink, page, 0.74),
      surfaceDim: page,
      surfaceBright: card,
      surfaceContainerLowest: isLight ? mix(card, Colors.white, 0.4) : page,
      surfaceContainerLow: card,
      surfaceContainer: black ? mix(card, page, 0.7) : mix(ink, page, 0.05),
      surfaceContainerHigh: mix(ink, card, 0.03),
      surfaceContainerHighest: mix(ink, card, 0.1),
      outline: mix(ink, page, 0.5),
      outlineVariant: mix(ink, page, 0.2),
      surfaceTint: accent,
      inverseSurface: mix(ink, page, 0.92),
      onInverseSurface: page,
      inversePrimary: isLight ? dark.accent : light.accent,
    );
  }
}
