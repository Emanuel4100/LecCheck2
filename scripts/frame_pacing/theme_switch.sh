#!/usr/bin/env bash
# Measures switching between light and dark: builds
# app/test_frame_pacing/theme_flip.dart (LecCheck on sample data) into the
# profile bundle, runs it in a headless sway, and prints each switch's frames
# (count, build and raster times) on Settings → Appearance, Home and Week,
# with one switch timed by phase and one by widget. Nothing opens on the
# desktop and no real data is touched (its folders are temporary).
#
#   scripts/frame_pacing/theme_switch.sh [HZ] [PACING]
#
# HZ defaults to 100, PACING to display (Smooth on fast screens on; flutter
# is off). Environment: THEME_FLIP_SCREENS=/week,... picks the screens
# (appearance is Settings → Appearance); THEME_FLIP_SHOTS=FOLDER takes
# screenshots during the first switch on each screen (needs grim); --no-build
# runs the bundle as it is. Needs sway and dbus-run-session.
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
build=1
args=()
for a in "$@"; do
  if [[ $a == --no-build ]]; then build=0; else args+=("$a"); fi
done
hz=${args[0]:-100}
pacing=${args[1]:-display}
bundle="$root/app/build/linux/x64/profile/bundle/leccheck"
if ((build)); then
  (cd "$root/app" && flutter build linux --profile -t test_frame_pacing/theme_flip.dart)
fi

work=$(mktemp -d)
mkdir -p "$work"/{runtime,config,cache,state,data}
chmod 700 "$work/runtime"
printf 'output HEADLESS-1 mode 1440x900@%sHz\n' "$hz" >"$work/sway.cfg"
env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE \
  -u SWAYSOCK -u DBUS_SESSION_BUS_ADDRESS \
  XDG_RUNTIME_DIR="$work/runtime" XDG_CONFIG_HOME="$work/config" \
  XDG_CACHE_HOME="$work/cache" XDG_STATE_HOME="$work/state" \
  XDG_DATA_HOME="$work/data" \
  WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 \
  LECCHECK_FRAME_PACING="$pacing" \
  dbus-run-session -- sh -c '
    work=$1; bundle=$2
    sway -c "$work/sway.cfg" >"$work/sway.log" 2>&1 &
    sway_pid=$!
    i=0
    while [ $i -lt 100 ]; do
      socket=$(ls "$XDG_RUNTIME_DIR" | grep -E "^wayland-[0-9]+$" | head -1)
      [ -n "$socket" ] && break
      i=$((i + 1)); sleep 0.1
    done
    export WAYLAND_DISPLAY=$socket GDK_BACKEND=wayland
    # It quits by itself when done.
    timeout 120 "$bundle" >"$work/app.log" 2>&1 || true
    kill $sway_pid 2>/dev/null; wait $sway_pid 2>/dev/null
    true' sh "$work" "$bundle" >/dev/null 2>&1

grep -A3 '^theme-flip' "$work/app.log" | grep -v '^--$' | sed 's/^theme-flip //' ||
  { echo "the app printed nothing; log: $work/app.log" >&2; exit 1; }
