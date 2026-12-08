#!/usr/bin/env bash
# Checks the Linux runner's frame pacing (app/linux/runner/frame_pacing.cc)
# without a window on the desktop: builds a small test app with the runner
# (app/test_frame_pacing/main.dart, into the profile bundle), runs it in a
# headless sway at several refresh rates and checks the frames per second
# the compositor says reached the screen. Run it after every Flutter upgrade.
#
#   scripts/check_linux_frame_pacing.sh            build, then every case
#   scripts/check_linux_frame_pacing.sh --no-build every case, last build
#   scripts/check_linux_frame_pacing.sh --header   only: is the runner's copy
#                                                  of embedder.h the SDK's?
#
# Needs sway, Xvfb (xvfb-run) and dbus-run-session. Each run has its own
# XDG_* folders and D-Bus, so the desktop session and its data aren't used.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
app="$root/app"
bundle="$app/build/linux/x64/profile/bundle/leccheck"
failed=0

# --- embedder.h ----------------------------------------------------------
flutter_root=$(dirname "$(dirname "$(readlink -f "$(command -v flutter)")")")
sdk_header="$flutter_root/engine/src/flutter/shell/platform/embedder/embedder.h"
copy_header="$app/linux/runner/third_party/flutter/embedder.h"
if [[ ! -f "$sdk_header" ]]; then
  echo "?? embedder.h: the SDK has no engine sources ($sdk_header)"
elif cmp -s "$sdk_header" "$copy_header"; then
  echo "ok embedder.h is the SDK's"
else
  echo "!! embedder.h differs from the SDK's: copy it (app/linux/runner/third_party/README.md)"
  failed=1
fi
if [[ "${1:-}" == "--header" ]]; then exit $failed; fi

if [[ "${1:-}" != "--no-build" ]]; then
  (cd "$app" && flutter build linux --profile -t test_frame_pacing/main.dart)
fi

# --- runs ----------------------------------------------------------------
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

# A virtual pointer for the sway runs (frame_pacing/virtual_pointer.c).
pointer="$scratch/virtual_pointer"
protocol="$root/scripts/frame_pacing/wlr-virtual-pointer-unstable-v1.xml"
wayland-scanner client-header "$protocol" "$scratch/virtual-pointer-client.h"
wayland-scanner private-code "$protocol" "$scratch/virtual-pointer-protocol.c"
# shellcheck disable=SC2046 # pkg-config's flags are separate words.
cc -O2 -I"$scratch" -o "$pointer" "$root/scripts/frame_pacing/virtual_pointer.c" \
  "$scratch/virtual-pointer-protocol.c" $(pkg-config --cflags --libs wayland-client)

# Prints the test app's result line, run in a headless sway at $1 Hz with the
# environment given after it. Before the environment: --setting-on, as if
# turned on in Settings → Appearance (the runner's rendering.ini); --pointer,
# a pointer moving over the window all along.
run_sway() {
  local hz=$1
  shift
  local dir with_pointer=""
  dir=$(mktemp -d "$scratch/run.XXXXXX")
  mkdir -p "$dir/config" "$dir/data" "$dir/cache" "$dir/state"
  while [[ "${1:-}" == --* ]]; do
    case $1 in
      --setting-on)
        mkdir -p "$dir/config/com.leccheck.app"
        printf '[rendering]\nframe_pacing=true\n' \
          >"$dir/config/com.leccheck.app/rendering.ini"
        ;;
      --pointer) with_pointer=$pointer ;;
    esac
    shift
  done
  printf 'output HEADLESS-1 mode 1280x800@%sHz\n' "$hz" >"$dir/sway.cfg"
  env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE \
    -u SWAYSOCK -u DBUS_SESSION_BUS_ADDRESS \
    XDG_RUNTIME_DIR="$dir" XDG_CONFIG_HOME="$dir/config" \
    XDG_DATA_HOME="$dir/data" XDG_CACHE_HOME="$dir/cache" \
    XDG_STATE_HOME="$dir/state" WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=1 \
    WLR_LIBINPUT_NO_DEVICES=1 "$@" \
    dbus-run-session -- sh -c '
      sway -c "$1/sway.cfg" >"$1/sway.log" 2>&1 &
      sway_pid=$!
      i=0
      while [ $i -lt 100 ]; do
        socket=$(ls "$1" | grep -E "^wayland-[0-9]+$" | head -1)
        [ -n "$socket" ] && break
        i=$((i + 1)); sleep 0.1
      done
      export WAYLAND_DISPLAY=$socket
      [ -n "$socket" ] && [ -n "$3" ] && { "$3" & pointer_pid=$!; }
      [ -n "$socket" ] && GDK_BACKEND=wayland timeout 40 "$2" 2>&1
      [ -n "${pointer_pid:-}" ] && kill $pointer_pid
      kill $sway_pid 2>/dev/null; wait $sway_pid 2>/dev/null
      true' sh "$dir" "$bundle" "$with_pointer" 2>/dev/null |
    grep '^leccheck-frame-pacing-result' || true
}

# The same under Xvfb (X11), with the environment given.
run_x11() {
  local dir
  dir=$(mktemp -d "$scratch/run.XXXXXX")
  mkdir -p "$dir/config" "$dir/data" "$dir/cache" "$dir/state"
  env -u WAYLAND_DISPLAY -u DISPLAY -u DBUS_SESSION_BUS_ADDRESS \
    XDG_RUNTIME_DIR="$dir" XDG_CONFIG_HOME="$dir/config" \
    XDG_DATA_HOME="$dir/data" XDG_CACHE_HOME="$dir/cache" \
    XDG_STATE_HOME="$dir/state" GDK_BACKEND=x11 "$@" \
    dbus-run-session -- xvfb-run -a timeout 40 "$bundle" 2>&1 |
    grep '^leccheck-frame-pacing-result' || true
}

field() { sed -n "s/.* $1=\([^ ]*\).*/\1/p" <<<"$2"; }

# check <name> <result line> <pacing> <lowest fps> <highest fps> [reason]
check() {
  local name=$1 line=$2 pacing=$3 low=$4 high=$5 reason=${6:-}
  local got fps
  got=$(field pacing "$line")
  fps=$(field on_screen_fps "$line")
  if [[ -z "$line" ]]; then
    echo "!! $name: the app printed nothing"
    failed=1
  elif [[ "$got" != "$pacing" ]]; then
    echo "!! $name: pacing $got, expected $pacing ($line)"
    failed=1
  elif [[ -n "$reason" && "$line" != *"$reason"* ]]; then
    echo "!! $name: expected the reason \"$reason\" ($line)"
    failed=1
  elif [[ "$low" != "-" ]] &&
    ! awk -v f="$fps" -v lo="$low" -v hi="$high" \
      'BEGIN { exit !(f != "null" && f >= lo && f <= hi) }'; then
    echo "!! $name: $fps fps on screen, expected $low to $high ($line)"
    failed=1
  else
    [[ "$fps" == "null" ]] && fps="not measured" || fps="$fps fps"
    echo "ok $name: pacing $got, $fps on screen (made $(field made_fps "$line") fps)"
  fi
}

# check_lost <name> <result line>: frames counted lost (made, never on screen,
# as Settings → Developer → Rendering counts them) are frames the compositor
# discarded, give or take 2%. Counting frames made wrongly shows up as frames
# lost that nothing discarded.
check_lost() {
  local name=$1 line=$2
  local lost
  lost=$(field lost "$line")
  if [[ -z "$line" ]]; then
    echo "!! $name: the app printed nothing"
    failed=1
  elif ! awk -v l="$lost" -v d="$(field discarded "$line")" \
    -v f="$(field frames "$line")" \
    'BEGIN { exit !(l != "null" && f > 0 && l <= d / (f + d) + 0.02) }'; then
    echo "!! $name: lost $lost, more than the frames discarded ($line)"
    failed=1
  else
    echo "ok $name: $(field on_screen_fps "$line") of $(field runner_made_fps "$line") fps reached the screen (lost $lost, discarded $(field discarded "$line"))"
  fi
}

# Headless sway's frame timer counts whole milliseconds: "60 Hz" shows a frame
# every 16 ms (62.5 Hz), "144 Hz" every 6 ms (166.7 Hz). It reports no refresh
# times, so LecCheck keeps its own steady ticks at the mode's rate: checked
# against both.
check_rate() {
  local hz=$1
  local real
  real=$(awk -v hz="$hz" 'BEGIN { printf "%.1f", 1000 / int(1000 / hz) }')
  check "$hz Hz (headless: $real)" \
    "$(run_sway "$hz" LECCHECK_FRAME_PACING=display)" display \
    "$(awk -v hz="$hz" 'BEGIN { print hz * 0.95 }')" \
    "$(awk -v r="$real" 'BEGIN { print r * 1.01 }')"
}

check_rate 60
check_rate 100
check_rate 144
# Experimental: off unless turned on in Settings (or by the environment).
check "100 Hz, as installed (off)" "$(run_sway 100)" flutter - - \
  "not turned on"
check "100 Hz, turned on in Settings" "$(run_sway 100 --setting-on)" \
  display 95 101
check "100 Hz, turned on, LECCHECK_FRAME_PACING=flutter" \
  "$(run_sway 100 --setting-on LECCHECK_FRAME_PACING=flutter)" flutter - - \
  "turned off"
check "100 Hz, LECCHECK_UI_THREAD=separate" \
  "$(run_sway 100 LECCHECK_FRAME_PACING=display LECCHECK_UI_THREAD=separate)" \
  display 95 101
check "100 Hz, FLUTTER_LINUX_RENDERER=software" \
  "$(run_sway 100 LECCHECK_FRAME_PACING=display FLUTTER_LINUX_RENDERER=software)" \
  flutter - - "software"
check "X11 (Xvfb)" "$(run_x11 LECCHECK_FRAME_PACING=display)" flutter - - \
  "not on Wayland"
# Short pauses with the pointer moving, as when scrolling with a mouse: each
# pointer event makes Flutter ask for a tick that draws nothing (not a frame
# made, so not one lost). Headless sway drops a few frames itself (its timer
# runs at ~99 Hz and the cursor moves its frames): those it reports discarded.
check_lost "100 Hz, moving in bursts, pointer moving" \
  "$(run_sway 100 --pointer LECCHECK_FRAME_PACING=display LECCHECK_CHECK_BURSTS=1)"

exit $failed
