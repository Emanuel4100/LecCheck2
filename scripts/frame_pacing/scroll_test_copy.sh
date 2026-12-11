#!/usr/bin/env bash
# Scrolls a test copy of LecCheck (DEVELOPMENT.md "A separate test copy on
# Linux") with a virtual mouse wheel in a headless sway, with frame pacing on,
# and prints the runner's numbers every 2 seconds. Nothing opens on the
# desktop, and the test copy itself isn't touched: it runs on a copy of it.
#
#   scripts/frame_pacing/scroll_test_copy.sh [FOLDER] [HZ]
#
# FOLDER defaults to ~/.local/share/leccheck-test, HZ to 100. Environment:
# SECONDS_SCROLLING (default 12); WHEEL="X Y MS N" (default "640 400 25 8":
# the middle of the 1280×800 output, a notch every 25 ms, 8 down then 8 up).
# It scrolls the page LecCheck starts on (Today); Week would need a click
# first. Screenshots before and during the scroll are left in the printed
# folder when grim is installed. Needs sway, dbus-run-session, a C compiler and
# wayland-scanner. See docs/future/linux-frame-pacing/.
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
copy=${1:-$HOME/.local/share/leccheck-test}
hz=${2:-100}
[[ -x "$copy/run.sh" ]] || { echo "no test copy in $copy" >&2; exit 1; }

work=$(mktemp -d)
cp -r "$copy/." "$work/app"
# A copy of the test copy, so its schedule stays as it was.
rm -rf "$work/app/data/keyrings"

protocol="$root/scripts/frame_pacing/wlr-virtual-pointer-unstable-v1.xml"
wayland-scanner client-header "$protocol" "$work/virtual-pointer-client.h"
wayland-scanner private-code "$protocol" "$work/virtual-pointer-protocol.c"
# shellcheck disable=SC2046 # pkg-config's flags are separate words.
cc -O2 -I"$work" -o "$work/virtual_pointer" \
  "$root/scripts/frame_pacing/virtual_pointer.c" \
  "$work/virtual-pointer-protocol.c" $(pkg-config --cflags --libs wayland-client)

mkdir -p "$work/runtime" "$work/config" "$work/cache" "$work/state"
printf 'output HEADLESS-1 mode 1280x800@%sHz\n' "$hz" >"$work/sway.cfg"
# shellcheck disable=SC2016 # Expanded by the inner shell.
env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE \
  -u SWAYSOCK -u DBUS_SESSION_BUS_ADDRESS \
  XDG_RUNTIME_DIR="$work/runtime" XDG_CONFIG_HOME="$work/config" \
  XDG_CACHE_HOME="$work/cache" XDG_STATE_HOME="$work/state" \
  WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 WLR_LIBINPUT_NO_DEVICES=1 \
  LECCHECK_FRAME_PACING=display LECCHECK_FRAME_PACING_LOG=1 \
  WHEEL="${WHEEL:-640 400 25 8}" SCROLL_SECONDS="${SECONDS_SCROLLING:-12}" \
  dbus-run-session -- sh -c '
    work=$1
    sway -c "$work/sway.cfg" >"$work/sway.log" 2>&1 &
    sway_pid=$!
    i=0
    while [ $i -lt 100 ]; do
      socket=$(ls "$XDG_RUNTIME_DIR" | grep -E "^wayland-[0-9]+$" | head -1)
      [ -n "$socket" ] && break
      i=$((i + 1)); sleep 0.1
    done
    export WAYLAND_DISPLAY=$socket GDK_BACKEND=wayland
    "$work/app/run.sh" >"$work/app.log" 2>&1 &
    app_pid=$!
    sleep 8
    command -v grim >/dev/null && grim "$work/before.png"
    # shellcheck disable=SC2086 # WHEEL is four words.
    "$work/virtual_pointer" wheel $WHEEL &
    wheel_pid=$!
    sleep "$SCROLL_SECONDS"
    command -v grim >/dev/null && grim "$work/during.png"
    kill $wheel_pid
    sleep 1
    # Close LecCheck itself, not run.sh: its own dbus-run-session then ends
    # its bus, and the helpers it started (keyring, gvfs, portals) go too.
    pkill -f "^$work/app/bundle/leccheck"
    wait $app_pid 2>/dev/null
    kill $sway_pid 2>/dev/null; wait $sway_pid 2>/dev/null
    true' sh "$work"

grep '^leccheck-frame-pacing' "$work/app.log" || echo "the app printed nothing" >&2
echo "logs and screenshots: $work"
