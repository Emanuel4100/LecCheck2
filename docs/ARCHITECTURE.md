# Architecture

```
 Flutter app (each device)                         Cloudflare (free plan)
 ┌──────────────────────────────┐   WebSocket   ┌─────────────────────────────┐
 │ UI (Riverpod, granular)      │◄────────────► │ Worker (Hono): auth, routing│
 │   ▲ reactive Drift queries   │  HTTP fallback│   │ idFromName(userId)      │
 │ Drift SQLite = local truth   │               │   ▼                         │
 │   outbox + HLC + SyncEngine ─┼──────────────►│ Durable Object per user     │
 └──────────────────────────────┘               │ SQLite: rows + field clocks │
        ▲ Google sign-in (browser), brokered by the Worker └────────────────┘
```

## Principles

1. **Local first.** Every read and write goes to the device's SQLite database. The UI
   never waits for the network; sync happens in the background.
2. **One write path.** All changes go through `ScheduleRepository`, one transaction each.
3. **Sessions are derived, not stored.** Meeting rules + per-session overrides +
   no-class ranges are expanded into sessions on the fly. Editing a rule can't lose marks.
4. **Granular rebuilds.** Providers expose small, value-equal slices; marking one session
   rebuilds only the widgets showing it.
5. **Nothing slow on the startup path.** `main()` reads preferences and calls `runApp`;
   the database opens on its own isolate; notifications and the widget start after the
   first frame.

These directly fix v1, which serialized the whole app to one JSON blob per change, ran
`setState` on a 1,600-line root widget for every tap, and awaited the network at launch.

## Code map (`app/lib`)

| Path | Contents |
|---|---|
| `domain/` | Pure Dart, no Flutter: `LocalDate`, schedule types, occurrence engine, stats, requirements, reminder planning |
| `core/db/` | Drift tables, `AppDatabase`, row ↔ domain mappers, `ScheduleRepository` |
| `core/sync/` | HLC, `SyncRecorder` (outbox), `SyncEngine` (WebSocket/HTTP), config |
| `core/auth/` | Session model, `AuthService` (Google via browser + PKCE, secure storage) |
| `core/notifications/` | `NotificationService` (diff-based scheduling), background action handler |
| `core/home_widget/` | Android widget snapshot + background callback |
| `core/backup/` | JSON v3 export/import, v1/v2 importer |
| `core/recordings/` | Panopto (experimental): `PanoptoConnection` (sign-in, rotating tokens under a database lease, kept in the account's encrypted vault when signed in), `panopto_vault.dart` (the vault key, sealing, the server client), `panopto_pairing.dart` (handing the key to a new device), `PanoptoApi` (read-only REST), `RecordingLinker` (finds and writes links), `match_report.dart` (Developer mode's matching details); the matcher is `domain/recording_match.dart`; `PanoptoFeature.experimental` (`app/recordings_controller.dart`) switches the badges, the warning and the Get started sheet's "experimental" line. See [PANOPTO.md](PANOPTO.md) |
| `core/icons/` | `LecIcons` (meaning → glyph) and the generated custom icon font class |
| `app/` | Providers, router, shell, theme, formatting, notification/widget controllers, adaptive helpers (`adaptive.dart`) and keyboard shortcuts (`shortcuts.dart`) |
| `features/` | Screens: onboarding, today, week, courses, session, stats, settings, sessions |

## Data model

Synced tables (Drift, `core/db/tables.dart`). Every row has `id` (TEXT, UUIDv7),
`deleted` (tombstone, so deletions sync) and `updatedAt` (local only, never synced: when
this device last saw the row change, which for a tombstone is its deletion time; rows
arriving already deleted get 0).

| Table | Purpose / key columns |
|---|---|
| `semesters` | name, startDate, endDate, weekStart (ISO weekday), visibleDays (bitmask) |
| `courses` | semesterId, name, code, lecturer, colorKey, website, notes, links (JSON), sortOrder, panoptoFolders |
| `meetings` | courseId, type, kind (`weekly`/`once`), weekday or date, startMin, endMin, location, intervalWeeks (1/2), validFrom, validUntil, links, panoptoGroup, notRecorded (Panopto isn't searched for its classes; v8) |
| `session_overrides` | **id = `{meetingId}_{yyyymmdd}`** of the original date; status, notes, recordingUrl (the user's; `''` = removed), recordingFound (from Panopto, shown only while recordingUrl is null), moved date/start/end/location, excluded (left out of attendance), subject (one line on what it was about; v7) |
| `no_class_ranges` | semesterId, start, end, label |
| `requirements` | courseId, type (null = all), minPercent, recordingsCount |
| `user_settings` | single row `me`: use24h (null = follow device), meetingNumbers |

Local-only: `outbox(seq, tbl, rowId, patch JSON, hlc, ifAbsent, rejected)` and
`sync_meta` (server cursor, dataset id).

Conventions: enums are stored as stable keys (`lecture`, `attended`, …) — never
translated labels (v1's bug); times are minutes after midnight; dates are `yyyy-MM-dd`;
all date arithmetic runs on UTC midnights (`LocalDate`), so daylight-saving transitions
can't duplicate or skip days.

The override id is deterministic so that two devices editing the same session write the
same row and the sync merge combines their fields.

### Adding data: the rules

Written down for 2.4.0-beta, before new kinds of data arrive
([research](future/data-structure-and-tests/RESEARCH.md)).

- **A field** is a column with a default, at the end of its table: a `stepByStep` step and
  a test in `test/drift`, and its default in the adapter's `added` (rows from older
  versions, backups and automatic backups don't have it). The server needs no change.
  The schema version is also the data's shape: raising it makes every device download
  everything once after updating (`downloadedAtSchema`, see Sync), so what an older
  version dropped comes back. A field of each class (`session_overrides`) also gets two
  sample values in `test/core/class_fields_test.dart`, which then checks it survives
  every change that moves classes.
- **A kind of thing** is its own table with `SyncedRow` and its parent's id (indexed),
  loaded through its live parent so rows of a deleted parent never show; it's tombstoned
  with its parent's tree and restored with it (`_deleteCourseTree`,
  `_restoreCourseTree`), and has an adapter. It goes into the server's `SYNCED_TABLES`
  (`server/src/protocol.ts`), **deployed before the app** that writes it: the server
  refuses rows of a table it doesn't know (`unknown_table`), and they wait in the outbox
  as refused.
- **Anything added many times** (assignments, materials) gets one row per item, never a
  JSON list in a column: the merge sees a list as one value, so two devices adding to it
  before they sync keep only one device's list. The lists there are (`links`, `contacts`,
  `panoptoFolders`) stay, since they're rarely edited on two devices at once.
- **Something with a lifetime of its own** gets its own table, not more columns in
  `session_overrides`: that row is one class, keyed by its original date and moved by
  `HistoryMove`.
- No generic "custom fields" box: the same whole-value conflict, and no type checks.
- **Which settings sync**: anything about the schedule and its data syncs, as a column
  of the single `user_settings` row (`use24h`, `meetingNumbers`). Looks and how this
  device behaves stay on it, in SharedPreferences or `rendering.ini`: theme and language
  (`appearance.*`), Week's direction and hour height (`week.*`), the semester shown,
  Panopto's looks after class, update checks, smooth rendering on fast screens.

## Occurrence engine (`domain/occurrence_engine.dart`)

`OccurrenceEngine.expand(semester, meetings, overrides, noClassRanges)` returns an
`OccurrenceIndex`: a chronological list with lookups by id, day and course.

- **Weekly** meetings run from the later of semester start / `validFrom` to the earlier
  of semester end / `validUntil`. **Every other week** anchors on the week of `validFrom`
  (or the semester start). **One-off** meetings appear on their date even outside the
  semester.
- **Overrides** are looked up by `(meetingId, originalDate)` and supply status, notes,
  recording link and "this week only" moves. Overrides for dates a rule no longer
  produces are ignored (kept, so reverting the rule brings them back).
- **No-class days** are a separate layer: a session on such a day shows as canceled
  unless the user set an explicit status; removing the range restores everything.
- **Holidays** (`domain/holidays/jewish_holidays.dart`) are generated, not stored as a
  calendar: `jewishHolidays()` walks the semester's days with `kosher_dart` (checked
  against Hebcal for 2025–2030 in the tests) and the holidays sheet writes ordinary
  no-class days, one row per day with the id `<semesterId>_hol_<date>`. Every device
  derives the same ids, so applying the same holidays on two devices merges cleanly, and
  no schema or server change was needed. `holidayChanges()` touches only the holidays
  whose tick changed, so a day restored on its own stays restored.
- **Numbering** (#N) runs per (course, type), skipping canceled sessions.

Expansion is O(n) and takes well under a millisecond for a semester; the result is
memoized by Riverpod and recomputed only when the data changes.

Other domain logic: `attendance_stats.dart` (attended and with-recordings %, the semester
bar, each course's record, needs-marking),
`requirements.dart` (required = ⌈total × min%⌉; absences = missed + skipped, + watched
unless recordings count; slack = total − required − absences), `reminder_plan.dart`
(soonest-first plan of before/after reminders, stable FNV-1a ids, capped at 60 for iOS).

## State management (`app/providers.dart`)

```
databaseProvider → repositoryProvider → semestersProvider
                                     ↘ semesterDataProvider (stream) → occurrenceIndexProvider
                                                                      ↘ sessionProvider(id), courseProvider(id),
                                                                        dayIdsProvider(day), needsMarkingProvider,
                                                                        nowNextProvider, courseSummaryProvider(id)
minuteClockProvider (ticks on minute boundaries) → todayProvider
```

- Riverpod only notifies when the new value `!=` the old one, so domain classes implement
  value equality and list providers return `EqList` (deep equality).
- A session tile watches `sessionProvider(id)`; marking it changes that one occurrence,
  so only that tile (and the summaries that depend on it) rebuild.
- Device preferences (theme, language, active semester, reminders) live in
  `SharedPreferencesWithCache`, loaded before `runApp` so they're available synchronously.

## Persistence (`core/db`)

- Drift runs on a background isolate (`drift_flutter`, `shareAcrossIsolates: true`), so
  notification and widget callbacks in other isolates write to the same database with
  working stream updates.
- `ScheduleRepository._write` stores the full row and hands the **changed fields** to the
  `ChangeRecorder` (the sync outbox) in the same transaction.
- Rows are written with `toColumns(false)`: a Drift data class used directly treats null
  as *absent*, and the upsert would never clear a column (found by a test — undo to
  "pending" silently failed).
- Deletes tombstone the whole tree (course → meetings → overrides → requirements) and
  return a `DeletionReceipt`, which `undoDeletion` replays. Tombstones from the last 30
  days are listed in **Recently deleted**, which restores a course or semester with
  everything deleted along with it.
- Rows this version can't read (a date that doesn't exist, wrong types) are kept but left
  out when loading, and logged once, so one bad row can't hide a semester; imports and
  restores count and skip them. `LocalDate.parse` refuses dates that don't exist.
- A weekly meeting moved to another weekday takes its session records along
  (`HistoryMove`, in the same `saveCourse` transaction), since records are keyed by the
  session's original date.
- Editors pass the state they loaded (`CourseBase`, the loaded `SemesterInfo`): only
  fields the user changed are written, and only meetings/requirements the user removed
  are deleted, so edits that synced in while the editor was open survive.
- **Automatic backups** (`core/backup/snapshot_service.dart`): gzipped v3 JSON (deleted
  rows included) in app-support `/snapshots`, written to a `.part` file and renamed.
  One a day, plus one before imports, restores, removing data on sign-out and switching
  accounts; kept: 7 daily, 4 weekly, 10 others. Restoring saves the current state first.
- Off-device copies: Android's own backup (Google Drive) includes the database and
  snapshots; SharedPreferences, where the sign-in token is encrypted with a key that
  can't leave the phone, are excluded (`res/xml/data_extraction_rules.xml`,
  `backup_rules.xml`). iCloud backup includes Application Support on iPhone.
- `watchSemesterData` is a Drift `customSelect(..., readsFrom: {...}).watch()` mapped to
  a loader: one emission per transaction, and it cancels cleanly.
- A database written by a newer LecCheck (an older build installed over a newer one) is
  refused before any step runs (`NewerDatabase` in `app_database.dart`): drift then
  leaves the file's version, and the file, as they were. Drift's isolate hands the app
  its own exception, so `databaseCheckProvider` reads the file read-only
  (`DatabaseFile.diagnose`) to tell; the router then shows only `NewerDataPage`, and
  the sync engine isn't started.
- **A database that doesn't open**: `databaseCheckProvider` runs `PRAGMA quick_check` at
  every start. Damaged, or not opening for another reason, the router shows only
  `DataRecoveryPage` (`app/data_recovery.dart`): a repair into a new file when every row
  can still be read, else an automatic backup, or trying again. The old file moves to
  app-support `/damaged` and is never deleted. Rows come back as "add only"
  (`ImportMode.merge`), so an old backup can't overwrite the account's newer data. Welcome
  offers the automatic backups when there are some and no semester (an emptied file looks
  like a new install). Reopening needs `AppDatabase.closeAndRelease`: `close()` waits
  forever for streams Riverpod paused, and drift's shared isolate outlives it for a moment.
- **A copy before every schema upgrade** (`core/db/upgrade_copy.dart`): drift's `setup`
  runs `UpgradeCopies.beforeOpen` on whichever isolate opens the file (a notification's
  button and the widget can be first), before drift reads its version. It makes a checked
  `VACUUM INTO` copy in app-support `/before-update`, and throws if it can't: no copy, no
  upgrade. The last two are kept; an upgrade that fails at every start doesn't add more of
  the same. The steps run in one transaction, all or none (drift saves the version after
  each step, so a later one failing left a file between two versions). After a failure
  the recovery page offers the data from before the update (`DataRecovery.beforeUpdate`):
  the file's own rows, read at their old schema without upgrading it (`OldRows`), or the
  copy's if they can't be read and no automatic backup is newer.
- Schema upgrades are drift `stepByStep` migrations, each written against the schema of
  its own version (`app_database.steps.dart`) and tested from every earlier version
  (`test/drift`). Columns added after a release have defaults in the repository's
  adapters (`added`), so rows from older app versions still load: synced rows, backups
  and automatic backups.

## Sync

### Client (`core/sync`)

- **`SyncRecorder`** stamps each change with a **hybrid logical clock** (`Hlc`:
  `millis:counter:node`, fixed width so string order = time order) and inserts it into the
  outbox. It's installed whenever an account is attached to the device (a preference read
  at startup), even before the network connects, so no edit is missed.
- **`SyncEngine`** keeps one WebSocket per device:
  1. connect → `hello{since: cursor}` → catch-up pages (`catchUp: true`); the cursor is
     saved in the same transaction as the rows. A version that doesn't know a table or a
     field drops it from the rows it receives while the cursor moves past them, so after
     an update to a newer schema (`downloadedAtSchema` in `sync_meta` below
     `AppDatabase.currentVersion`) the catch-up starts from 0 once, and that schema is
     saved when it's complete (since 2.4.0-beta);
  2. every server row is written as the new base state, then the row's **pending outbox
     patches are re-applied on top** (rebase), so local edits never flicker away;
  3. the outbox is pushed in batches of ≤ 500. On `ack`, accepted entries are deleted;
     refused ones stay, parked with the reason (Settings → Account shows them with
     Retry); `clock_skew` ones are re-stamped after the clock is corrected from the
     server's `now`; rows where a pushed field lost come back as corrections. A refused
     change never comes back over a later one of this device: an accepted change takes its
     fields out of the refused ones before it (`dropReplaced`). When the clock steps back,
     it stays after the newest clock the server has, and waiting changes that are ahead of
     it get new clocks in their order (`restampAhead`);
  4. if the server can't save (an `error` with `retryAt`: its free plan's daily limit,
     until 00:00 UTC, or an outage), or refuses the connection with 503/429, the socket
     closes and the engine comes back at that time, backing off up to an hour if it
     keeps happening. The outbox keeps everything meanwhile;
  5. broadcasts received before catch-up finished are applied but don't move the cursor,
     so a reconnect can't skip versions; a catch-up with a new `dataset` id (the server's
     data was deleted or rolled back) restarts from 0 and re-offers this device's rows;
  6. pings every 30 s (answered by the server without waking it); no answer for 75 s
     (e.g. after the laptop slept) drops the socket and reconnects. Exponential backoff
     with jitter on failures, skipped when the app comes back to the foreground. On
     phones the socket closes 30 s after the app goes to the background; desktops keep
     it open while the window is hidden.
- **HTTP fallback** (`SyncEngine.syncOverHttp`) is used by background isolates
  (notification actions, widget buttons).
- **Accounts**: guest data joins an account on first sign-in (every row offered
  add-only, `ifAbsent`, so it never overwrites the account's newer edits or deleted rows);
  data of a different account is wiped only after confirmation and an automatic backup;
  sign-out either keeps local data (and the unsynced outbox, which syncs on the next
  sign-in to the same account) or removes it (after an automatic backup). The app may be
  closed at any step of this: that the rows must be offered is noted in `sync_meta` before
  the account is attached (`SyncEngine.prepareToJoin`, then `offerIfPending`), and a saved
  sign-in of another account than the attached one is never used. A deleted row that comes
  back is recorded whole as well (`ifAbsent`), for an account that never had it.

### Server (`server/`)

One Durable Object per user (`idFromName(userId)`) with its own SQLite:
`rows(tbl, id, data JSON, clocks JSON, version)`. Each field in a patch wins only if its
clock is newer than the stored clock for that field (**per-field last-writer-wins**), so
the phone setting a status and the laptop editing notes on the same session both keep
their change. Accepted changes bump a monotonically increasing `version` (the clients'
cursor) and are broadcast to all of the user's sockets. A push is one transaction that
writes each touched row once. "Delete cloud data" moves rows to a trash for 30 days.
The same object keeps the account's Panopto vault (ciphertext the server can't read, with
a version and a refresh lease) and pairing requests, outside the synced rows; changes to
them send `{"t":"panopto"}` to the user's sockets ([PANOPTO.md](PANOPTO.md)). Details, including the free plan's daily limits: [server/README.md](../server/README.md).

### Sign-in

```
App                         Worker                         Google
 │ open /v1/auth/google/start?redirect&state&code_challenge (PKCE)
 │──────────────────────────►│ signed state JWT ───────────►│ consent
 │                           │◄──────── code ───────────────│
 │                           │ exchange code (client secret), verify ID token
 │◄── redirect leccheck://auth?code=<one-time JWT>&state ───│
 │ POST /v1/auth/token {code, code_verifier}
 │──────────────────────────►│ check PKCE, one-time use → session JWT (60 days)
```

Desktop uses a loopback redirect (`http://localhost:43823/auth`) instead of the custom
scheme. The Google client secret exists only in the Worker. Sessions renew after 7 days;
"sign out everywhere" bumps a per-user epoch that invalidates older tokens.

Before attaching the account, `AuthController.signIn` asks `GET /v1/account/summary`
what the account holds (live semesters and courses, and what "Delete cloud data" left in
the trash). With data on both sides it asks to use the account's only (this device's
goes to a snapshot) or keep both; an empty account with a trash offers
`POST /v1/account/restore`; no answer (offline, older server) merges, which loses
nothing. On an empty device, Welcome waits for the first sync through `restoreProvider`
(it survives the page being rebuilt), then `semesterChoiceProvider` opens "Which
semester?". The semester list is re-read from the database there, not from the
`.watch()` provider, which can lag behind the rows the sync just wrote.

## Notifications and widget

- `NotificationController` re-plans reminders (debounced 500 ms) when any schedule data
  (`ScheduleRepository.watchAnyChange`), settings or language change, hourly, and when the
  app comes back. It plans from the database, not the screens' providers:
  `ScheduleRepository.loadWindow` merges every semester running in the reminder window,
  so viewing an old semester never stops the current one's reminders. Muted courses
  (`ReminderSettings.mutedCourses`, per device) are left out. Turning reminders off
  cancels them without dismissing notifications already on screen.
- `NotificationService.apply` compares the plan with the plugin's list of scheduled
  notifications (each carries a signature in its payload) and only cancels or schedules
  the differences. That list survives a force stop while Android drops the alarms, so
  once per process it also asks the system which alarms still exist
  (`MainActivity.armedReminders`, a `PendingIntent` lookup) and re-arms the missing ones.
  Android plans up to 100 reminders over 21 days (the plugin rewrites its whole list for
  each one); iOS 60 over 14 days (its cap is 64). Linux has no OS scheduler, so reminders
  due within a day are shown while the app runs, by a ticker that reads the wall clock
  every 30 s (plus a one-shot timer for the next one). Dart timers don't count time while
  the computer sleeps, so after a suspend `NotificationService.dueReminders` shows what's
  late and skips what's stale (a "starts soon" for a class that has started).
  Windows has no reminders yet (`NotificationService.supported`): the plugin could
  schedule them through Windows, but without an MSIX package it can't take back one
  already shown, so a canceled class's reminder would stay.
- Reminders are also topped up without the UI (`app/background_reminders.dart`): after a
  notification button, and once a day from WorkManager (`scheduleDailyTopUp`).
- `ReminderHealth` (permission, blocked channels, exact alarms, battery optimization,
  restricted background use) comes from the plugin and `MainActivity`'s
  `com.leccheck.app/device` channel. Today warns when reminders are on but blocked, and
  Settings → Notifications offers a fix for each problem.
- Bug reports (`core/report/report_sender.dart`) go to `POST /v1/reports` without
  sign-in; the Worker rate-limits them (per hashed sender and per day, counted in a
  reserved Durable Object) and files a GitHub issue in a private repository
  (`server/src/reports.ts`). A filing GitHub refuses is given back to the quota.
  `GET /v1/reports` answers whether reports work (the token checked with GitHub,
  remembered for an hour), and the page says so on opening; after Send it says what
  happened: sent, saved for later (offline or GitHub down: `pending_reports.json`),
  switched off, too many today, or not accepted. `fitReport` shortens log lines and
  drops the oldest so a report fits the server's 64 KB. DevLog marks
  uncaught errors (`last_error.txt`), and the next start offers to report them.
- Action buttons call `onNotificationActionInBackground` in a background isolate: it opens
  the shared database, sets the status, tries an HTTP sync, then tops up reminders.
- The status-bar icon (`ic_stat_leccheck`) is named only from Dart, so
  `res/raw/keep.xml` stops release builds from stripping it. Without it, the plugin can't
  start, and nothing is shown or scheduled (as in v2.0.0-beta.3 on Android). A failed
  setup is logged and shown in Settings → Developer, and the test button reports it.
- The Android widget (`android/.../widget/TodayWidget.kt`, Jetpack Glance) renders a JSON
  snapshot written by `WidgetController` (and by the daily background task): seven days
  from `loadWindow`, keyed by date. It picks today's entry and decides which sessions have
  started at render time (every 30 minutes), so it moves on at midnight without the app.
  Its buttons call `todayWidgetCallback` in the background, which marks the session,
  syncs, and tops up reminders (dropping that session's "How was class?").

## UI

- **Router**: go_router with a `StatefulShellRoute` (Today, Week, Courses, Stats). The
  shell keeps every tab alive and fades/scales the newly selected one in ("fade
  through").
- **Adaptive layer** — two independent axes:
  - *Window size* (`WindowSize`: compact < 600, medium < 840, expanded < 1200, large)
    decides the **layout**: bottom bar → rail with an Add button → extended sidebar;
    single column → centered column (`SliverCentered`) → two columns
    (`SliverCrossAxisGroup`) or list + details (Courses, the Week panel, Settings).
  - *Idiom* (`AppIdiom`, from `defaultTargetPlatform` so tests can override it) decides
    **input and controls**: touch gets swipes, long-press and bottom sheets; desktop
    gets hover, right-click menus (`showSessionMenu`), dialogs and keyboard shortcuts;
    Apple platforms get Cupertino alerts and date/time wheels (`showChoiceDialog`,
    `pickDate`, `pickTime`) and adaptive switches.
  - Shortcuts: the shell's `CallbackShortcuts` handles app-wide keys and drives the Week
    page through `weekCommandsProvider`; pushed pages wrap themselves in `PageShortcuts`
    (Esc, Ctrl+S). Single-key shortcuts are ignored while a text field has focus.
- **Platform runners**: Linux is single-instance (a second launch presents the existing
  window), uses a GTK header bar only on GNOME-family desktops, and has a minimum window
  size. On Wayland it can draw at the display's refresh rate rather than Flutter's fixed
  60 Hz (experimental, off unless turned on in Settings → Appearance, read from
  `rendering.ini` at start): `frame_pacing.cc` gives the engine a vsync callback and lets
  GTK paint each frame at once, both checked before use, and reports frames shown on
  screen (`wp_presentation`) on `com.leccheck.app/rendering` (DEVELOPMENT.md "Smoothness
  (Linux)"). Windows (`app/windows/runner`) is single-instance through a named mutex (which
  its setup waits for too), reopens at its saved place (`window_state.cpp`, saved 500 ms
  after a change and on close), has the same minimum size, and draws its own title bar
  light or dark with LecCheck's theme (`WindowFrameTheme` → `com.leccheck.app/window`).
  Android enables predictive back and draws edge-to-edge on every version.
- **Linux packaging**: a Flatpak on `org.freedesktop.Platform` (`app/linux/flatpak/`),
  repackaging the bundle the release builds, from LecCheck's own GPG-signed repository on
  GitHub Pages. The bundle links only GTK 3 and libsecret: `desktop_webview_window`
  (WebKitGTK, pulled in by `flutter_web_auth_2`) is replaced by a stand-in without native
  code, since sign-in uses the browser and a loopback port. The sign-in goes through
  libsecret, which uses the Secret portal where the desktop has one and the keyring
  (`--talk-name=org.freedesktop.secrets`) elsewhere.
- **Windows packaging**: an Inno Setup setup (`app/windows/installer/leccheck.iss`), built
  by CI (`scripts/windows_build.ps1`) since Flutter builds Windows only on Windows. It
  installs for the user, without admin rights, in `%LOCALAPPDATA%\Programs\LecCheck`, with
  the VC++ runtime beside the app; the data stays in `%APPDATA%\LecCheck`
  even when it's uninstalled. Sign-in uses the browser and the loopback port, like Linux,
  and is kept by `flutter_secure_storage` (encrypted with the user's Windows key, DPAPI).
- **Updates** (`app/update_controller.dart`): a signed `update.json` says what's new for
  every platform. Each release lists up to 19 earlier ones with their notes (`previous`);
  `pickUpdate` keeps the ones newer than the installed build (on the stable channel only
  stable versions), and the update window shows them all, newest first, each under its
  version. Android downloads the APK, reads it back to check its SHA-256, and opens
  the system installer. The Flatpak asks the Flatpak portal (`core/update/flatpak.dart`,
  over D-Bus): `CreateUpdateMonitor`, `Update` with `Progress` signals, and `Spawn` with
  the latest version for Restart; the runner's `--after-update` waits until the old
  instance gives up the app's D-Bus name. `install.sh` installs (the tarball, until
  2.0.0-beta.15) move to the Flatpak instead (`app/move_controller.dart`). Windows
  downloads and checks the setup like an APK; Restart starts it
  (`core/update/windows_install.dart`) and quits, and the setup opens the new version.
- **Theme** (`app/theme`): `material_ui` (the standalone Material package). A theme is a
  look (`looks.dart`: page, card, text and accent, in light and dark; the other roles are
  mixed from them), or one made from the user's color or the
  system's accent (`ThemeLook.fromSeed`: the same lightness, that hue).
  `test/theme_looks_test.dart` checks that everything can be read in each look, pure black
  too. `StatusColors` and `CourseColors` are light/dark tones in HCT, the same in every
  theme (one fixed reference color), so a course keeps its color; `AppMotion` holds Material 3 Expressive spring curves. A theme change
  (light/dark, preset, pure black) is built in one frame and `ThemeCrossFade` fades a
  picture of the old look out over 400 ms: MaterialApp's own animation (`AnimatedTheme`)
  rebuilt the whole app on every frame of it, and lost frames. Rubik is
  bundled as static weights (Flutter doesn't map `FontWeight` onto variable fonts).
- **Icons**: `LecIcons` maps meanings to glyphs; identity icons come from a custom font
  built from `design/icons/*.svg` ([design/README.md](../design/README.md)).
- **Week direction** (`app/week_direction.dart`, Settings → Appearance, pref
  `week.direction` on this device): Automatic follows the language, or the days run left
  to right / right to left whatever it is. `WeekDirectionality` wraps Week's grid (so the
  hours, the swipe, `cellAt` and the today tint follow), its arrows, the sidebar's month
  and `WeekdayRow`; `InLanguageDirection` puts class tiles, day headers and reception
  boxes back in the language's direction. The ←/→ keys read the setting at the key
  press. `MiniWeek` previews (import, course builder) stay with the language.
- **RTL & formatting**: directional paddings everywhere; time ranges wrapped in Unicode
  isolates with word joiners so they never break or reorder inside Hebrew text; `Fmt`
  caches `DateFormat`s per locale and 24-hour setting.
- `fl_chart` still uses the SDK Material library, so the app is wrapped in
  `MaterialUiCompatibilityBridge`.

## Testing

| Suite | What it covers |
|---|---|
| `app/test/domain` | Engine (DST weeks, biweekly, ranges, holidays, moves, numbering), stats, requirements, reminder planning |
| `app/test/core` | Repository (history kept, null clearing, cascade + undo), HLC, backup import/export; data safety: editor saves, import merge/replace, trash, snapshots, refused and corrected changes, sync pausing when the server is over its limit, rows from older app versions, test notification buttons; every per-class field through every move, here and on another device (`class_fields_test.dart`) |
| `app/test/drift` | Database upgrades from every earlier schema (`drift_schemas/`): the result matches a fresh database and existing rows survive |
| `app/test/widget` | Mark + undo, editor validation, unsaved-changes guard, empty state, developer mode; week tile layout; adaptive behavior per platform (desktop sidebar, shortcuts, right-click, list + details; iPhone dialogs and pickers; phone swipe) |
| `app/test_screenshots` | Renders every main screen offscreen to PNG (English/Hebrew, light/dark; phone, desktop 1440×900, iPhone) |
| `app/test_sync` | Two simulated devices against a local Worker: live sync, field merges, delete/undo. `random_sync_test.dart`: 3-5 devices do random things from a printed seed (edits at the same time, deletes, restores, imports, wrong clocks, closing the app, connections lost at an exact message); then every device and the server must hold the same data, and the newest change of every field must have won. `guest_join_test.dart`: the app's real sign-in with a guest's data (empty account, keep both, use the account's, switching, deleted data brought back), offline, cut off, and closed at every single step |
| `server/test` | Merge rules (incl. `ifAbsent`), validation, auth/PKCE, isolation, paging, revocation, WebSocket broadcast, corrections, one write per row per push, delete + restore, dataset resets, storage failures |

App tests run with `TZ=Asia/Jerusalem` so they cross real daylight-saving transitions.
