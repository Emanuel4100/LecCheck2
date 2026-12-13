#!/usr/bin/env python3
"""Writes the app icon's SVGs in design/app-icon/ from one drawing of the mark.

The mark, "Month": a month of class days (5 columns for Sunday to Thursday, 4
weeks), one square per class. The squares of the classes you attended are
solid and draw a check; the others are faint.

The mark is drawn on a 256-unit grid: pitch 48, squares 40 with corners 10,
centred on (128, 128). Each file places it with its own scale:

- icon_rounded: the rounded tile (Linux, Windows, macOS, splash, README).
- icon_full: full-bleed square for iOS and AltStore (iOS rounds the corners).
- foreground / background / monochrome: Android's adaptive icon. The mark
  stays inside the 66 dp safe circle so no launcher mask clips it.
- icon_small: for 24 px and below (the Windows .ico's small sizes, the
  website's favicon). The faint squares blur into a haze that small, so this
  cut keeps only the check, with larger squares.

Then export the PNGs as design/README.md says. No dependencies:

    python3 design/make_app_icon.py
"""

from pathlib import Path

OUT = Path(__file__).resolve().parent / "app-icon"

FROM, TO = "#2A7BCC", "#7B4FD6"
PITCH, SIDE, RADIUS = 48, 40, 10
CHECK = {(0, 2), (1, 3), (2, 2), (3, 1), (4, 0)}  # (column, row)
FAINT = 0.25

GRADIENT = (
    '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
    f'<stop offset="0" stop-color="{FROM}"/><stop offset="1" stop-color="{TO}"/>'
    "</linearGradient></defs>"
)


def squares(faint, side=SIDE, radius=RADIUS):
    """The 5 x 4 grid; faint=None leaves the faint squares out."""
    rects = []
    for row in range(4):
        for col in range(5):
            on = (col, row) in CHECK
            if not on and faint is None:
                continue
            x = 128 + (col - 2) * PITCH - side / 2
            y = 128 + (row - 1.5) * PITCH - side / 2
            opacity = "" if on else f' fill-opacity="{faint}"'
            rects.append(
                f'<rect x="{x:g}" y="{y:g}" width="{side:g}" height="{side:g}" '
                f'rx="{radius:g}"{opacity}/>'
            )
    return "".join(rects)


def mark(scale, cy, faint, **kw):
    """The mark at |scale| x its 256-unit drawing, centred on (512, cy).

    cy sits a little above 512: the check's squares are low in the grid, so
    the geometric centre looks low.
    """
    return (
        f'<g fill="#fff" transform="translate(512 {cy}) scale({scale}) '
        f'translate(-128 -128)">{squares(faint, **kw)}</g>'
    )


def svg(*parts):
    body = "\n  ".join(parts)
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" '
        f'width="1024" height="1024">\n  {body}\n</svg>\n'
    )


TILE = '<rect x="64" y="64" width="896" height="896" rx="216" fill="url(#g)"/>'
FULL = '<rect width="1024" height="1024" fill="url(#g)"/>'

FILES = {
    "icon_rounded": svg(GRADIENT, TILE, mark(2.52, 506, FAINT)),
    "icon_full": svg(GRADIENT, FULL, mark(2.88, 505, FAINT)),
    "background": svg(GRADIENT, FULL),
    # 2.12: the grid's farthest corner is 148 units out, so 314 px from the
    # centre, the radius of the 66 dp safe circle on the 108 dp canvas.
    "foreground": svg(mark(2.12, 507, FAINT)),
    # Android tints this layer with the theme's colour and keeps its alpha;
    # a little more than FAINT so the grid survives a light tint.
    "monochrome": svg(mark(2.12, 507, 0.35)),
    "icon_small": svg(
        GRADIENT, TILE, mark(2.6, 504, None, side=45, radius=11.25)
    ),
}


def main():
    for name, text in FILES.items():
        (OUT / f"{name}.svg").write_text(text)
        print(f"design/app-icon/{name}.svg")


if __name__ == "__main__":
    main()
