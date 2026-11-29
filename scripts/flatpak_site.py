#!/usr/bin/env python3
"""Builds the GitHub Pages site that serves LecCheck's Flatpak repository:

    python3 scripts/flatpak_site.py <repo-dir> <out-dir> <public-key.asc> <base-url>

<repo-dir> is the GPG-signed OSTree repository the release workflow built. <out-dir> gets:
- repo/: that repository,
- leccheck.flatpakref: installs LecCheck and adds the repository as the remote "leccheck"
  (its runtime comes from Flathub, which is added if needed),
- leccheck.flatpakrepo: adds the repository only,
- the screenshots the metainfo links to, and the icon.
The website (scripts/build_site.py) goes around these files; its Download section says how
to install, update and remove LecCheck.
<public-key.asc> is the repository's public key, ASCII-armored
(app/linux/flatpak/leccheck-repo.asc); <base-url> where the site is served, e.g.
https://emanuel4100.github.io/LecCheck2.
"""
import os
import shutil
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SCREENSHOTS = {"today": "desktop_today", "week": "desktop_week", "stats": "desktop_stats"}


def key_base64(armored):
    """The armored key's base64 body (the binary key, as Flatpak's GPGKey= wants it)."""
    lines = armored.strip().splitlines()
    body, started = [], False
    for line in lines[1:]:
        if not started:
            # Armor headers end at the first empty line.
            started = line.strip() == ""
            continue
        if line.startswith("=") or line.startswith("-----END"):
            break
        body.append(line.strip())
    if not body:
        sys.exit("No key in the armored file")
    return "".join(body)


def main():
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    repo, out, key_file, base = sys.argv[1:5]
    base = base.rstrip("/")
    with open(key_file, encoding="utf-8") as f:
        armored = f.read()
    key = key_base64(armored)
    if os.path.exists(out):
        shutil.rmtree(out)
    shutil.copytree(repo, os.path.join(out, "repo"), symlinks=True)
    common = (
        "Title=LecCheck\n"
        f"Url={base}/repo/\n"
        f"Homepage={base}/\n"
        f"Icon={base}/icon.png\n"
    )
    with open(os.path.join(out, "leccheck.flatpakref"), "w", encoding="utf-8") as f:
        f.write(
            "[Flatpak Ref]\n"
            "Name=com.leccheck.app\n"
            "Branch=stable\n"
            f"{common}"
            "SuggestRemoteName=leccheck\n"
            "RuntimeRepo=https://dl.flathub.org/repo/flathub.flatpakrepo\n"
            "IsRuntime=false\n"
            f"GPGKey={key}\n"
        )
    with open(os.path.join(out, "leccheck.flatpakrepo"), "w", encoding="utf-8") as f:
        f.write(
            "[Flatpak Repo]\n"
            f"{common}"
            "Comment=Track the lectures, practices and labs you attend\n"
            "Description=LecCheck's own Flatpak repository\n"
            f"GPGKey={key}\n"
        )
    shots = os.path.join(out, "screenshots")
    os.makedirs(shots)
    goldens = os.path.join(ROOT, "app/test_screenshots/goldens")
    for name, golden in SCREENSHOTS.items():
        shutil.copy(os.path.join(goldens, f"{golden}.png"), os.path.join(shots, f"{name}.png"))
    shutil.copy(
        os.path.join(ROOT, "app/linux/assets/com.leccheck.app-128.png"),
        os.path.join(out, "icon.png"),
    )
    # Served as they are: no Jekyll.
    open(os.path.join(out, ".nojekyll"), "w").close()


if __name__ == "__main__":
    main()
