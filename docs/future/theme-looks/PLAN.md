# Themes as full looks

**Status:** shipped in 2.6.0-beta
([CHANGELOG](../../../CHANGELOG.md#260-beta--2026-12-26)), decided 2026-12-26. **Research:** 2026-12-26, below.

## In simple words

Today a theme changes only the accent color. Each theme becomes a full look: its own
background, cards and accent, in light and dark, clearly different from the others. The
picker shows them all as a grid of small LecCheck previews.

## What's there today

- 11 presets (`app/lib/app/theme/colors.dart`), each one seed color that
  `ColorScheme.fromSeed` turns into a scheme: the backgrounds come out almost the same.
- Pure black replaces every background and card color with the same blacks
  (`app_theme.dart`), so with it on, themes differ only in their accent.
- The picker is a row that scrolls sideways and cuts off the last themes.

## Decided (2026-12-26)

- Five looks, picked by the owner from eight drafts: **Paper, Lagoon, Forest, Blossom,
  Grape**, with the colors in `themes.js` as they are. Dropped: Negev, Sunset, Graphite.
- The system accent (Wallpaper on Android) and the custom color stay, and make a whole
  look too since 2026-12-26 (`ThemeLook.fromSeed`).
- A grid of previews: a class card and a bit of Week in the look's colors, no sideways
  scrolling.
- Not now: corners and card shapes that change with the theme.

## Steps

1. Done 2026-12-26: eight drafts drawn on Home, Week and Courses (`review.html`, on
   https://claude.ai/artifact/6zu89csGwe9ZcVFhi5qBjb), and the owner's picks.
2. Built 2026-12-26 (`looks.dart`). The looks in `colors.dart` and `app_theme.dart`. Then the owner sees
   them on LecCheck's real screens (goldens) before the rest. Saved themes keep working.
   Approved by the owner on 2026-12-26: ocean and indigo → Paper, teal → Lagoon, forest →
   Forest, rose → Blossom, grape → Grape, mono → Paper; amber and sunset, with no close
   look, become the custom color with their old color. New users start on Paper.
3. Built 2026-12-26. Pure black: the background stays black, but cards keep a tint of the look.
4. Built 2026-12-26. The picker's grid, on phone and desktop. The Android widget stays as it is (it isn't
   themed by the app).
   Course and status colors no longer follow the accent: the same in every theme.
5. Tests: text contrast of every look in light, dark and pure black (4.5:1); status and
   course colors stay tellable apart on each background; the old names' mapping; goldens.
   Measure a switch with `scripts/frame_pacing/theme_switch.sh`.
