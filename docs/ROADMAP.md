# Roadmap

## Done — LecCheck 2.0 (M0–M3)

- **Foundation**: occurrence engine (DST-safe, every-other-week, valid ranges, one-offs,
  holiday layer, per-session moves), Drift schema, transactional repository with undo,
  English/Hebrew, Material 3 Expressive theme with 7 presets, CI.
- **App**: onboarding, Today, Week, Courses + editor, session details, Stats, Settings,
  all-sessions search, backup export/import (including v1 files), custom icon font, new
  app icon and splash.
- **Sync**: Cloudflare Worker + per-user Durable Object, per-field last-writer-wins with
  hybrid logical clocks, WebSocket live sync with HTTP fallback, Google sign-in brokered
  by the Worker (PKCE), guest → account merge, sign out everywhere, delete cloud data.
- **Extras**: before-class and after-class reminders with background actions, attendance
  requirements, Android home-screen widget, release pipeline (APK, IPA + AltStore source,
  Linux tarball).
- **Data safety** (2.0.0-beta.3): add-only re-joins and imports, editors that save only
  what changed, refused changes kept, corrections for lost writes, automatic local
  backups, Recently deleted, 30-day trash for deleted cloud data, dataset ids for
  server resets, Android backup rules, pausing sync at the free plan's daily limit.
- **Fixes and testing tools** (2.0.0-beta.4): notifications work in Android release
  builds again; readable course names in the Week view and optional short names; a
  hidden developer mode for testing on real phones (test notifications, sync, backups,
  device details, a log); database migration tests against every earlier schema;
  GPL-3.0-or-later license.
- **Reliability, holidays, updates** (2.0.0-beta.5): Today warns when Android blocks
  reminders, and reminders are re-armed after a force stop and topped up in the
  background; Jewish and Israeli holidays as no-class days; an update notice for Android
  and Linux; opt-in bug reports; a smoother Week view and rendering stats; server health
  checks and automatic deploys with smoke tests and rollback.
- **Security and sync fixes** (2.0.0-beta.6): sync recovers from a failed step instead
  of stopping until a restart; Retry no longer undoes newer edits; pushes are capped in
  size; long-running apps renew their sign-in; only web, mail and phone links open; the
  widget's buttons can't be triggered by other apps. The server has per-account limits
  (so one account can't use up the free plan for everyone) and refuses revoked sessions
  for every account action.
- **Reminders that follow the semester, history-safe edits** (2.0.0-beta.7): reminders
  and the widget cover every semester running then, whichever one is shown; mute a
  course's reminders; the widget moves on at midnight by itself; Linux reminders survive
  sleep. Moving a meeting to another day keeps its marks, removing one can end it
  instead, and changing a semester's dates warns and extends its holidays. Today shows
  when changes can't sync. Rows the app can't read are skipped instead of hiding a
  semester.
- **Update from inside the app** (2.0.0-beta.8): on Android, and on Linux installs made by
  `install.sh`, Update downloads the release, checks its SHA-256 (now in `update.json`)
  and installs it: Android's installer, or the tarball's own `install.sh` plus Restart.
  Check now shows that it's checking and what it found.
- **Sign-in without stray semesters, an app tour** (2.0.0-beta.9): signing in asks what
  to do when the device and the account both have data, waits for the account's data,
  then asks which semester to open (issue #2); a tour after the first setup (issue #1).
  Deleted cloud data can be brought back from Settings, long course names are shortened
  in Week instead of cut off, What's new shows the changes, and "remove animations" is
  respected.
- **A roomier course editor, adding from Week** (2.0.0-beta.10): meetings are one-line
  rows that open a sheet (type and repeat as menus, several days at once), optional
  fields wait behind "+" chips, and the requirement, notes and links fold into rows; two
  columns on wide windows. Tapping an empty spot in Week adds a course, a meeting or a
  one-time session there. Today, Stats, the course page and the welcome screen got a
  tidy-up from a UI review.
- **An update you can watch, course contacts, a desktop layout** (2.0.0-beta.11): the
  update window shows what's new and then each step (download with size and speed, the
  file check, install), and releases are signed so only LecCheck's own are installed.
  Courses keep their lecturer and teaching assistants with email; a session can be left
  out of attendance; canceled sessions keep their color with stripes. Desktop is denser,
  with one-line title bars and Settings inside the sidebar, and the Linux window reopens
  at its old size. Linux updates no longer erased the database, and the Android widget
  opens the app again.
- **Three bugs a code review found** (2.0.0-beta.12): moving a meeting to another day
  dropped "Counts toward attendance" when the new day already had a record, so a session
  left out of attendance counted again; a failed update drew its steps as if they had
  finished; contact cards didn't mirror in Hebrew.
- **Reminders that follow cancels, a steadier Linux sign-in** (2.0.0-beta.13): canceling
  or skipping a session drops its reminder even when the app is left right after, and
  out-of-date reminders leave the screen; Linux stays signed in on keyrings without a
  password (GNOME Keyring emptied secrets with backslashes when it re-read its file); Sync now animates and says what happened,
  and the cloud icon syncs; the Linux window size is saved.
- **Week like a calendar** (2.0.0-beta.14): tap or drag out a time on Week (long-press
  and drag on phones) and quick add the meeting beside it, to a course or a new one;
  drag sessions to move or resize them on desktop, this week only or every week, with
  Undo; a raised **+ Create** button and a month calendar in the desktop sidebar.

- **Linux as a Flatpak, a clearer update window** (2.0.0-beta.15): LecCheck for Linux is a
  Flatpak from its own signed repository on GitHub Pages (freedesktop 26.08, no
  WebKitGTK), updating itself through the Flatpak portal with Restart; `install.sh`
  installs move to it from inside the app. The update window shows the download's size, a
  check of the file you can watch, What's new in its own box, and why something failed.
  Import backup on the welcome screen.
- **Typing that works, quicker on desktop** (2.0.0-beta.16): keys that are shortcuts reach
  text fields; updates checked at every start; days in Today's countdown; type DELETE to
  delete cloud data; a Today button on Week; Ctrl+Z and the mouse wheel on Week; a tab to
  open on for each device. Linux releases are only the Flatpak.
- **A calmer redesign, reception hours, timetable import** (2.0.0-beta.17): one Attended
  button with a menu; Today, Stats and phone Settings simplified; days off tinted on Week
  with a new icon; a recording link with Edit; optional reception hours per course;
  importing a timetable through your own chatbot; a first Hebrew wording pass.
- **Reception hours beside classes, a Read the summary status** (2.0.0-beta.18): reception
  hours next to a class are a strip instead of hidden under it; icons for a recording link
  or a note; filters and a sort on All sessions; a "Read the summary" status that counts like
  Watched; days off tinted in Week's header and the month calendar; cancel all classes on a day.
- **Fixes from a code review** (2.0.0-beta.19): a one-week change keeps following the
  meeting; Today catches up after the phone sleeps; "How was class?" after midnight; the
  semester-dates warning counts every-other-week classes; sync re-offers this device's data
  after a server reset even if the app closed, caps pushes in bytes and notices a revoked
  sign-in at once; one reminder re-plan at a time; a faster first sync and backups off the UI
  thread.
- **LecCheck for Windows, more colors, Find in Panopto** (2.0.0-beta.22): an Inno Setup
  setup on the release (for the user, no admin rights, unsigned) that updates itself from
  inside the app; Teal, Amber, Indigo and a custom color; a button that finds one class's
  recording now, asks the group when several are recorded, asks before replacing a pasted
  link and lets you pick from the day's recordings; Change group on the course page.
- **A website, closed beta for cloud sync** (2.0.0-beta.23): a minimal English page on
  GitHub Pages with a download button for the visitor's platform, every download with its
  size and SHA-256, and an FAQ; `pages.yml` publishes it with the Flatpak repository, and
  the release waits for it before writing `update.json`. The server's whitelist for cloud
  sync (`__directory__`, `/v1/admin`), usage points, and the app saying "Cloud sync is in a
  closed beta" to an account that isn't invited.
- **Panopto in sub-folders, faster looks, progress** (2.0.0-beta.24): every folder inside
  a course's Panopto folder (Lectures/Recitations › Week N); a recording's type and group
  from the most specific clue (its description, name, folder, the folders above);
  automatic looks read only what's new and skip courses with nothing waiting, remembered
  on the device; a progress bar and Found recently; a look 15 minutes after each class;
  no flicker when the window gets the focus. The owner's Hebrew for these and for
  beta.22's strings.
- **The first run** (2.0.0-beta.25): "How do you want to add your courses?" after the
  welcome screen (the chatbot import, by hand, or a backup); the chatbot import as a
  four-step wizard with pictures, chatbot buttons, Paste and a small week to check; a course
  builder a question at a time; asking once about classes that already happened; a Get
  started card; tips on each screen instead of the tour; copying the Panopto secret before
  closing its window. Fixes: the welcome screen's import did nothing for a new user, and
  the semester name went into the chatbot's reply.
- **A window again with Flathub's Mesa 26.2.8** (2.0.0-beta.26, a hotfix): GL.default
  26.08's build of 2026-11-30 has no OpenGL ES 1 configs, and GTK 3 on Wayland asks for
  one (no EGL_RENDERABLE_TYPE), so Flutter never drew a first frame. The Linux runner
  puts itself in front of libepoxy's eglChooseConfig and asks again for the bound API
  when such a request finds nothing: Impeller on the GPU as before. Only if GDK still has
  no OpenGL context does it start Flutter's software renderer (Skia, Impeller off).
- **Week direction, reports that work, course buttons that fit** (2.2.0-beta): Settings →
  Appearance → Week direction (Automatic / Left to right / Right to left, on this device):
  Week's grid, arrows, swipe, ←/→, the sidebar's month and the round day buttons follow
  it, class tiles keep the language's direction. Report a problem never worked (the Worker
  had no `REPORTS_GITHUB_TOKEN` since reports were added): `GET /v1/reports` says on opening
  whether reports work, Send says what happened (sent, saved, off, too many, refused), a
  failed filing doesn't count against the limit, `fitReport` keeps reports under 64 KB, and
  the health check warns when reports don't work. Needs marking's course chips wrap, long
  names cut with "…" and a tooltip.
- **Linux at the display's refresh rate** (2.2.1-beta, experimental: off unless turned on
  in Settings → Appearance → Smooth on fast screens, saved in `rendering.ini` and read at
  start): on Wayland the runner gives Flutter's engine a vsync callback (its own is a
  fixed 60 Hz timer) and sets GTK's `refresh_interval` to half the display's (GTK's GL
  path paints at most 60/s), both through private layouts checked before use
  (`frame_pacing.cc`; off on X11, with software rendering and with
  `LECCHECK_FRAME_PACING=flutter`, which overrides the setting). Developer → Rendering
  counts frames shown (`wp_presentation`) against frames made, and
  `scripts/check_linux_frame_pacing.sh` checks it all in a headless sway. The owner's
  100 Hz monitor: 99.5–99.7 of 100 frames a second on screen (60 before).
- **The honest record, a new icon, Add course a question at a time** (2.3.0-beta): Stats
  never mixes attending and catching up (the main % counts only Attended, "With
  recordings" is a second number, one bar of the semester's classes, per course a square
  per class; the streak, weekly chart and `fl_chart` removed). The "Month" icon on every
  platform (`design/make_app_icon.py`). Add course opens the step-by-step builder, with
  **Edit details** at its end; the builder and the editor ask before saving a course with
  no meetings. Home asks about classes that already happened whenever a course is added
  late, in any semester (`PastClassesAsk`, per course). The update window shows the notes
  of every version since yours (`previous` in `update.json`, from the tags). A ✕ clears
  the chatbot import's pasted answer. Server: every refusal counted once, and only
  refusals.
- **Smoother, quieter Windows** (2.1.1-beta): the theme picker builds each preset's colors
  once instead of ~10 full themes per frame of the theme animation; screens rebuild when
  the window's size class changes, not on every pixel of a resize; one date formatter per
  language and 24-hour setting. The setup shows "LecCheck" as publisher, skips the folder
  and Ready pages, has wizard images from the icon, closes an open LecCheck itself, and
  uninstalling asks (No by default) whether to delete the data. Updates run the setup with
  no window; Restart shows "Updating LecCheck…", and the next start says "Updated to …"
  with What's new, or that it didn't install.
- **Home, course chips, a version scheme** (2.1.0-beta): versions are `2.feature.fix` with
  a `-beta` label from here on. The Today tab is Home with a house icon; Needs marking has
  a chip per course, and Mark all attended asks first and marks only what's shown; tapping
  "How was class?" opens that class; the semester form's week start is a menu and its days
  a row of round buttons (shared with the meeting sheet and the course builder); deleting a
  semester names it; Find in Panopto says why it can't look on this device. Fixes: Open
  link skipped emails, pasting the import's instructions back warns, the new semester's
  name is always a field.
- **Panopto on every device** (2.0.0-beta.21): the setup and sign-in in an end-to-end
  encrypted vault in the user's Durable Object; other devices pair with a 6-digit code and
  share one Panopto sign-in; looks every 3 hours for the whole account; disconnect here or
  everywhere. Also: a look without a connection retries, the chatbot timetable import asks
  for what's missing, and a clearer setup guide with the owner's Hebrew.
- **Panopto recordings, experimental** (2.0.0-beta.20): with an API client the user
  creates once, the connected device fills in each finished class's recording link from
  the course's Panopto folder, and the other devices get them through sync. Found links
  are marked and never replace a link the user pasted; parallel groups are asked once or
  learned from pasted links; removing a link asks; Matching details in Developer mode; a
  tour step. Database schema v6; the server's `/v1/panopto/done` page.

## Not yet verified on real hardware

These are built and compile, but have only been exercised in tests so far:

- The iOS build (first run happens in the release workflow on a macOS runner).
- Reminders work on a phone (a Samsung, once notifications are allowed); their action
  buttons with the app closed and the daily background top-up are untested
  (Settings → Developer has tools for testing them).
- The Android widget on a home screen.
- Updating from inside the app (Android's installer, Linux's Restart): the first real
  update is beta.8 → the next release, or earlier with a test manifest (see
  [DEVELOPMENT.md](DEVELOPMENT.md) "Update notice").
- Google sign-in end-to-end (needs the Cloudflare + Google setup in [SETUP.md](SETUP.md));
  sync itself is verified end-to-end with the dev sign-in against a local Worker.
- Panopto recordings on a phone: the sign-in coming back through `leccheck://panopto`
  (Android, iPhone) and Android's daily background look. Tried on Linux only (a separate
  test copy, 2026-11-16).
- Linux at the display's refresh rate (2.2.1-beta) on GNOME (Mutter) and KDE (KWin):
  tried on Hyprland (the owner's 100 Hz monitor) and in a headless sway only.
- Windows (experimental from beta.22): only CI's smoke test so far (install, start, a
  second start, close, uninstall on GitHub's runner). The owner tries it on a Windows PC
  ([DEVELOPMENT.md](DEVELOPMENT.md) "Testing on Windows"); the first in-app update is
  beta.22 → beta.23.

## Still open

- **2.3.0-beta** (released 2026-12-20; tried by the owner in a separate Linux test copy):
  its 17 Hebrew strings shipped as drafted at the owner's choice (round 2026-12-20 on the
  review page, not marked; a wording fix goes into the next release). After the release:
  `update.json` on the `altstore` branch has `previous` (19 entries, 2.2.1-beta back to
  2.0.0-beta.12), and the new icon shows once the Flatpak updates (the bar and launcher
  take it from the installed app). The first update window with several versions' notes
  is 2.3.0-beta → the next release.
- **2.2.1-beta** (planned and built 2026-12-08; tried by the owner on the 100 Hz monitor
  the same day, then made experimental at the owner's request): after the release, turn
  on Settings → Appearance → Smooth on fast screens in the Flatpak and restart; Developer
  → Rendering should say "Frame pacing: the display's, 100 Hz". The Hebrew of its four
  `framePacing*` strings was approved by the owner the same day. On by default only once
  it has been tried on GNOME and KDE. After the next Flutter upgrade, run `scripts/check_linux_frame_pacing.sh`
  (DEVELOPMENT.md "Smoothness (Linux)"). Commit `01db051` (two fixes, ships in 2.3.0-beta)
  was tried by the owner on 2026-12-08: the test app loses nothing, Week still loses
  about 9%; no 2.2.2-beta; the rest is planned but on hold since 2026-12-21 ([future/linux-frame-pacing](future/linux-frame-pacing/PLAN.md)).
- **2.2.0-beta** (planned and built 2026-12-07): `REPORTS_GITHUB_TOKEN` is on the Worker
  since 2026-12-07 (the health check says `"reports":"ok"`); it expires 2027-03-07, with a
  reminder in the owner's calendar on 2027-02-28. Its Hebrew and 2.1.1's were reviewed the
  same day; then LecCheck became masculine in Hebrew (the owner's choice: 28 strings and the
  setup's `CloseLecCheck`, on the review page as round 2026-12-07b). A test Flatpak (branch
  `test`, 2.2.0-beta with build 36) is installed on the owner's PC. The owner sends a test
  report and tries the Week direction on the phone and the desktop.
- **2.1.1-beta** (built 2026-12-06): the owner tries the new setup on Windows (it closes an
  open LecCheck, Installed apps shows "LecCheck", uninstall's data question answered No
  keeps the data); its Hebrew was reviewed on 2026-12-07. The first update
  that shows "Updating LecCheck…" and "Updated to …" is 2.1.1-beta → the next release.
- **2.1.0-beta** (planned and built 2026-12-05; its Hebrew reviewed by the owner the same
  day): the owner tries the course chips, Mark all's question, the round days and a "How
  was class?" tap on the phone.
- **The first run** (released in beta.25, decided with the owner on 2026-12-01; the owner
  tried it on a Linux test copy): the owner reviews the Hebrew, shipped as drafted
  (`setupChoice*`, `timetableWiz*`, `stepOf`, `timetableAddsToSemester`,
  `timetableAddCourses`, `builder*`, `pastClasses*`, `pastReview*`, `getStarted*`,
  `panoptoIntro*`, `tip*`, `showTips*`, `panoptoKeepOpen`, `panoptoClosedAlready`,
  `panoptoPaste`, and the changed `panoptoStepPaste`, `moveGuestNote`, `moveReadyGuest`),
  and tries a fresh install on the phone through each of the three ways in.
- **Windows, experimental** (released in beta.22): no reminders, tray or start at login
  yet. Check on the Windows PC that a CI build (build 29 or lower) offers beta.22 and
  updates to it (Testing on Windows, step 8): the first real Windows update. Its Hebrew
  was reviewed for beta.24.
- **An older LecCheck opening a newer database** (fix before the next schema change;
  found 2026-11-18; built 2026-12-21 for 2.4.0-beta, see "Next"):
  `app_database.dart` (schemaVersion 6) doesn't guard against a database whose version is
  higher than the app's. It can happen: the Windows setup installs an older build over a
  newer one without a word (build 29 went over build 901 in the update test), and so can a
  downgraded Android APK or an older Flatpak. Harmless today (every build is at 6); risky
  at the next schema change. Wanted: notice `from > to` in the migration, never change or
  delete the file, and show a clear screen ("This data is from a newer LecCheck: update
  LecCheck") with Export backup; maybe the setup warns before a downgrade. Tests in
  `test/drift`.
- **Find in Panopto for one class, Change group** (beta.22, PANOPTO.md idea 5): the owner
  tries it on the phone (Hebrew reviewed for beta.24).
- **The website** (beta.23, DEVELOPMENT.md "Website"): iPhone isn't offered on it yet;
  it says online sync is a closed beta, invite only (turn the server's whitelist on).
- The semester-dates warning still says "outside the new dates" when it counts
  every-other-week sessions: new wording in English and Hebrew.
- Check on a phone that Today is current right after unlocking it in the morning.
- **Panopto, beta.24**: the owner tries sub-folders with a course like 67504, looks after
  each class, and Found recently on the phone (the plural forms' Hebrew was approved
  2026-12-05).
- **Panopto recordings** (experimental since beta.20, see [PANOPTO.md](PANOPTO.md)): the
  owner tries it on the phone and approves the Hebrew strings (the `panopto*` keys, with
  beta.25's `panoptoIntro*`); pictures for the setup guide when ready; then
  pick from "after the experimental release" below.
- **Panopto on every device** (beta.21): the owner checks on real devices that the
  phone's beta.20 connection moves into the vault after updating, then pairs the Linux
  app.

## Next: 2.4.0-beta, the database release (schema v7)

Decided with the owner on 2026-12-21 (option B of three: the safe base first, assignments
next). In simple words: 2.4.0 makes adding new kinds of data safe (an older LecCheck
refuses a newer database, and a device that dropped data it didn't know yet downloads it
again after updating), adds a subject for each class and Show in Week, asks before marking
a class Attended before it starts, and fixes how days off look in Week. Assignments, the
first new table, follow in 2.5.0.

In this order:

1. **An older LecCheck opening a newer database** (above; built 2026-12-21): the
   migration refuses a newer file before writing anything (`NewerDatabase`; drift leaves
   its version as it was), `databaseCheckProvider` reads the file's version read-only
   when opening fails, and the router shows only `NewerDataPage` (Update, the download
   page); sync doesn't start. Its 5 `newerData*` strings' Hebrew was reviewed by the owner
   on 2026-12-22 ("דף ההורדות"). Not done: a raw copy of the file to save, and the Windows setup
   warning before a downgrade (ask the owner).
2. **Download everything again after a data-shape change** (researched 2026-12-21,
   [data structure](future/data-structure-and-tests/RESEARCH.md)): a version that doesn't
   know a table or a field drops it from the rows the server sends, and its cursor moves
   past them, so after updating it doesn't get them until they change again. Built
   2026-12-21: the number is the database's schema version (nothing to remember to
   raise). `downloadedAtSchema` in `sync_meta` holds the schema of the last complete
   download from 0; below `AppDatabase.currentVersion`, the next WebSocket catch-up
   starts from 0 (pending patches stay on top, as in the first sync), and it's saved once
   the catch-up is complete. Background HTTP syncs keep the cursor. 2.3.0-beta devices do
   it once after updating to 2.4.0-beta.
3. A test helper that checks every per-class field survives the changes that move classes.
   Built 2026-12-22 (`test/core/class_fields_test.dart`): the fields are read from a
   record the app makes, so a new column fails until it has two sample values, and then
   every move checks it, on this device and on another one through sync.
4. **The data rules, written down** in ARCHITECTURE.md: anything added many times gets one
   row per item (no JSON lists for new things); a new table goes into the server's
   `SYNCED_TABLES` and is deployed before the app; which settings sync (looks and
   per-device behavior stay on the device, anything about the schedule syncs).
   Written 2026-12-22 (ARCHITECTURE.md, "Adding data: the rules").
5. **Days off in Week** (the owner's note of 2026-12-08, decided 2026-12-21): the day's box
   on top is square like its column, for a day off and for a day with every class
   canceled; the holiday icon only at the top of the column, not by the day's name; a thin
   line between the days on top, like the grid's below. Today's circle stays round.
   Built 2026-12-22. On 2026-12-23 the owner had the icon taken out of the column too: a
   day off shows only its tint and its name.
6. **A subject for each class** ([plan](future/class-subject/PLAN.md), decided
   2026-12-22): typed in the class's sheet above Notes; shown on Home's card, the class
   cards and Week's desktop tooltip, and found by search; not on Week's tiles or in
   reminders. The database change (schema v7) is this column alone. Built 2026-12-22,
   with the example "e.g. Chapter 3" instead of "Hash tables" (the owner: more generic).
7. **Show in Week** from a session (left from 2.3.0-beta): Week moves to its week and hour
   and the tile pulses. When it comes back: a ring pulses 3 times around the tile (about
   2 s), steady with "remove animations"; big windows also select it in the side panel
   (the owner's choice). Offered (the owner, 2026-12-22) in the class's details, at the
   end of its date row, and in the right-click menu; not inside Week, where the class
   already is. The right-click menu loses its statuses at the owner's request (Counts
   toward attendance, Details, Open link, Go to course and Show in Week stay): marking
   is through the hover ✓ / ✗, long-press and the details. Built 2026-12-22.
8. **Asking before marking a class Attended early** ([plan](future/early-mark-warning/PLAN.md),
   decided 2026-12-22): marking Attended on a class that hasn't started asks first ("This
   class hasn't started yet. Mark it as attended anyway?"), from every place a class is
   marked. The other marks don't ask (skipping or canceling ahead is planned on purpose),
   nor does a class that has started. Built 2026-12-22.
9. **A smooth light/dark switch** (the owner's report of 2026-12-22, on 2.3.0-beta):
   MaterialApp's theme animation rebuilt the whole app on each of its frames (9–17 ms a
   frame on the owner's PC), so at 100 Hz about half of the switch's 40 frames were lost,
   and a third or more at 60 Hz. The owner chose a cross-fade: the new look is built once and a
   picture of the old one fades out over the same 400 ms (`ThemeCrossFade`); now 37–41 of
   40 frames at 100 Hz and 25 of 25 at 60. With "remove animations" it switches at once.
   Built 2026-12-22; `scripts/frame_pacing/theme_switch.sh` measures it.

The Hebrew of every 2.4.0-beta string (11) was reviewed by the owner on 2026-12-22
(review page, round 2026-12-22, all marked OK; Show in Week is "הצג בלוח השבועי").
On 2026-12-23 the owner reworded the marks (round 2026-12-23, 27 strings, all OK): the
buttons say what you did ("נכחתי", "פספסתי"), a marked class "נוכח", "נעדר".

Taken out of 2.4.0-beta on 2026-12-22 (the owner's choice): **"Count as attended"**
([plan](future/count-as-attended/PLAN.md), on hold, decided and kept as it is), a switch
on a Watched or Read the summary class the lecturer accepted. Its column comes with a
later schema change.

## Then: 2.5.0-beta, assignments (schema v8)

- **Assignments** ([plan](future/exams-and-assignments/PLAN.md), chosen 2026-12-21): the
  first new table since 2.0, one row per assignment. To ask the owner before planning:
  homework only or exams too (Moed A and B), which details, a reminder the day before.
- **What a restore will change** (left from 2.3.0-beta; moved here on 2026-12-21, so it's
  built once, knowing assignments): one page for importing a file and restoring an
  automatic backup (which shows nothing today): new, changed and removed courses and
  meetings, and how many marks differ per course.

Taken out of 2.4.0-beta on 2026-12-21 (the owner skipped Windows and Linux work for now):
**Linux frame pacing, part 2** ([plan](future/linux-frame-pacing/PLAN.md), on hold). Also
researched on 2026-12-21 and not now, at the owner's choice: [automatic
updates](future/auto-updates/PLAN.md) and [Windows and Linux
improvements](future/desktop-improvements/PLAN.md).

Not planned yet (ask before building), on hold, or for later: each has a folder in
[future/](future/README.md), with its status, research and plan. Google Calendar was
researched on 2026-12-11 ([plan](future/google-calendar/PLAN.md)).

## How Linux ships: a Flatpak (since 2.0.0-beta.15)

Released 2026-10-26. The repository's key (fingerprint 379AB289…AA444FF9) is in the
password manager and the FLATPAK_GPG_KEY secret; GitHub Pages serves the repository.

**Flatpak, replacing the tarball**
- From LecCheck's own GPG-signed repository on **GitHub Pages**, with a `.flatpakref`
  (adds the remote, runtime from Flathub) (`scripts/flatpak_site.py`); since 2.0.0-beta.23
  the website's Download section is its install page.
  One `stable` branch while in beta; each release publishes a fresh repository.
- Runtime **org.freedesktop.Platform 26.08** (smaller than GNOME's, supported to about
  Aug 2028). The bundle needs only GTK 3 and libsecret: `desktop_webview_window`
  (WebKitGTK, from `flutter_web_auth_2`, unused on Linux) is replaced by a stand-in in
  `app/third_party/`. The manifest (`app/linux/flatpak/`) repackages the CI bundle; CI
  builds it in Flathub's `freedesktop-26.08` container.
- Sign-in: the Secret portal where the desktop has one, the keyring
  (`--talk-name=org.freedesktop.secrets`) elsewhere, since Hyprland and Sway have none.
- App id stays `com.leccheck.app`; the time zone works in the sandbox (`/etc/timezone`);
  metainfo `<releases>` come from CHANGELOG (`scripts/metainfo_releases.py`), screenshots
  from the desktop goldens.
- **Move to the Flatpak** in beta.15 (the last tarball): signed in, sync then sign in
  again; otherwise a backup to import on the Flatpak's welcome screen. Then `flatpak
  install --user`, remove the tarball's files (data stays), open the Flatpak.
- Verified headless (Xvfb, private D-Bus, isolated installation): portal update with
  progress, "Verified by Flatpak", Restart into the latest version; and the move from an
  `install.sh` install.

**2.0.0-beta.16**: no tarball in the release (`update.json` lists no `linux` file, and
beta.15's tarball installs only see Move); `scripts/linux-install.sh` is gone. `TarballInstall`
goes once nobody is left on the tarball.

**Done, by release**
- Done in 2.0.0-beta.11: course emails (contacts), canceled sessions not gray, a session
  that doesn't count toward attendance, Linux updates logging out, the widget's
  "no routes" error.
- Done in 2.0.0-beta.13: canceled meetings keep no notification, the Linux sign-out on
  close (root cause: GNOME Keyring and backslashes), a sync animation.
- Done in 2.0.0-beta.14: drag to create on Week, Google Calendar-style desktop (Create
  button, month in the sidebar, no Add).
- Done in 2.0.0-beta.15: the self-updater's progress and SHA-256 check animation, a
  proper Linux install (Flatpak).
- Done in 2.0.0-beta.16: the typing bug, updates at every start, days in the countdown,
  type DELETE, the "this week" button, Ctrl+Z, wheel navigation, the tab to open on.
- Done in 2.0.0-beta.17: the redesign (Today, Stats, mobile settings, recording link, off
  days), reception hours, the timetable import through a chatbot, a first Hebrew wording
  pass.
- Done in 2.0.0-beta.18: reception hours hidden by classes, recording and note icons,
  filters and a sort on All sessions, a Read the summary status, a clearer look for days off,
  and canceling all classes on a day.
- Done in 2.0.0-beta.19: the code review's logic fixes and two speedups (first sync,
  automatic backups).
- Done in 2.0.0-beta.20: Panopto recordings found by themselves (experimental), with
  Matching details and a tour step.
- Done in 2.0.0-beta.21: Panopto on every device (the vault and pairing), the chatbot
  import asking for what's missing, a clearer Panopto setup guide.
- Done in 2.0.0-beta.22: LecCheck for Windows (experimental), more theme colors and a
  custom one, Find in Panopto for one class and Change group.
- Done in 2.0.0-beta.23: the website, and the closed beta for cloud sync.
- Done in 2.0.0-beta.24: Panopto in sub-folders, reading only what's new, a progress bar,
  looking after each class (the Obsidian note's diff search, sub-folder bug, progress bar
  and auto search after a class).
- Done in 2.0.0-beta.25: the first run (the owner's note of 2026-12-01: import suggestions
  for a new user, a hands-on chatbot guide, starting a semester midway, the Panopto secret
  step, introducing Panopto and the chatbot, the semester name bug, a better tour).
- Done in 2.1.0-beta: the owner's note of 2026-12-05, part 1 (the email as Open link,
  "Panopto isn't set up", the pasted instructions, the semester name, the delete name, Mark
  all's question, Needs marking by course, a new name for Today, the semester form, the
  notification tap, the version scheme).
- Done in 2.1.1-beta: the Appearance tab's lag on Windows, the publisher shown as Emanuel.
- Done in 2.2.0-beta: the owner's note of 2026-12-06 (long course names under Mark all, a
  report section that works, a right-to-left Week in English).
- Done in 2.2.1-beta: LecCheck on Linux at 60 frames a second on a 100 Hz monitor.
- Done in 2.3.0-beta: the honest Stats (2026-12-07), the Month icon (2026-12-13), the notes
  of every skipped version (2026-12-10), Add course a question at a time and classes that
  already happened for every course, clearing the chatbot's pasted answer (2026-12-20).

## Panopto recordings: after the experimental release

From [PANOPTO.md](PANOPTO.md) "Limits" and "Ideas" (ask the owner which first):

- Canceled sessions that Panopto recorded: a hint to fix the status or link it.
- "Watched the recording" suggested from Panopto's watched percentage.
- Make-up classes: a recording of the user's group at a time with no session, offered as
  a one-time session.
- More than one recording link per session (classes recorded in two parts).
- A "Find in Panopto" button in the session; fix pasted links on another date.
- Today says when the Panopto sign-in expired; "N new recordings" on Catch up.
- Pairing from a notification on the phone, instead of opening the app.
- Out of experimental (criteria in PANOPTO.md): flip `PanoptoFeature.experimental` (the
  badges, the warning and the Get started sheet's "experimental" line go).

## Later (M4)

- **Desktop**: system tray (keep reminders running when the window is closed).
- **Windows, after the experimental release**: reminders (flutter_local_notifications
  schedules them through Windows even with LecCheck closed, but without an MSIX package
  can't take back one already shown; action buttons with the app closed need a COM
  activator registered by the setup); a tray and start at login; code signing through
  SignPath Foundation (free for open source; the publisher shown is "SignPath
  Foundation"); the Microsoft Store (free registration for individuals, MSIX signed by
  Microsoft, updates through the Store); an ARM64 build.
- **iPhone widget** (WidgetKit) — needs App Group support from AltStore/SideStore.
- **Data safety, part 3**: SQLite WAL + `quick_check` on startup (offer the latest
  automatic backup if it fails; the check exists in Settings → Developer), re-fetch rows
  the app couldn't read after an update (they're kept and skipped since 2.0.0-beta.7),
  server-side value validation, HLC stored in SQLite, and a multi-device convergence
  fuzz test.
- **Stats v2**: requirement projections ("at this pace you'll finish at 85%").
- **Statuses**: whether Missed stays, or a class not marked yet means "to watch" (the
  owner dropped "Missed becomes Watch later" and a To watch list from 2.3.0-beta on
  2026-12-07 and kept today's statuses).
- **Polish**: accessibility pass (semantics, large fonts), more animations, tablet
  two-pane layouts.

## Ideas (not planned)

In [future/](future/README.md): exams and assignments, grades and GPA, holidays of other
calendars, partial no-class days, sharing a course, and a calendar feed (part of
[Google Calendar](future/google-calendar/PLAN.md)).

## Known limitations

- The free workers.dev plan has no rate limiting in front of the Worker: anyone can spend
  its 100,000 requests a day with calls that are refused (sync then pauses until 00:00
  UTC, and nothing is lost), and the 50 bug reports a day can be used up the same way.
  Per-account limits stop a signed-in account from using up the storage and row-write
  limits. A custom domain would allow Cloudflare's rate limiting rules.

- Reminders on Linux fire only while the app is running.
- A new column added to a synced table in a future version is ignored by older app
  versions that receive it (they keep working).
- Free Apple IDs need AltStore/SideStore to refresh the app every 7 days.
