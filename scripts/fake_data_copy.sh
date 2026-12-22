#!/usr/bin/env bash
# A test copy of LecCheck on made-up data (app/test_fake_data/seed.dart),
# with nothing of yours in it: builds this checkout's Linux release bundle and
# puts it in FOLDER with a new database and run.sh, which starts it in its own
# D-Bus session with its own keyring (as DEVELOPMENT.md's "A separate test copy
# on Linux"). The build has no sync server, so nothing can reach the account.
#
#   scripts/fake_data_copy.sh [FOLDER] [--english] [--reset] [--no-build]
#
# FOLDER defaults to ~/.local/share/leccheck-fake. The data is in Hebrew with
# LecCheck in Hebrew; --english makes both English. Run again to update the
# bundle and keep the data; --reset makes new data around today (the old
# data folder is kept as data.old-<time>). Start it with FOLDER/run.sh;
# delete FOLDER to throw it away. Like the other test copy, it shares
# ~/.config/com.leccheck.app (the window's size, Smooth on fast screens).
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
folder=$HOME/.local/share/leccheck-fake
lang=he reset=0 build=1
for a in "$@"; do
  case $a in
    --english) lang=en ;;
    --reset) reset=1 ;;
    --no-build) build=0 ;;
    -*) echo "unknown option $a" >&2; exit 2 ;;
    *) folder=$a ;;
  esac
done
data="$folder/data/com.leccheck.app"
case $folder in
  "$HOME/.var/app/com.leccheck.app"* | "$HOME/.local/share/com.leccheck.app"* | \
    "$HOME/.local/share/leccheck" | "$HOME/.local/share/leccheck/"*)
    echo "$folder is a real LecCheck's folder" >&2; exit 1 ;;
esac

app="$root/app"
version=$(sed -n 's/^version: *//p' "$app/pubspec.yaml")
if ((build)); then
  # The version says it's this checkout, not a release.
  (cd "$app" && flutter build linux --release \
    --build-name="${version%+*}-dev.$(git -C "$root" rev-parse --short HEAD)" \
    --build-number="${version#*+}")
fi

mkdir -p "$folder"
if ((reset)) && [[ -d "$folder/data" ]]; then
  mv "$folder/data" "$folder/data.old-$(date +%Y%m%d-%H%M%S)"
fi
if [[ ! -f "$data/leccheck.sqlite" ]]; then
  mkdir -p "$data"
  (cd "$app" && flutter test test_fake_data/seed.dart \
    --dart-define=FAKE_DATA_DIR="$data" --dart-define=FAKE_DATA_LANG="$lang")
  # LecCheck's language, and no update check (this isn't a release).
  if [[ $lang == he ]]; then locale='"appearance.locale":"he",'; else locale=''; fi
  printf '{%s"update.check":false}\n' "$locale" >"$data/shared_preferences.json"
fi

rm -rf "$folder/bundle.new"
cp -r "$app/build/linux/x64/release/bundle" "$folder/bundle.new"
rm -rf "$folder/bundle"
mv "$folder/bundle.new" "$folder/bundle"

cat >"$folder/run.sh" <<'EOF'
#!/usr/bin/env bash
# LecCheck on made-up data (scripts/fake_data_copy.sh): its own data, D-Bus
# session and keyring, apart from the installed LecCheck.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
export XDG_DATA_HOME="$here/data" XDG_CACHE_HOME="$here/cache" XDG_STATE_HOME="$here/state"
# Still find the browser's launcher (links open it).
export XDG_DATA_DIRS="$HOME/.local/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME"
exec dbus-run-session -- bash -c '
  # A keyring of its own (data/keyrings), with a fixed password: an empty one
  # would ask for one in a window that cannot open here.
  eval "$(printf "leccheck-test" | gnome-keyring-daemon --unlock --components=secrets)" >/dev/null
  exec "$1/bundle/leccheck"
' _ "$here"
EOF
chmod +x "$folder/run.sh"
echo "Ready: $folder/run.sh"
