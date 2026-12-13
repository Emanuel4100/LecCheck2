# Design assets

## Icon font (`icons/`)

27 hand-drawn icons for the app's identity: navigation (outline + filled), session types,
attendance statuses, and a few objects (streak, requirement flag, holiday, moved).
Generic actions (add, close, search…) use Material icons.

Rules: 24px grid, 2px strokes with round caps and joins, `stroke="#000"`, filled parts
with `fill="#000"`.

Build:

```bash
uv run --with picosvg --with fonttools python design/build_icons.py
```

The script converts strokes to filled outlines (picosvg), unions each icon's shapes with
pairwise boolean ops (skia-pathops, so fills and strokes can't cancel each other out),
writes `app/assets/fonts/LecIcons.ttf` (Private Use Area codepoints, unitsPerEm 960) and
generates `app/lib/core/icons/lec_icon_font.dart` with `const IconData` entries so Flutter
can tree-shake the font. Use the icons through `LecIcons` in
`app/lib/core/icons/lec_icons.dart`.

## App icon and logo (`app-icon/`)

The mark, **Month** (2.3.0-beta): a month of class days — 5 columns for Sunday to Thursday,
4 weeks — one square per class. The squares of the classes you attended are solid and draw
a check; the others are faint (25 % white). White on a blue→violet gradient (`#2A7BCC` →
`#7B4FD6`, the Ocean and Grape themes' seeds). The in-app logo (`LecLogo` widget) draws the
same geometry with the active theme's primary→tertiary gradient.

`make_app_icon.py` writes every SVG below from one drawing of the mark (256-unit grid:
pitch 48, squares 40 with corners 10), so change the mark there, not in the SVGs.

| File | Use |
|---|---|
| `foreground.svg` | Android adaptive icon foreground and Android 12 splash (mark inside the 66 dp safe circle) |
| `background.svg` | Android adaptive icon background (gradient) |
| `monochrome.svg` | Android 13+ themed icon (faint squares at 35 % alpha) |
| `icon_full.svg` | iOS (full bleed, iOS rounds it), AltStore |
| `icon_rounded.svg` | Linux, Windows, macOS, splash, README, website, setup images |
| `icon_small.svg` | 24 px and below: the Windows .ico's small sizes, the website's favicon |

Rules for the mark:

- **Small sizes**: below 32 px the faint squares blur into a haze, so use the small cut
  (`icon_small.svg`: only the check's squares, larger). The Android status-bar icon
  (`res/drawable/ic_stat_leccheck.xml`) is the same cut.
- **Clear space** around the tile: at least one square's pitch (48 of the 256 grid).
- Keep the five check squares solid and the rest faint; don't recolor single squares,
  add squares, or move the check.

Export and apply:

```bash
python3 design/make_app_icon.py
cd design/app-icon
for f in foreground background monochrome icon_full icon_rounded; do
  rsvg-convert -w 1024 -h 1024 $f.svg -o ../../app/assets/branding/$f.png
done
magick ../../app/assets/branding/icon_full.png -alpha off ../../app/assets/branding/icon_full.png
rsvg-convert -w 768 -h 768 icon_rounded.svg -o ../../app/assets/branding/splash.png
for s in 64 128 256 512; do
  rsvg-convert -w $s -h $s icon_rounded.svg -o ../../app/linux/assets/com.leccheck.app-$s.png
done
rsvg-convert -w 32 -h 32 icon_small.svg -o favicon-32.png
# The README, AltStore and the setup images read the copies here.
for f in foreground background monochrome icon_full icon_rounded splash; do
  cp ../../app/assets/branding/$f.png .
done
cd ../../app
dart run flutter_launcher_icons
dart run flutter_native_splash:create
cd ..
python3 design/make_windows_icon.py   # the Windows .ico, 16 to 256 px
pwsh design/make_installer_images.ps1 # on Windows: the setup's wizard images
```

## Font

The app uses [Rubik](https://github.com/googlefonts/rubik) (SIL Open Font License,
Hebrew + Latin), bundled as static Regular/Medium/SemiBold/Bold instances generated from
the variable font with `fonttools varLib.instancer`.
