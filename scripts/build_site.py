#!/usr/bin/env python3
"""Builds LecCheck's website, the GitHub Pages site:

    python3 scripts/build_site.py OUT [--flatpak DIR]

OUT gets website/ (the page; not its tests), the screenshots it shows (the app's
goldens) and the icons. With --flatpak, DIR is what scripts/flatpak_site.py made (the
Flatpak repository, leccheck.flatpakref, ...): it's copied in first, and the website never
replaces one of its files. Without it, OUT is a preview:

    python3 -m http.server -d OUT

OUT must not exist yet, or be an earlier build of this script.
"""
import argparse
import os
import shutil
import sys

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
WEBSITE = os.path.join(ROOT, "website")
GOLDENS = os.path.join(ROOT, "app/test_screenshots/goldens")
# The pictures index.html shows, light and dark.
SHOTS = [
    "en_light_today", "en_dark_today",
    "en_light_week", "en_dark_week",
    "en_light_courses", "en_dark_courses",
    "en_light_stats", "en_dark_stats",
    "desktop_week", "desktop_dark_week",
]
ICONS = {
    "icon-64.png": "app/linux/assets/com.leccheck.app-64.png",
    "icon-256.png": "app/linux/assets/com.leccheck.app-256.png",
    # Tabs show the favicon at 16 px: the small cut, only the check's squares.
    "favicon-32.png": "design/app-icon/favicon-32.png",
}
MARKER = ".leccheck-site"


def copy_new(src, dest):
    """Copies a file the Flatpak files don't have yet."""
    if os.path.lexists(dest):
        sys.exit(f"{os.path.relpath(dest)} is already there: the website would replace a Flatpak file")
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    shutil.copy(src, dest)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("out")
    parser.add_argument("--flatpak", help="what scripts/flatpak_site.py made")
    args = parser.parse_args()
    out = os.path.abspath(args.out)

    if os.path.exists(out):
        if not os.path.exists(os.path.join(out, MARKER)):
            sys.exit(f"{out} exists and isn't an earlier website build: not touching it")
        shutil.rmtree(out)
    if args.flatpak:
        if not os.path.exists(os.path.join(args.flatpak, "leccheck.flatpakref")):
            sys.exit(f"{args.flatpak} has no leccheck.flatpakref: not the Flatpak site")
        shutil.copytree(args.flatpak, out, symlinks=True)
    else:
        os.makedirs(out)

    for folder, _, files in os.walk(WEBSITE):
        for name in files:
            if name.endswith(".test.js"):
                continue
            src = os.path.join(folder, name)
            copy_new(src, os.path.join(out, os.path.relpath(src, WEBSITE)))
    for shot in SHOTS:
        copy_new(os.path.join(GOLDENS, f"{shot}.png"), os.path.join(out, "img", f"{shot}.png"))
    for name, src in ICONS.items():
        copy_new(os.path.join(ROOT, src), os.path.join(out, "img", name))

    # Served as they are: no Jekyll.
    open(os.path.join(out, ".nojekyll"), "a").close()
    open(os.path.join(out, MARKER), "w").close()


if __name__ == "__main__":
    main()
