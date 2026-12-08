# Linux frame pacing: where it stands, and the plan for 2.4.0-beta

How LecCheck reaches the display's refresh rate on Linux, why busy screens still lose
frames, and how to fix it. Researched on 2026-12-08 with Flutter 3.47.6, GTK 3.24 and
Hyprland 0.57.2 on the owner's 100 Hz monitor. Work stopped there at the owner's request,
and the fix is planned for **2.4.0-beta**. What the runner does today, its switches and
its checks are in [DEVELOPMENT.md](DEVELOPMENT.md) "Smoothness (Linux)".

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

## How a frame reaches the screen

Each frame takes these steps, with the source files and lines they come from:

1. **The tick.** The runner's vsync callback (`frame_pacing.cc` `send_vsync`) answers
   Flutter with the next refresh time. Flutter keeps at most one request open: a second
   one before the answer is folded into it (`shell/common/vsync_waiter.cc`
   `AsyncWaitForVsync`).
2. **The frame starts late.** The engine posts the frame's start to GTK's main thread,
   which runs the UI (Dart) by default (`fl_engine.cc:806`, UI thread policy). Flutter's
   tasks there use `g_timeout_add` in whole milliseconds, plus 1 (`fl_task_runner.cc:118`).
   So a frame starts 1–2 ms after its tick.
3. **Dart builds the frame on GTK's main thread.** The same thread handles input and
   GTK's painting, so while Dart works, nothing else on it runs.
4. **The raster thread draws it** into Flutter's one shared framebuffer
   (`fl_compositor_opengl.cc` `present_layers`). A newer frame replaces an older one GTK
   hasn't painted yet.
5. **The redraw request waits behind everything else.** The raster thread asks for a
   redraw with `g_idle_add` (`fl_view_renderer.cc:247`), the lowest priority: below
   Flutter's tasks (`G_PRIORITY_DEFAULT`) and GTK's painting (`GDK_PRIORITY_REDRAW`).
6. **GTK paints on its own beat** (`gdkframeclockidle.c` `maybe_start_idle`; after a
   paint, `min_next_frame_time` is the start of GTK's next cycle). The beat is the
   `refresh_interval` the runner writes, half the display's interval, so a ready frame
   can wait up to 5 ms at 100 Hz. Pointer motion alone doesn't start a paint: it only
   flushes events (`gdkevents.c:316`).
7. **GTK draws with `gdk_cairo_draw_from_gl`, and `eglSwapBuffers` commits** the buffer
   to the compositor. GTK sets swap interval 0, so nothing waits for the compositor.
8. **Hyprland takes one frame per refresh.**
   - Hyprland renders when the display signals a new frame, right after each refresh
     (`MonitorFrameScheduler.cpp` `onFrame` → `renderMonitor`). The owner's
     `render:new_render_scheduling` is off, the default.
   - It uses each window's newest committed buffer and sends that window "frame taken"
     (`wl_surface.frame` done, from `presentFeedback` in `protocols/core/Compositor.cpp`).
   - The result reaches the display at the next refresh.
   - A buffer committed while the previous one is still unused replaces it, and the
     replaced one's presentation feedback is reported discarded (`SSurfaceState::updateFrom`
     in `protocols/types/SurfaceState.cpp`).
   - Its presented times carry `VSYNC` and `HW_CLOCK` (`PresentationTime.cpp`, Aquamarine's
     `DRM.cpp`), so the runner's phase follows them.

**Why frames get lost.** The time from tick to commit is about 1–2 ms (step 2), plus
Dart's build, plus the raster, plus waiting behind Dart work (step 5), plus 0–5 ms in
GTK (step 6). Hyprland takes a frame once every 10 ms. When a frame needs more than one
refresh, it reaches Hyprland in the same refresh as the next one: Hyprland throws one
away, and the screen shows the same picture twice. Nothing in the chain makes LecCheck
wait for Hyprland, so the next tick starts on time regardless.

**Why the test app shows nothing lost and Week does.** The test app's frames take almost
no work, so steps 3–5 are near zero and every frame arrives within a refresh. Week's
frames are real work (layout, text, a 2560×1080 window at scale 1.25), and about 1 in 11
is late.

**Why Windows doesn't have this.** Windows queues a late frame for the next refresh
instead of replacing it.

## What was measured

Owner's monitor: Hyprland, 2560×1080 at 100 Hz, scale 1.25, VRR off. Headless: sway at
"100 Hz" (it reports no refresh times, and its timer runs at about 99 Hz).

| Build and case | Result |
|---|---|
| Owner, test build before 2.2.1-beta, real app scrolling | 94 fps on screen, "5.9% repeated", 334 discarded |
| Owner, 2.2.1-beta test app, steady animation, 10 s | 99.7 and 99.5 shown of 100 made, 24 and 48 discarded |
| Owner, 2.2.1-beta Flatpak, real app scrolling Week with the mouse | 90.2 of 97.2 (7.2% lost) |
| Owner, `01db051` test app, `LECCHECK_CHECK_BURSTS=1`, 10 s | 86.4 of 86.4, 0 lost, 0 discarded |
| Owner, `01db051` test copy (native), scrolling Week | 89.4 of 97.9 (8.8% lost); discarded not read |
| Headless, `01db051` test copy, wheel on Today (`scroll_test_copy.sh`) | about 98.6 of 100, 2–3 discarded every 2 s |
| Headless, `01db051` test app, separate UI thread, 0 ms build | 98.8 of 100 (before `01db051`: 98.7 shown of 122–131 made, 120–163 discarded) |
| Headless, before `01db051`, bursts with a pointer moving | 83.9 of 98.9 "15% lost", 0 discarded (counting ticks that drew nothing) |

The owner's real-app runs and the headless ones disagree. Headless sway doesn't take
frames at real refresh times, and its window is a smaller 1280×800 at scale 1.

## Not known yet

- **Whether the 8.8% are frames Hyprland threw away.** The model above says yes, but the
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
it on Linux (sources below).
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
  `LECCHECK_UI_THREAD=separate` today), and it removes steps 3 and 5's waiting.
- But every plugin's calls then cross threads (the keyring sign-in, notifications, file
  pickers, URL launching), and Flutter made the merged thread its default for a reason.
- Ask the owner first, and test every Linux feature.

**Alternatives looked at:**
- **Hyprland's `wp_fifo_v1`** (`protocols/Fifo.cpp`): it would queue frames instead of
  replacing them, but each queued frame adds a refresh of delay, and Mutter and KWin
  support differs. Not instead of step 1.
- **`wp_commit_timing_v1`** (`CommitTiming.cpp`) is for showing a frame at a given time,
  not needed here.
- **Waiting for upstream:** Flutter's draft Impeller Vulkan subsurface PR, or a GTK 4
  port. Neither is close, and in a contributor's test of the subsurface draft the window
  still committed only 48 times a second (#183703).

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

## Sources

- [flutter/flutter#183703](https://github.com/flutter/flutter/issues/183703): the
  upstream issue, with a contributor's walk through GTK 3's GL path and a reproducer
  without Flutter.
- [Flutter maintainer on #49757](https://github.com/flutter/flutter/issues/49757#issuecomment-2748523646):
  pace by Wayland frame callbacks once Flutter controls presenting.
- [flutter/flutter#189584](https://github.com/flutter/flutter/pull/189584): the draft
  Impeller Vulkan backend presenting into a `wl_subsurface`.
- [wayland-devel, "wp_presentation vs wl_surface_frame"](https://lists.freedesktop.org/archives/wayland-devel/2022-May/042195.html):
  Chromium uses both, and waits for the frame callback.
- [Chromium: BeginFrameSource for Wayland](https://groups.google.com/a/chromium.org/g/ozone-reviews/c/cMues2Pj5Ps).
- [Mozilla bug 1542808](https://bugzilla.mozilla.org/show_bug.cgi?id=1542808): frame
  callbacks as Firefox's vsync source on Wayland.
- **Source read:**
  - Flutter 3.47.6 `engine/src/flutter/shell/platform/linux/` (`fl_view_renderer.cc`,
    `fl_compositor_opengl.cc`, `fl_task_runner.cc`, `fl_engine.cc`) and
    `shell/common/vsync_waiter.cc`.
  - GTK 3.24 `gdk/gdkframeclockidle.c` and `gdk/gdkevents.c`.
  - Hyprland v0.57.2 `src/output/MonitorFrameScheduler.cpp`, `src/render/Renderer.cpp`,
    `src/protocols/core/Compositor.cpp`, `src/protocols/types/SurfaceState.cpp` and
    `src/protocols/PresentationTime.cpp`.
  - Aquamarine `src/backend/drm/DRM.cpp`.
