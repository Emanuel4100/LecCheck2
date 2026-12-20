#!/usr/bin/env python3
"""Updates update.json, the file the Android, Linux and Windows apps check for new releases.

    python3 scripts/update_manifest.py <existing-or-missing.json> <release> <build> <repo-url> [<assets-dir> [<flatpakref-url>]] > update.json

<release> is the tag without the "v" (e.g. 2.0.0-beta.5), <build> the pubspec build number.
<assets-dir> holds the release files: their SHA-256 hashes go in "sha256" and their sizes in
"size" (only files that are there are listed), and the apps only install a file themselves
(Update) when it has a hash; otherwise Download opens the browser. <flatpakref-url> says the
release is in LecCheck's Flatpak repository too: the Flatpak updates itself to it.
The release's section of CHANGELOG.md goes in "notes", for the app's update window, and
"previous" lists up to 19 earlier releases (newest first, each with its "version", "build"
and "notes"), so someone several versions behind reads what changed since theirs. Their
builds come from the tags (`git show v<version>:app/pubspec.yaml`: the checkout needs them);
a version without a tag is left out with a warning. Rebuilt at every release from the
current CHANGELOG.md, so a fix to an older section reaches the apps too.
The release workflow then signs the file (update.json.sig): the apps ignore an unsigned one.
A pre-release (a "-" in <release>) updates the "beta" channel; a stable release updates
"stable" and "beta" (people on betas get stable releases too). Published next to the
AltStore source on the altstore branch:
https://raw.githubusercontent.com/Emanuel4100/LecCheck2/altstore/update.json
"""
import datetime
import hashlib
import json
import os
import re
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True  # no __pycache__ in scripts/
from metainfo_releases import releases  # noqa: E402

# Earlier releases listed with each one: with it, 20 in the app's window.
PREVIOUS = 19


def changelog():
    try:
        with open(os.path.join(ROOT, "CHANGELOG.md"), encoding="utf-8") as f:
            return f.read()
    except OSError:
        return ""


def changelog_notes(release):
    """The body of the "## <release> — <date>" section of CHANGELOG.md."""
    match = re.search(
        rf"^## {re.escape(release)}\b[^\n]*\n(.*?)(?=^## |\Z)", changelog(), re.M | re.S
    )
    return match.group(1).strip() if match else ""


def tag_build(version):
    """The build number in app/pubspec.yaml at the tag v<version>; None without it."""
    try:
        pubspec = subprocess.run(
            ["git", "-C", ROOT, "show", f"v{version}:app/pubspec.yaml"],
            capture_output=True, text=True, check=True,
        ).stdout
    except (OSError, subprocess.CalledProcessError):
        return None
    match = re.search(r"^version:\s*\S+\+(\d+)\s*$", pubspec, re.M)
    return int(match.group(1)) if match else None


def previous_notes(release, build):
    """Up to PREVIOUS releases before <release> in CHANGELOG.md, newest first, with a build
    below <build>."""
    sections = releases(changelog())
    versions = [version for version, _, _ in sections]
    older = sections[versions.index(release) + 1:] if release in versions else sections
    previous = []
    for version, _, notes in older:
        if len(previous) == PREVIOUS:
            break
        earlier = tag_build(version)
        if earlier is None:
            print(f"warning: no tag v{version}: left out of \"previous\"", file=sys.stderr)
            continue
        if earlier < build:
            previous.append({"version": version, "build": earlier, "notes": notes})
    return previous


existing, release, build, repo = sys.argv[1:5]
assets = sys.argv[5] if len(sys.argv) > 5 else None
flatpakref = sys.argv[6] if len(sys.argv) > 6 else None
download = f"{repo}/releases/download/v{release}"
files = {
    "androidArm64": f"LecCheck-{release}-android-arm64.apk",
    "androidUniversal": f"LecCheck-{release}-android.apk",
}
if assets:
    # The Windows setup (2.0.0-beta.22 on) only when the release has it.
    files["windows"] = f"LecCheck-{release}-windows-setup.exe"
    files = {
        key: name
        for key, name in files.items()
        if os.path.exists(os.path.join(assets, name))
    }
entry = {
    "version": release,
    "build": int(build),
    "date": datetime.date.today().isoformat(),
    "notesUrl": f"{repo}/releases/tag/v{release}",
    "notes": changelog_notes(release),
    "previous": previous_notes(release, int(build)),
    **{key: f"{download}/{name}" for key, name in files.items()},
}
if flatpakref:
    entry["flatpakref"] = flatpakref
if assets:
    sha256, size = {}, {}
    for key, name in files.items():
        path = os.path.join(assets, name)
        with open(path, "rb") as f:
            sha256[key] = hashlib.file_digest(f, "sha256").hexdigest()
        size[key] = os.path.getsize(path)
    entry["sha256"] = sha256
    entry["size"] = size

manifest = {}
if os.path.exists(existing):
    with open(existing, encoding="utf-8") as f:
        manifest = json.load(f)
manifest["beta"] = entry
if "-" not in release:
    manifest["stable"] = entry
json.dump(manifest, sys.stdout, indent=2)
print()
