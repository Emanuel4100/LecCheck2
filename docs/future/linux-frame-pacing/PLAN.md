# Linux frame pacing, part 2: the plan for 2.4.0-beta

**Status:** on hold since 2026-12-21 (taken out of 2.4.0-beta at the owner's choice; it was planned there). **Research:** 2026-12-08, in [RESEARCH.md](RESEARCH.md)
(how a frame reaches the screen, what was measured, the alternatives and the sources).

How LecCheck reaches the display's refresh rate on Linux, why busy screens still lose
frames, and how to fix it. Researched on 2026-12-08 with Flutter 3.47.6, GTK 3.24 and
Hyprland 0.57.2 on the owner's 100 Hz monitor. Work stopped there at the owner's request,
and the fix is planned for **2.4.0-beta**. What the runner does today, its switches and
its checks are in [DEVELOPMENT.md](../../DEVELOPMENT.md) "Smoothness (Linux)".

## In simple words

- **Since 2.2.1-beta**, LecCheck can move at the monitor's rate on Linux (100 Hz instead
  of 60). It's an experimental setting, off by default: Settings → Appearance → Smooth on
  fast screens.
- **Simple screens** reach the screen whole: 99.5 of 100 frames a second.
- **Busy screens** don't. Scrolling Week loses about 1 frame in 11 ("8.8% lost"), which
  shows as small stutters.
- **The cause:** LecCheck starts a new frame every refresh and never checks whether
  Hyprland took the last one. A frame that takes too long arrives together with the
  next one, and Hyprland throws one of them away.
- **The fix:** wait for Hyprland's "frame taken" signal before starting the next frame,
  as Chromium, Firefox and GTK 4 do. Also stop GTK's extra wait, and take "lost" straight
  from Hyprland's own count.

## Where it stands (2026-12-08)

- **2.2.1-beta (build 38, released):** the experimental setting, as described in
  DEVELOPMENT.md.
- **Commit `01db051` (on main, after 2.2.1-beta)** fixes two things:
  - **Two frames in one refresh.** The tick could start two frames in one refresh, when
    the phase came from presented times that weren't the display's own. Now only
    presented times with the `VSYNC` and `HW_CLOCK` flags set the phase, and ticks are
    never closer than half a refresh.
  - **Frames made.** These were counted per vsync tick, but Flutter asks for a tick after
    every pointer event without drawing. They're now counted at GTK's paints.

  It also adds the "moving in bursts, pointer moving" case to the check script. It ships
  with the next release (2.3.0-beta). No 2.2.2-beta was made.
- **What `01db051` didn't fix:** the owner's test copy (a native build of `01db051`)
  scrolling Week said "89.4 of 97.9 frames a second reached the screen (8.8% lost)".
  That's the problem below.

## Not known yet

- **Whether the 8.8% are frames Hyprland threw away.** The model in [RESEARCH.md](RESEARCH.md) says yes, but the
  owner's "discarded" count for the Week scroll wasn't read. Check that first (step 0
  below).
- **How long Week's frames take** on the owner's PC: Dart build, raster, and the wait
  before GTK paints.
- **How GNOME (Mutter) and KDE (KWin) take frames.** Neither has been tried.

## The plan for 2.4.0-beta

**Step 0: confirm the cause.**
- In a test copy of the current main: Settings → Developer → Rendering → Reset the
  frame counts, scroll Week with the mouse for 10 seconds, then Copy diagnostics. Its
  Rendering line ends with "N discarded".
- If the discarded frames are about the lost share (frames on screen and discarded are
  both in the line), the cause is confirmed.
- If nothing was discarded, "lost" is still a counting error: look again before building
  anything.

**Step 1: wait for Hyprland ("frame taken") before the next frame.** The way Chromium,
Firefox and GTK 4 pace on Wayland, and what Flutter's maintainer named as the way to do
it on Linux (sources in [RESEARCH.md](RESEARCH.md)).
- In `on_before_paint`, next to the presentation feedback, ask for a `wl_surface.frame`
  callback. It rides on the next commit, the one `eglSwapBuffers` makes. Keep at most
  one open.
- **The vsync callback:**
  - Frame taken already (or none sent): answer at the next refresh, as now.
  - Taken not yet: keep the baton.
- **When "frame taken" arrives** (GTK's main thread): answer the kept baton with
  `start = now` and `target = start + interval`, keeping the rule that the target never
  goes back. A slow frame then delays the next one instead of colliding with it.
- **Thread:** embedder.h says `FlutterEngineOnVsync` belongs on the thread that called
  `FlutterEngineRun`, GTK's main thread. Today's answer comes from the vsync callback's
  thread, which is GTK's main thread only with the default UI thread policy. Post it
  there in every case.
- **Fallback:** if "frame taken" doesn't come within about 2 refreshes, answer on the
  timer, so animations and Dart don't stall. Hyprland sends none for a window it doesn't
  show, such as one on another workspace.
- **Shutdown:** answer any kept baton before the engine shuts down (embedder.h: every
  baton must go back before `FlutterEngineShutdown`).

**Step 2: stop GTK's extra wait.** Write a small `refresh_interval` (about 1 ms) instead
of half the display's interval, so GTK paints a ready frame at once. GTK only paints when
Flutter asks for a draw, so this doesn't make it paint more. Check that GTK's idle
doesn't spin.

**Step 3: count lost frames from Hyprland's own report.**
- Lost = discarded ÷ (presented + discarded), while something moves.
- Keep frames on screen per second.
- Drop the "made" estimate: it has misled twice (ticks that drew nothing, then paints).
- Hyprland also discards feedback for windows it doesn't show: only count while the
  window is visible and animating.

**Step 4: test.**
- **Headless, slow frames:**
  - Use the test app with `LECCHECK_CHECK_BUILD_MS` set to 4, 6, 8 and 9.
  - Before the fix, frames should be lost as the build nears a refresh; after it, almost
    none should be discarded.
  - Add a case like this to `scripts/check_linux_frame_pacing.sh`.
- **Headless, the real app:** `scripts/frame_pacing/scroll_test_copy.sh`.
- **The owner's monitor:**
  - Run the test app with `LECCHECK_CHECK_BUILD_MS=6` and `=8`.
  - Scroll Week in a test copy: Rendering should show about 0% lost.
  - Judge the smoothness by eye.
- **Hidden window:** with the window on another workspace for a minute and then back,
  nothing should freeze or crash.
- **Before shipping:** the existing check cases, and `LECCHECK_UI_THREAD=separate`.

**Step 5, only if Week still stutters: Dart off GTK's main thread.**
- Flutter supports it (`FL_UI_THREAD_POLICY_RUN_ON_SEPARATE_THREAD`;
  `LECCHECK_UI_THREAD=separate` today), and it removes the waiting in steps 3 and 5 of
  RESEARCH.md's "How a frame reaches the screen".
- But every plugin's calls then cross threads (the keyring sign-in, notifications, file
  pickers, URL launching), and Flutter made the merged thread its default for a reason.
- Ask the owner first, and test every Linux feature.

Alternatives looked at (Wayland FIFO, commit timing, waiting for upstream) are in
[RESEARCH.md](RESEARCH.md).

## Resuming

- **A test copy** (DEVELOPMENT.md "A separate test copy on Linux"):
  - One is at `~/.local/share/leccheck-test` (built from `01db051` on 2026-12-08), with
    a snapshot of the owner's schedule, not signed in.
  - `~/.config/com.leccheck.app/rendering.ini` turns pacing on for native builds.
  - Update it with `flutter build linux --release
    --dart-define=API_BASE_URL=https://leccheck-sync.leccheck.workers.dev`, then
    replace its `bundle/`.
  - Delete both to throw them away.
- **The test app:** `cd app && flutter build linux --profile -t
  test_frame_pacing/main.dart`, then `LECCHECK_FRAME_PACING=display
  LECCHECK_CHECK_SECONDS=10 build/linux/x64/profile/bundle/leccheck 2>&1 | grep result`.
  - `LECCHECK_CHECK_BURSTS=1` moves in bursts.
  - `LECCHECK_CHECK_BUILD_MS=N` gives each frame N ms of Dart work.
  - It opens a window, so it's for the owner to run.
- **Headless tools** (nothing opens on the desktop):
  - `scripts/check_linux_frame_pacing.sh`.
  - `scripts/frame_pacing/scroll_test_copy.sh`.
  - `scripts/frame_pacing/virtual_pointer.c`: moves the pointer, or scrolls the wheel with
    `wheel X Y MS N`.
  - Screenshots with `grim` inside the headless sway.
