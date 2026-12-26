# Development

## Toolchain

Versions are pinned in [`mise.toml`](../mise.toml): Flutter 3.47.6, Temurin JDK 21,
Node 22, ninja. With [mise](https://mise.jdx.dev) installed:

```bash
mise install
```

Other requirements:

- **Linux builds**: clang, cmake, pkg-config, GTK 3 and libsecret development files
  (Arch: `base-devel gtk3 libsecret`; Ubuntu: `libgtk-3-dev libsecret-1-dev`).
  `scripts/check_linux_frame_pacing.sh` also needs sway and Xvfb (Arch: `sway
  xorg-server-xvfb`). After changing Flutter's version, run it ("Smoothness (Linux)").
- **Android builds**: the Android SDK in `~/Android/Sdk` (`mise.toml` sets
  `ANDROID_HOME`). Gradle downloads the NDK and other pieces on the first build.
- **iOS builds**: macOS with Xcode — or let the release workflow build the IPA.
- **Windows builds**: Windows with Visual Studio's C++ tools — Flutter can't build Windows
  apps anywhere else, so CI builds them (see [Windows](#windows) below).

## Repository layout

```
app/                      Flutter app
  lib/domain/             pure Dart domain logic (engine, stats, requirements, reminders)
  lib/core/               database, sync, auth, notifications, widget, backup, icons
  lib/app/                providers, router, shell, theme, formatting, controllers
  lib/features/           screens
  lib/l10n/               app_en.arb, app_he.arb (+ generated gen/)
  test/                   unit + widget tests (run in CI)
  test_screenshots/       offscreen screenshot renders (goldens/)
  test_sync/              sync tests against a local Worker (two devices; sign-in with a
                          guest's data; random runs)
  android/…/widget/       Jetpack Glance home-screen widget (Kotlin)
  linux/flatpak/          the Flatpak manifest and the repository's public key
  windows/runner/         the Windows window (one instance, its place, title bar theme)
  windows/installer/      the Windows setup (Inno Setup)
  third_party/            a stand-in for desktop_webview_window (no WebKitGTK)
server/                   Cloudflare Worker sync server (TypeScript) — see server/README.md
design/                   icon and logo sources — see design/README.md
website/                  the website on GitHub Pages (see "Website" below)
scripts/                  release helpers: update_manifest.py, flatpak_site.py,
                          build_site.py, metainfo_releases.py, altstore_source.py,
                          windows_build.ps1, windows_smoke_test.ps1, check_windows_runner.sh
.github/workflows/        ci.yml, release.yml, pages.yml, deploy-server.yml
```

## Everyday commands (from `app/`)

```bash
flutter run -d linux                                  # or -d <android device>
flutter analyze
TZ=Asia/Jerusalem flutter test                        # unit + widget tests
flutter test test_screenshots --update-goldens        # re-render screen previews
```

With sync against a local server (see [server/README.md](../server/README.md)):

```bash
flutter run -d linux --dart-define=API_BASE_URL=http://localhost:8787 --dart-define=DEV_AUTH=true
flutter test test_sync --dart-define=API_BASE_URL=http://localhost:8787
```

After a change to sync, also the random sync test (from the repository's root). It starts
its own local server, and prints the seed of a run that fails:

```bash
scripts/random_sync_test.sh            # 100 runs with new seeds, about a minute
JOBS=6 scripts/random_sync_test.sh 1000   # before a release, about 4 minutes
scripts/random_sync_test.sh 1 48213    # seed 48213 again, with its list of events
```

The same seed gives the same events in the same order. The devices still race each other
like real ones, so a rare failure may need a few tries.

Server (from `server/`): `npm test`, `npm run typecheck`, `npx wrangler dev`.

## Common changes

### Add or change a string

1. Add the key to `lib/l10n/app_en.arb` **and** `lib/l10n/app_he.arb` (use ICU plurals
   with `=1`, `=2` and `other` for Hebrew).
2. Run `flutter gen-l10n` (also runs automatically on `flutter run`).
3. Use it as `AppLocalizations.of(context).yourKey`.

### Change the database schema

1. Edit `lib/core/db/tables.dart`. Add new columns at the end of the table (upgraded
   databases append them there) and give them a default.
2. Bump `schemaVersion` in `app_database.dart`.
3. Regenerate: `dart run build_runner build --delete-conflicting-outputs`, then
   `dart run drift_dev make-migrations`. It saves the new schema in `drift_schemas/` and
   regenerates `app_database.steps.dart` and the test helpers in `test/drift/`.
4. Add the `fromNToN+1` step to `stepByStep` in `app_database.dart`, and extend
   `test/drift/leccheck/migration_test.dart`: it checks every upgrade path against the
   saved schemas and that existing rows survive.
5. A new column in a synced table: add its default to the adapter's `added` map in
   `schedule_repository.dart`. Rows synced by older app versions, and older backups and
   automatic backups, don't have it and must still load. Older app versions ignore fields
   they don't know.
6. A new column in `session_overrides` (a per-class field): give it two sample values in
   `_samples` of `test/core/class_fields_test.dart`, which fails until it has them. Its
   tests then check the field survives every change that moves classes (the course
   editor's "All weeks" and "From this week on", dragging on Week and Undo, a move onto a
   record that's empty or has its own values, a one-week move) and reaches another device.
   A column whose default isn't `null` or `''` (a bool, a number) needs its own case in
   the merge of `_moveHistory`, as `excluded` has.
7. A new synced table: add it to `SYNCED_TABLES` in `server/src/protocol.ts` and to the
   repository's adapters. The server stores rows as JSON, so new columns need no server
   change.

### Add or change an icon

Edit or add an SVG in `design/icons/` (24px grid, 2px round strokes), then:

```bash
uv run --with picosvg --with fonttools python design/build_icons.py
```

Reference it through `LecIcons` (`lib/core/icons/lec_icons.dart`).

### Change the app icon or splash

Edit `design/app-icon/*.svg`, export PNGs into `app/assets/branding/` (see
[design/README.md](../design/README.md)), then:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
python3 ../design/make_windows_icon.py   # the Windows .ico (16 to 256 px)
```

## Testing on a real phone

Turn on developer mode (**Settings → About → Version** 7 times) and open **Settings →
Developer → Developer tools**:

- **Notifications**: whether they're set up (and the error if not), permission, channels
  turned off, exact alarms, time zone, what's scheduled, and how much of it still has an
  alarm in the system. Show one now, schedule one in a minute, or an after-class reminder
  in a minute. Go to the home screen before it arrives (don't swipe LecCheck away: some
  phones, e.g. Xiaomi, force-stop it, and a force stop drops every alarm until the app
  is opened again), press a button, then check the session and the log. Its buttons mark
  the latest session that needs marking; if none does, they only log. Check permission
  first: when Android blocks LecCheck's notifications, nothing appears at all (Today
  shows a warning while reminders are on).
- **Sync**: state, cursor, dataset, clock correction; **Sync now**; **Pretend the server
  is busy** for 2 minutes. Account then shows "Sync paused until…", and sync resumes by
  itself.
- **Data**: database and automatic backup sizes (Android backs up 25 MB per app),
  `PRAGMA quick_check`.
- **This device**: Android version, battery optimization, screen, time zone. A button
  opens LecCheck's system settings (notifications, alarms, battery).
- **Log**: errors (`debugPrint`, uncaught errors) and what notification and widget
  buttons did in the background (`core/dev/dev_log.dart`, kept in `dev_log.txt`,
  64 KB at most, left out of Android's backup). **Copy diagnostics** copies all of it.

Android's backup (needs `adb`, from `~/Android/Sdk/platform-tools`):

```bash
adb shell bmgr backupnow com.leccheck.app   # back up now (the phone must be signed in to Google)
adb uninstall com.leccheck.app              # export a backup first: this deletes the app's data
adb install LecCheck-…-android-arm64.apk    # the same signing key; the data comes back
```

After the restore, sign in again (the sign-in token isn't backed up).

## A separate test copy on Linux

**On made-up data**, with nothing of yours: `scripts/fake_data_copy.sh [FOLDER]
[--english] [--reset]` builds this checkout (versioned `X.Y.Z-dev.<commit>`) into
`~/.local/share/leccheck-fake` with a new database from `app/test_fake_data/seed.dart`: a
semester that started 9 weeks ago, five courses, marks (the last 4 left for Needs
marking), subjects, notes, links (example.com), a day off, and a canceled and a moved
class, in Hebrew with LecCheck in Hebrew unless `--english`. The build has no sync server
and no update check. Start it with its `run.sh` (below); run the script again to update
the bundle and keep the data, `--reset` for new data around today (the old data stays as
`data.old-<time>`).

To try a build with your own schedule without touching the installed LecCheck, its
sign-ins or your account (how Panopto recordings were first tried, 2026-11-16):

```bash
T=~/.local/share/leccheck-test
cd app && flutter build linux --release \
  --dart-define=API_BASE_URL=https://leccheck-sync.leccheck.workers.dev
mkdir -p "$T/data/com.leccheck.app" && cp -r build/linux/x64/release/bundle "$T/bundle"
# A snapshot of the Flatpak's data (read only), and its settings without sync.* keys:
SRC=~/.var/app/com.leccheck.app/data/com.leccheck.app
sqlite3 -readonly "$SRC/leccheck.sqlite" ".backup '$T/data/com.leccheck.app/leccheck.sqlite'"
```

Copy `shared_preferences.json` keeping only `appearance.*`, `semester.*`, `week.*`,
`hint.*` and `dev.*`: the `sync.*` keys attach the account. Then `$T/run.sh`:

```bash
#!/usr/bin/env bash
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
export XDG_DATA_HOME="$here/data" XDG_CACHE_HOME="$here/cache" XDG_STATE_HOME="$here/state"
# Still find the browser's launcher (sign-ins open it).
export XDG_DATA_DIRS="$HOME/.local/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME"
exec dbus-run-session -- bash -c '
  # A keyring of its own (data/keyrings). An empty password would make the first save
  # ask for one in a window that cannot open here, so it has a fixed one.
  eval "$(printf "leccheck-test" | gnome-keyring-daemon --unlock --components=secrets)" >/dev/null
  exec "$1/bundle/leccheck"
' _ "$here"
```

- Its own D-Bus session keeps it apart from the installed app (which would otherwise just
  be brought to the front) and gives it its own keyring: not signed in to sync, so
  nothing reaches the account. Don't sign in to sync there: it would merge into the
  account.
- No apostrophes inside the single-quoted `bash -c` block.
- Sign-ins open the normal browser: Omarchy hands the link to a running Chromium-based
  browser through its profile's socket, or starts it as a systemd user service with the
  normal session, so the test keyring never reaches the browser.
- Replace `bundle/` to update it (restart the copy); delete the folder to throw it away.
- To check a build without a window: run it on a copy of the folder under
  `xvfb-run -a` with `GDK_BACKEND=x11`, without `data/keyrings` (so no sign-in is used
  or rotated), and read `data/com.leccheck.app/dev_log.txt`: it must say "Sign-in: none
  saved". Start `dbus-run-session` itself with the copy's `XDG_DATA_HOME`, an
  `XDG_RUNTIME_DIR` of its own and no `WAYLAND_DISPLAY`, and the keyring inside it as
  `run.sh` does: otherwise the session's keyring opens `~/.local/share/keyrings`, the
  real sign-in (found 2026-12-21, when a check wrote the real keyring file). Xvfb here
  draws only with `FLUTTER_LINUX_RENDERER=software`; `import -window root` takes a
  screenshot.

## Code style

- `flutter analyze` must be clean; format with `dart format`.
- Domain code (`lib/domain`) stays pure Dart and fully unit-tested.
- Writes go through `ScheduleRepository`; widgets watch the narrowest provider they can.
- No network or heavy work before the first frame.
- Directional layout only (`EdgeInsetsDirectional`, `AlignmentDirectional`) for RTL.

## CI and releases

| Workflow | Trigger | Does |
|---|---|---|
| `ci.yml` | push to main, PRs | analyze + test the app, typecheck + test the server, check generated Drift code, build Linux, build the Windows setup and smoke-test it (artifact `windows-setup`), test and build the website |
| `deploy-server.yml` | push to main touching `server/`, manual, and every release | test, deploy, smoke-test, roll back on failure (see below) |
| `server-health.yml` | every 6 hours, manual | deep health check of the live server; a failure emails you |
| `release.yml` | tag `v*` | signed Android APKs, unsigned iOS IPA, the Windows setup, AltStore source → GitHub Release, after the server for that commit is live; the Linux Flatpak's GPG-signed repository (artifact `flatpak-site-<tag>`), which `pages.yml` puts on GitHub Pages; then `altstore-source.json` and `update.json` (the apps' update check) on the `altstore` branch |
| `pages.yml` | push to main touching `website/`, every release, manual, monthly | the website with the newest release's Flatpak repository → GitHub Pages (see "Website") |

To release: bump `version:` in `app/pubspec.yaml`, then always tag with
`scripts/tag_release.sh X.Y.Z-beta` (step 4 below), never with `git tag` and `git push --tags`.
Required secrets and variables are listed in [SETUP.md](SETUP.md).

### Release routine

1. Work lands in focused commits ("App: …", "Linux: …", "Server: …"), with the
   changes listed under `## Unreleased` in `CHANGELOG.md` as they happen. That section
   becomes the GitHub release notes and the update window's What's new: it can render
   `- ` items, `**bold**` and `### ` headings (not nested lists).
2. A last commit, "Prepare the vX pre-release": `version: X.Y.Z+N` in
   `app/pubspec.yaml` (the build number **must** go up: Android, AltStore and the update
   check compare it), the CHANGELOG heading `## X.Y.Z-beta — YYYY-MM-DD`, a "Done"
   entry in `docs/ROADMAP.md`, and `python3 scripts/metainfo_releases.py` (the Linux
   metainfo's release notes; the release workflow runs it again anyway).
   **Version numbers** (since 2.1.0-beta; before it, `2.0.0-beta.N`): `2.feature.fix`.
   The middle number goes up for new features and redesigns (`2.2.0`), the last for a
   release of fixes only (`2.1.1`). Keep three numbers: iPhone allows no more, and Flutter
   needs a semver name (anything else falls back to 1.0.0, and the Windows update check
   then reads build 0). The `-beta` label keeps updates on the beta channel (the update
   check and `update.json` look for a "-"); a stable release drops it.
3. Before tagging: `flutter analyze`, `TZ=Asia/Jerusalem flutter test`,
   `flutter test test_screenshots` (only intended goldens change; don't commit
   `en_light_semester_form.png`, it depends on today's date), and the E2E sync tests when
   sync changed. Deploy the server first only if `server/` changed (pushing main does it).
4. Push main, then `scripts/tag_release.sh X.Y.Z-beta`, best in a terminal window of its
   own: it redraws one list of stages, with a bar and the time left for the whole release
   and a bar for every job (estimates, from the last three successful runs).
   - It checks that main is clean and the same as GitHub's, that the pubspec and the
     CHANGELOG heading have the version and that the tag is new; then it waits for CI on
     that commit, and tags nothing unless it passed.
   - It pushes the annotated tag (`vX.Y.Z-beta`, "LecCheck X.Y.Z-beta"), follows the
     Release run, and checks what was published: the release's files, `update.json`'s
     version, build, sizes and sha256s, the iPhone source's build, and that
     `leccheck.flatpakref` opens. A desktop notification says how it ended, or that a
     build failed.
   - `--dry-run`: everything up to the tag. `--watch`: follow a tag that is already pushed
     (after Ctrl+C or a closed terminal; the release goes on on GitHub without it).
     `--replay`: play a past release again in 40 seconds, to see or try the script.
   - After changing it: `python3 scripts/test_tag_release.py` (a throwaway repository and
     no GitHub).

   To try every build first (the Flatpak too) without publishing anything, run the
   Release workflow by hand on main: `gh workflow run release.yml --ref main`.
   `python3 scripts/watch_run.py` follows the latest Release run, or any run by its id.
5. After the Release workflow: the arm64 APK's versionCode is 2000 + N and it carries the
   release certificate (`aapt2 dump badging`, `apksigner verify --print-certs`);
   `update.json` on the `altstore` branch has the new version and build with sha256s and
   sizes matching the release's assets, and `flatpakref`; `altstore-source.json` has the
   new build; `flatpak remote-info leccheck com.leccheck.app` shows the new version;
   the release has `LecCheck-<version>-windows-setup.exe`, and `update.json`'s `windows`
   sha256 matches it; the website shows the new version under its download button.

**Trying the Flatpak on your own Linux PC**: the manifest is
`app/linux/flatpak/com.leccheck.app.yml`. It packages the release bundle, so build that
first, then build and install the Flatpak with
[flatpak-builder](https://docs.flatpak.org/en/latest/flatpak-builder.html) (as a Flatpak
itself, with the SDK, about 1 GB):

```bash
flatpak install --user flathub org.flatpak.Builder org.freedesktop.Sdk//26.08
cd app
flutter build linux --release --dart-define=API_BASE_URL=<your Worker URL> \
  --build-name=2.0.0-beta.N --build-number=<previous build>
flatpak run org.flatpak.Builder --user --install --force-clean \
  --default-branch=test build-flatpak linux/flatpak/com.leccheck.app.yml
flatpak run com.leccheck.app//test
```

A build with the *previous* build number still sees the real release in the update window.
Its data is in `~/.var/app/com.leccheck.app` like the real Flatpak's.

## Website

https://emanuel4100.github.io/LecCheck2/ is one plain page: `website/index.html`,
`style.css` and `main.js`, with no framework or build tools. Its download buttons read
`update.json` on the `altstore` branch (the apps' update check), so a release updates them
with nothing to rebuild: `stable` once there is one, otherwise `beta`. The big button
picks the visitor's platform; iPhone and Mac visitors are told it isn't there yet. The
screenshots are app goldens (`en_light_*`, `en_dark_*`, `desktop_week`,
`desktop_dark_week`), which `scripts/build_site.py` copies in.

Preview it:

```bash
python3 scripts/build_site.py /tmp/leccheck-site && python3 -m http.server -d /tmp/leccheck-site
node --test website/main.test.js     # platform detection, sizes, dates
```

**Publishing.** GitHub Pages holds one site per repository, and this one also serves the
Flatpak repository that installed Flatpaks update from (`repo/`, `leccheck.flatpakref`,
`screenshots/` for the metainfo). Only `pages.yml` deploys it: it takes the newest
release's Flatpak files (the artifact `flatpak-site-<tag>`) and the website from main,
and `build_site.py` refuses to replace a Flatpak file with a website one. It runs when
`website/` changes on main, when a release starts it (the release waits for it before
writing `update.json`, so the Flatpak repository is live first), by hand, and monthly.
Each run uploads the Flatpak files again, because artifacts last 90 days: if the site
isn't published for 90 days (the monthly run stopped, say), `pages.yml` fails and asks
for a release. A release from before the website (2.0.0-beta.22 and older) never kept its
Flatpak files: then `pages.yml` leaves the live site as it is, with a notice.

## Windows

Flutter builds Windows apps only on Windows, so the Windows build comes from CI (or a
Windows PC, see [Building on a Windows PC](#building-on-a-windows-pc)):

- **Test builds**: every push to main runs CI's `windows` job. It builds the setup
  (`scripts/windows_build.ps1`, version `2.0.0-ci.<run>` with pubspec's build number), then
  `scripts/windows_smoke_test.ps1` installs it on the runner, starts LecCheck, checks it
  keeps running and that a second start leaves one, closes it (the window's place must be
  saved), and uninstalls it (the data must stay). Get the setup from the run's
  **windows-setup** artifact (`gh run download <run-id> -n windows-setup`, or the run's
  page on GitHub); **windows-smoke** has the screenshots, the setup's log and LecCheck's
  own log.
- **Before pushing runner changes**: `scripts/check_windows_runner.sh` parses
  `app/windows/runner` with clang against Flutter's and MinGW's Windows headers, warnings
  as errors (MSVC builds it with `/W4 /WX`). Keep the runner's C++ files ASCII-only.
- **The setup** (`app/windows/installer/leccheck.iss`, Inno Setup 6) installs for the
  current user in `%LOCALAPPDATA%\Programs\LecCheck`, without admin rights. Never change its
  `AppId`, Runner.rc's ProductName, or add a CompanyName: the data is in
  `%APPDATA%\LecCheck` (path_provider builds it from those), with the window's place in
  `window.ini` beside it; downloaded updates go to `%LOCALAPPDATA%\LecCheck\updates`.
  Uninstalling keeps the data unless the person uninstalling answers **Yes** to deleting
  it (No is the default; a silent uninstall never asks or deletes). Started by hand, the
  setup and the uninstaller close an open LecCheck themselves (`WM_CLOSE` to its window)
  and ask only if it hasn't closed after 10 s. Installed apps shows the publisher
  "LecCheck" (`AppPublisher`, safe to change, unlike `AppId`). The wizard's images come
  from `design/make_installer_images.ps1`.
- **Not signed** yet: Windows' SmartScreen asks once (**More info → Run anyway**). Updates
  from inside the app aren't asked about (the app downloads the file itself).

### Testing on Windows

On a Windows PC, with a test setup from CI or a release:

1. Run the setup (SmartScreen: **More info → Run anyway**); LecCheck is in the Start menu.
2. Sign in with Google (the browser opens and comes back to LecCheck), and check that sync
   brings the phone's semesters; mark a session and see it on the phone.
3. Hebrew (right to left), dark mode: the title bar follows LecCheck's theme.
4. Move, resize and maximize the window, close it and open it again: same place. Start
   LecCheck a second time: the first window comes forward.
5. Settings → Data: export a backup and import it; Panopto pairing, if used.
6. Settings → Reminders says they aren't on Windows yet.
7. Uninstall (Settings → Apps) and answer **No** to deleting the data, then install again:
   the data is still there. Running the setup while LecCheck is open closes it.
8. Updates: install a setup with an older build than the latest release, then **Update**
   in the update window: it downloads and checks the setup, **Restart** closes LecCheck,
   "Updating LecCheck…" shows for a moment, no setup window shows, and the new version
   opens a few seconds later saying "Updated to …". Settings → Developer → the log
   says "Windows setup: the update was installed".

### Building on a Windows PC

CI is enough for releases, but a Windows PC can build and test too (done on 2026-11-18):

- **Once**: Windows **Developer Mode** on (Flutter's plugin symlinks need it), Visual
  Studio 2022 with "Desktop development with C++", then `mise trust` and
  `mise install flutter node` (Java and ninja are only for Android and Linux). Inno Setup
  for this user, no admin: `winget install JRSoftware.InnoSetup --scope user` (it lands in
  `%LOCALAPPDATA%\Programs\Inno Setup 6`, which isn't on PATH).
- **Checks**: `flutter analyze` and `flutter test` **without** `TZ`: Windows' C runtime
  reads `TZ=Asia/Jerusalem` as UTC, and three time tests fail. The PC's own time zone
  must be Israel's.
- **Don't run `flutter test` and `flutter build` at once**: the tests keep
  `build\native_assets\windows\sqlite3.dll` open and the build fails to replace it.
- **The setup**: put mise's Flutter and Inno Setup on PATH and run the script itself:

  ```powershell
  $env:PATH = "$(mise where flutter)\bin;$env:LOCALAPPDATA\Programs\Inno Setup 6;$env:PATH"
  .\scripts\windows_build.ps1 -BuildName 2.0.0-beta.90 -BuildNumber 900 -DartDefine $defines
  ```

  Not through `mise exec -- pwsh -File …`: the `-DartDefine` values arrive as literal text
  (the app then looked for updates at `$u/update.json`).

#### Testing an update locally

The whole update path, with nothing published (verified 2026-11-18, beta.90 → beta.91).
The app takes its manifest address and public key from `UPDATE_URL` and
`UPDATE_PUBLIC_KEY`, and downloads update files only from **https** links.

1. Back up `%APPDATA%\LecCheck`: the test builds use your real data.
2. A throwaway key (Git's openssl):
   `openssl genpkey -algorithm ed25519 -out test.pem`, and its public half for the app:
   `openssl pkey -in test.pem -pubout -outform DER | tail -c 32 | base64`.
3. Serve a folder and give it an https address:
   `python -m http.server 8765 --bind 127.0.0.1 --directory serve` and
   `cloudflared tunnel --url http://127.0.0.1:8765` (a random `trycloudflare.com` address).
4. Build two setups (above) with
   `-DartDefine "UPDATE_URL=https://<tunnel>/update.json","UPDATE_PUBLIC_KEY=<key>"`: an
   older build number and a newer one. Put the newer setup in the served folder.
5. `serve/update.json`: a `beta` entry with `version`, `build`, `date`, `notesUrl`, `notes`,
   `windows` (the setup's https link) and its `sha256` and `size` under `"windows"` (see
   `scripts/update_manifest.py`). Sign the exact bytes:
   `openssl pkeyutl -sign -rawin -inkey test.pem -in update.json | base64 -w0 > update.json.sig`.
6. Install the older setup (`/VERYSILENT`), open LecCheck: the update window offers the
   newer one. **Update**, **Restart**: the new version opens and the log says "Windows
   setup: the update was installed".
7. Stop the tunnel, and install a CI or release setup again (the test builds only look at
   the tunnel).

## Server deploys

Deploy through GitHub, not with `npx wrangler deploy` from a laptop:
`deploy-server.yml` stamps the version (`SERVER_REV`, the last commit that changed
`server/`), which is how it knows what's live.

1. **verify**: typecheck, tests, and a dry-run bundle. Nothing is uploaded if they fail.
2. **plan**: `GET /v1/health` reports the live `rev`. The same rev means nothing to do (so
   releases can call the workflow for free). If `server/wrangler.jsonc` changed since the
   live rev, or the live rev is unknown, the deploy runs in the `production-approval`
   environment and waits for you: Cloudflare can't roll back across binding or Durable
   Object class changes.
3. **deploy**: `wrangler deploy --var SERVER_REV:<rev>`, then
   `scripts/server-smoke-test.sh`. It waits until `/v1/health` reports the new rev, then
   checks `/v1/health/deep` (secrets present, `DEV_AUTH` off, a Durable Object write and
   read), the public pages, and that sync without a token gets 401. If that fails, it
   runs `wrangler rollback` to the version that was live before and fails the run, so
   GitHub emails you.

Worker versions can't be tried before they take traffic: Cloudflare gives no preview
URLs to Workers with Durable Objects. That's why the tests run against the real
`workerd` runtime (`@cloudflare/vitest-pool-workers`) first.

**Runbook**

- *Roll back by hand*: `cd server && npx wrangler deployments list` shows the versions;
  `npx wrangler rollback <version-id> -m "why"`. Then fix the code on main: the next
  deploy replaces the rolled-back version.
- *Check the live server*: `HEALTH_TOKEN=… scripts/server-smoke-test.sh <url>`.
- *Rotate a secret*: `npx wrangler secret put NAME` takes effect at once (it creates a new
  version). Rotating `JWT_SECRET` signs every device out. For `HEALTH_TOKEN`, set the
  Worker secret and the GitHub secret to the same new value.
- *Require a newer app*: set `MIN_APP_BUILD` (a var in `wrangler.jsonc`, or a secret)
  to a build number. Older apps then get `upgrade_required` instead of syncing; apps
  before 2.0.0-beta.5 don't send their build, so they count as older. Android's per-ABI
  APKs report 1000 × ABI + build (2038 for build 38), and the server counts them as their
  pubspec build. Live-sync connections stay open through the deploy that sets it, so an
  app that connected before is refused at its next push. `lcmon` shows who was refused
  (`upgrade_required` and the other reasons) in its usage events.

## Update notice

`update.json` on the `altstore` branch has a `beta` and a `stable` channel
(`scripts/update_manifest.py`): betas update `beta`, stable releases both. The apps read
it at every start, and at most once a day when the app comes back
(`app/update_controller.dart`). To try the notice, serve a manifest
with a higher build and point a build at it:
`flutter run --dart-define=UPDATE_URL=http://<your-ip>:8000/update.json`. Android's
per-ABI APKs report 1000 × ABI + build as their version code; `installedBuild()` undoes
that.

Each entry also has the files' SHA-256 (`sha256`, from 2.0.0-beta.8 on), their sizes
(`size`, from 2.0.0-beta.15) and, for releases in the Flatpak repository, `flatpakref`.
From 2.3.0-beta on, `previous` lists up to 19 earlier releases (`version`, `build`,
`notes`, newest first) from CHANGELOG.md's `## <version> — <date>` sections, with each
build read from its tag (the `publish` job checks out every tag; a version without a tag
is left out with a warning). The app keeps the ones newer than the installed build (on
the stable channel only stable ones): someone several versions behind sees "What's new
since your version", each version under its own heading; with one new version the window
is as before. Apps before 2.3.0-beta ignore the key, so a build-37 app updating to 2.3.0
still sees only 2.3.0's notes.
With a hash, the card's **Update** installs the release from inside the app:

- **Android**: it downloads the APK into `cache/updates`, checks the hash, and opens
  Android's installer through a FileProvider (`installApk` on the device channel,
  `REQUEST_INSTALL_PACKAGES`). Android asks once to allow "Install unknown apps", and
  refuses an APK not signed with the release key. An arm64 phone always gets the arm64
  APK, whose version codes are higher than the universal one's.
- **Flatpak**: the release must have `flatpakref`. The Flatpak portal
  (`org.freedesktop.portal.Flatpak`) installs it: `CreateUpdateMonitor`, then `Update`,
  whose `Progress` signals the window shows; Flatpak checks the repository's GPG
  signature. The first time, the desktop asks whether LecCheck may update itself (the
  answer is kept in the permission store: `flatpak permission-show com.leccheck.app`).
  **Restart** asks the portal to `Spawn` the latest version with `--after-update`, and the
  runner waits until the old instance has given up the D-Bus name.
- **`install.sh` installs** (the tarball, until 2.0.0-beta.15): no updates, **Move to the
  Flatpak** instead (`MoveController`, `TarballInstall`).
- **Windows** (2.0.0-beta.22 on): only a LecCheck its setup installed (`unins000.exe`
  beside it, `WindowsInstall.setupDir`). It downloads the release's setup (`windows` in
  `update.json`) into the updates folder and checks the hash; **Restart** starts it with
  `/VERYSILENT /NORESTART /RELAUNCH=1 /LOG=…` and quits. The setup shows no window
  (only an error's message), waits up to 30 s for the app's mutex, installs, and opens
  the new version; the next start puts the setup's log in
  Settings → Developer when it failed. Restart (Windows and Flatpak) first covers the
  window with "Updating LecCheck…" (`updateClosingProvider`, 1.2 s) and saves the release
  it installs (`update.installing.*`); the next start compares the running build with it
  (`takeInstalled`) and shows "Updated to …" with What's new, or that it didn't install. Other copies get **Download**.

Without a hash (older manifests, other Linux builds), **Download** opens the browser as
before. To try **Update** for real, point a build with a lower build number at a test
manifest signed with your own key, and let that build trust the key
(`UPDATE_PUBLIC_KEY`; release builds never set it):

```bash
(umask 077 && openssl genpkey -algorithm ed25519 -out test-key.pem)
PUB=$(openssl pkey -in test-key.pem -pubout -outform DER | tail -c 32 | base64 -w0)
openssl pkeyutl -sign -rawin -inkey test-key.pem -in update.json | base64 -w0 > update.json.sig
python3 -m http.server 8765   # next to update.json and update.json.sig
flutter build apk --split-per-abi --build-number=14 \
  --dart-define=UPDATE_URL=http://<your-ip>:8765/update.json --dart-define=UPDATE_PUBLIC_KEY=$PUB
```

List a published release's files with their `sha256sum` in it. Sign the Android build
with the release key, or Android refuses the update. For the Flatpak, give the entry a
`flatpakref` and install two builds from a local repository (`flatpak build-export`);
`FLATPAK_REF` points a test build's **Move to the Flatpak** at another `.flatpakref`.

## Smoothness (Linux)

Flutter's Linux engine (3.47, and still upstream's master) draws at 60 frames a second
whatever the display (flutter/flutter#183703). On a 100 Hz monitor, 60 frames spread over
100 refreshes as 20/20/10 ms, which looks like judder. There are two caps, and both have
to go:

1. **The engine makes 60 frames a second.** The Linux embedder gives it no vsync callback,
   so it falls back to a timer fixed at 1/60 s (`VsyncWaiterFallback`). Windows' embedder
   passes one that ticks at the display's rate.
2. **GTK 3 shows at most 60 a second.** Flutter shows each frame with
   `gdk_cairo_draw_from_gl`; on Wayland, GTK's GL path never asks the compositor when
   frames are shown, so its frame clock never learns the display's rate and paints every
   16667 µs (`FRAME_INTERVAL` in `gdkframeclockidle.c`). Making more frames without
   fixing this only throws them away.

The runner fixes both on Wayland (`app/linux/runner/frame_pacing.cc`, since 2.2.1-beta),
**experimental and off by default**: Settings → Appearance → Smooth on fast screens
(`FramePacingTile`, Linux only) saves the choice through `com.leccheck.app/rendering`'s
`setEnabled` to `$XDG_CONFIG_HOME/com.leccheck.app/rendering.ini` (`[rendering]
frame_pacing=true`), which the runner reads before the engine starts: a change applies at
the next start. Turned off, the runner only answers that channel (no vsync, no
`wp_presentation`), as before 2.2.1-beta. Turned on:

- Before the engine starts, it finds the engine's function table inside `FlEngine` and
  wraps `Initialize` to add a vsync callback. The callback snaps to the display's refresh
  grid like Windows' `FlutterWindowsEngine::OnVsync`, phased by when the compositor last
  showed a frame (`wp_presentation`), so a frame starts right after a refresh. Only
  times the display's hardware took at a refresh (the `VSYNC` and `HW_CLOCK` flags) set
  the phase: headless and nested compositors report when they composed, which follows
  LecCheck's own frames, and phasing by those made ticks bunch up or skip refreshes.
  Without such times the ticks keep a steady grid. Never two ticks within half a
  refresh (a phase that jumps: another monitor, a new mode, VRR).
- Each GTK frame it sets the frame's `refresh_interval` to half the display's, so GTK
  paints more often than the display refreshes and Flutter's vsync sets the pace (a ready
  frame can still wait up to half a refresh for GTK's beat).
- Both reach into private layouts (`FlEngine`, `GdkFrameTimings`) and are checked before
  use: the table by its size and its pointers (all into Flutter's library, exactly one
  match), GTK's field by writing a value and reading it back with GTK's getter. When
  something doesn't match, nothing changes and LecCheck draws at 60 as before.
- Off even when turned on: X11 and `FLUTTER_LINUX_RENDERER=software`.
- `LECCHECK_FRAME_PACING=display` turns it on whatever the setting (for tests);
  `LECCHECK_FRAME_PACING=flutter` turns it off whatever the setting, for a user who can't
  reach Settings with it on: `flatpak override --user --env=LECCHECK_FRAME_PACING=flutter
  com.leccheck.app` (`--unset-env=LECCHECK_FRAME_PACING` undoes it).

**Known problem, planned (on hold):** busy screens (Week) lose about 1 frame in 11,
because nothing makes LecCheck wait for the compositor to take a frame before starting the
next. The plan is in [future/linux-frame-pacing/PLAN.md](future/linux-frame-pacing/PLAN.md)
and the research and measurements in
[RESEARCH.md](future/linux-frame-pacing/RESEARCH.md), with
`scripts/frame_pacing/scroll_test_copy.sh` (a test copy scrolled in a headless sway).

**Measure at the screen.** Flutter's frame timings (`FrameStats`, `addTimingsCallback`)
count frames *made*; on Linux they can say 100 while 60 are shown. The runner asks the
compositor when each frame was shown (`wp_presentation`) and counts frames per second on
screen while something moves (gaps up to 4.5 refreshes). It counts the frames GTK paints
by the same rule, so a short pause where nothing moved lowers both and only frames that
never reached the screen make them differ ("lost"). Not the vsync ticks: Flutter also asks
for a tick after every pointer event that draws nothing (`engine.cc` `DoDispatchPacket` →
`Animator::ScheduleMaybeClearTraceFlowIds`), and counting those made 2.2.1-beta say "7.2%
lost" on the owner's monitor while scrolling with the mouse (15% headless, with nothing
discarded). Numbers that mislead:

- Shown frames against the display's rate: pauses look like repeated refreshes (the
  owner's 100 Hz monitor said 94 fps, "5.9% repeated", while scrolling LecCheck, and 99.5
  of 100 in the test app's steady animation).
- The compositor's "discarded" alone: it counts frames replaced before a refresh, which
  were wasted work but not always a visible stutter (2.2.1-beta's test app on the owner's
  monitor: 24–48 in 10 s with 99.5 of 100 shown, likely two ticks in one refresh). It's
  in diagnostics only.

Where to look:

- **Settings → Developer → Rendering**: Frame pacing (the display's or Flutter's 60 Hz,
  with the reason), On screen while animating (shown of made, % lost; warned above 5%),
  and Frames made while animating, build and raster times (p50/p90/max) and frames over
  budget. All of it is also in diagnostics and bug reports
  (`core/dev/linux_rendering.dart`, `core/dev/frame_stats.dart`).
- `LECCHECK_FRAME_PACING=display LECCHECK_FRAME_PACING_LOG=1 leccheck` prints the
  runner's numbers every 2 seconds (turned off, there are none).
- `scripts/check_linux_frame_pacing.sh` builds a small test app with the runner
  (`app/test_frame_pacing/main.dart`, into the *profile* bundle) and runs it in a
  headless sway at 60, 100 and 144 Hz, as installed (off), turned on in Settings (a
  `rendering.ini`), with the off switch over the setting, with a separate UI thread, with
  software rendering and under Xvfb, and moving in bursts with a pointer moving over the
  window (`LECCHECK_CHECK_BURSTS=1`, `scripts/frame_pacing/virtual_pointer.c`, built by
  the script): every frame counted lost there must be one sway discarded. Nothing opens
  on the desktop. The test app's `LECCHECK_CHECK_TURN_ON=1` flips the switch through the
  channel, as Settings does, and `LECCHECK_CHECK_BUILD_MS=N` makes each frame's Dart work
  take N ms. Needs sway, Xvfb, dbus-run-session, a C compiler and wayland-scanner.
  Headless sway reports no refresh times and its frame timer counts whole milliseconds
  ("60 Hz" is every 16 ms, 62.5 Hz), and the script expects that.
- **After every Flutter upgrade**: run the script. `--header` alone says whether
  `app/linux/runner/third_party/flutter/embedder.h` still matches the SDK's; copy the
  new one if not (the build stops at a `static_assert` when the engine's function table
  changed size). A layout that no longer matches never crashes, but LecCheck is back at
  60 Hz until it's updated.

**Theme switches**: `scripts/frame_pacing/theme_switch.sh [HZ] [PACING]` builds
`app/test_frame_pacing/theme_flip.dart` (LecCheck on sample data, into the profile bundle)
and switches light/dark on Settings → Appearance, Home and Week in a headless sway: each
switch's frames with their build and raster times, one switch's time by phase (build,
layout, paint, the accessibility tree, which Linux's engine always turns on) and one by
widget (Flutter's `debugProfileBuildsEnabled` and `FlutterTimeline.debugCollect`, which
work in profile builds). `THEME_FLIP_SHOTS=FOLDER` takes screenshots during the fade
(grim). It's how the whole-app rebuild of MaterialApp's theme animation was found
(2.4.0-beta, `ThemeCrossFade`); a frame that rebuilds every screen costs about as much.

Other tools: `LECCHECK_UI_THREAD=separate leccheck` runs Dart on its own thread instead of
GTK's main thread (pacing works there too); profile builds with `flutter run --profile -d
linux` and DevTools' frame chart.

At a fractional scale (e.g. 1.25 on Hyprland), GTK3 renders at 2× and the compositor
scales down: slightly softer text, not slower frames.
