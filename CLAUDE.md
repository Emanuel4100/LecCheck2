# LecCheck — notes for Claude Code

A lecture-attendance app: Flutter (`app/`, Android + iPhone via AltStore/SideStore +
Linux as a Flatpak + Windows as an Inno Setup setup (experimental), English and
Hebrew/RTL) and a Cloudflare Worker sync server (`server/`, Durable Objects, free plan
only). Tools are pinned in `mise.toml`.

**Start here:** [docs/ROADMAP.md](docs/ROADMAP.md) "Next" has the next release's decided
plan and the to-do list by release; [docs/future/](docs/future/README.md) every feature not
built yet (status, research, plan); [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) has the
commands, the release routine and how to test on a phone; [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
the design; [CHANGELOG.md](CHANGELOG.md) what each beta shipped.

## Working with the owner

- Ask about features and design choices before building (offer options, recommend one);
  plan bigger work first.
- Research and plans for future features go in `docs/future/<feature>/` (PLAN.md +
  RESEARCH.md, status in `docs/future/README.md`), not only in the chat.
- No data loss and free plans are top priorities.
- Ask before pushing tags or publishing releases. With the OK, always tag with
  `scripts/tag_release.sh X.Y.Z-beta` in the foreground (timeout 600000; wait for CI on
  main first, and if it's cut off, `--watch` goes on; it never tags twice), never
  with `git tag`: the owner follows the progress bars it shows. Never print secrets (keystore,
  tokens); pipe them from files into commands.
- Don't open windows on the owner's desktop; render screenshots offscreen (goldens) or
  run the Linux build headless (Xvfb with its own `XDG_*` dirs and `dbus-run-session`).

## Checks

- `cd app && flutter analyze && TZ=Asia/Jerusalem flutter test`. On Windows leave `TZ`
  out (its C runtime reads `Asia/Jerusalem` as UTC and time tests fail); the PC's own zone
  must be Israel. Windows builds: DEVELOPMENT.md, "Building on a Windows PC".
- `flutter test test_screenshots`: phone goldens stay identical unless a screen changed
  on purpose; regenerate with `--update-goldens` and look at the PNGs. Don't commit
  `en_light_semester_form.png` (it changes with today's date).
- `cd server && npm test && npm run typecheck`
- E2E sync: `npx wrangler dev --port 8787` in `server/` (with `DEV_AUTH=1` in `.dev.vars`),
  then `flutter test test_sync --dart-define=API_BASE_URL=http://localhost:8787`.
- After a sync change: `scripts/random_sync_test.sh` (100 random runs, own local server;
  `JOBS=6 … 1000` before a release; a failure prints its seed: `… 1 SEED`).
- Strings: edit `app/lib/l10n/app_en.arb` and `app_he.arb`, then `flutter gen-l10n`. Hebrew
  follows the `hebrew-strings` skill (`.claude/skills/`), checker included.
- Schema changes: `dart run drift_dev make-migrations`, a `stepByStep` step, a test in
  `test/drift`, and defaults in `_Adapter.added` for new synced columns.

## Things learned the hard way

- Riverpod 3 retries a failing provider for ~40 s and reports it as loading: give
  providers whose errors the UI must show `retry: (_, _) => null`.
- On Linux the sign-in is in the keyring through flutter_secure_storage_linux 3.0.3,
  which stores every value in one JSON document under the schema name "%". GNOME Keyring
  without a password drops secrets containing backslashes when it re-reads its file, so
  the session is saved base64-encoded. Upgrading that plugin needs a migration.
- Flutter's Linux engine quits without destroying the window: save state on change or in
  `GApplication::shutdown`, not on "destroy".
- Mouse-only gestures on Week use `supportedDevices: {PointerDeviceKind.mouse}` (so touch
  scrolling isn't stolen) and `DragStartBehavior.down` (so a drag starts where the button
  went down).
- Riverpod 3 pauses a provider nobody listens to: `ref.read(p.future)` of an unwatched
  StreamProvider never completes. Listen while reading.
- The router starts on `/` (a splash) and redirects once semesters load: a dialog opened
  before that goes away with the page. Startup windows wait for `_pastSplash`.
- Flatpak: sandboxes never see `/tmp` or Flatpak's own installation folders, and
  `flatpak run` doesn't pass `FLATPAK_USER_DIR` (use `--env=`). flatpak-builder inside
  the `org.flatpak.Builder` app runs `flatpak` on the host. Hyprland has no Secret
  portal. The portal's first `Update` shows a desktop dialog (answer kept per app:
  `flatpak permission-set flatpak updates com.leccheck.app yes` for tests).
- `flatpak run --env=XDG_DATA_HOME=…` is ignored: Flatpak sets the `XDG_*` folders to
  `~/.var/app/com.leccheck.app` (the owner's real data) after `--env`. A test build run
  in the app's sandbox sets them in a shell inside it (`--command=sh` … `-c 'export …;
  exec …'`).
- GTK 3 on Wayland picks its EGL config without `EGL_RENDERABLE_TYPE` (so OpenGL ES 1),
  and Mesa 26.2.8 has no ES 1 configs: the runner wraps libepoxy's `eglChooseConfig`
  pointer (`fix_gtk_egl_config_requests`). To check a Mesa without a window: count
  configs with `eglChooseConfig` on a Wayland `EGLDisplay`, with and without the bit.
- `FLUTTER_LINUX_RENDERER=software` (the last-resort fallback) aborts with Impeller on:
  the runner turns Impeller off whenever it is set. A Flatpak override with it makes
  beta.25 and older crash.
- Waiting for a process by pid: `kill -0` succeeds on a zombie; check `/proc/PID/stat`.
- Linux above 60 Hz needs two fixes, not one: Flutter's engine has no vsync on Linux
  (fixed 60 Hz timer), and GTK 3's GL path on Wayland paints at most 60/s
  (`FRAME_INTERVAL`). `frame_pacing.cc` patches both through private layouts (FlEngine's
  function table, `GdkFrameTimings`), each checked before use. Experimental: off unless
  Settings → Appearance turned it on (`rendering.ini`, read at start);
  `LECCHECK_FRAME_PACING=display` turns it on for tests. Measure frames *shown*
  (`wp_presentation`), not Flutter's frame timings. After a Flutter upgrade run
  `scripts/check_linux_frame_pacing.sh` (headless sway; `--header` compares the copied
  `embedder.h`). Flutter gives Dart the vsync *target* as the frame time: it must never
  go back. Flutter asks for a vsync tick after every pointer event without drawing:
  count frames made at GTK's paint, not per tick. Headless sway's presented times aren't
  refresh times (no `VSYNC`/`HW_CLOCK` flags): phasing by them made ticks bunch up.
  Busy screens still lose frames (nothing waits for the compositor): see
  docs/future/linux-frame-pacing/, on hold; test with slow frames
  (`LECCHECK_CHECK_BUILD_MS`), not only the trivial test app. Stop a headless test copy
  by killing its `leccheck`, not `run.sh`, or its D-Bus helpers stay with fuse mounts.
- MaterialApp's theme animation (`AnimatedTheme`) rebuilds the whole app on every frame of
  it (half of the frames lost at 100 Hz): `themeAnimationStyle` stays `noAnimation`, and
  `ThemeCrossFade` fades a picture of the old look. `scripts/frame_pacing/theme_switch.sh`
  measures a switch.
- Flutter builds Windows only on Windows: CI's `windows` job builds the setup and
  smoke-tests it. Before pushing runner changes, `scripts/check_windows_runner.sh` (MSVC
  builds with `/W4 /WX`; keep the C++ ASCII-only). `flutter build windows --build-name`
  without `--build-number` leaves the build out of the exe's version (update check reads
  0). Never change the setup's `AppId` or Runner.rc's ProductName, nor add a CompanyName
  (the data folder is `%APPDATA%\LecCheck`).
