# User guide

## First launch

1. Pick a language (English / עברית) on the welcome screen.
2. **Continue without an account** — everything stays on this device — or **Sign in with
   Google** to sync (needs a build with sync configured, see [Setup](SETUP.md)).
3. **How do you want to add your courses?** (if you signed in to an account that already
   has data, you skip this: LecCheck brings your semesters and asks which one to open):
   - **Import from a screenshot** (recommended): a chatbot you already use turns a
     screenshot or file of your timetable into the semester and its courses (see
     [Importing a timetable with a chatbot](#importing-a-timetable-with-a-chatbot)).
   - **Add them myself**: **Set up your semester** (name, start and end dates, the day
     your week starts, and which days the week view shows; Hebrew defaults to an Israeli
     week, Sunday–Thursday), then **Add your courses** one at a time: the name, the
     course number (optional: Panopto finds recordings by it), then when its lectures,
     practices and labs meet (days, hours, room, every other week), with your week
     filling in below. **Add another course** or **That's all**; the ✕ stops there, and
     the courses added so far stay.
   - **Import backup**: everything from a LecCheck backup file.
4. **Tips**: after the first setup, Today, Week, Courses and Stats each show one short
   tip the first time there's something to show it on (on Home, under the first class to
   mark: how to mark it, with a little swipe animation). **Got it** puts it away; see them
   again from **Settings → About → Show the tips again**.
5. Add your courses: while a semester has none, Today shows **Add course** and **Import
   from a screenshot**, which adds the courses to that semester.
6. **Classes that already happened**: when a course's classes started before you added it
   (the semester started before you set LecCheck up, or you add a course in week 5), Today
   asks once what to do with them: **Mark all attended**,
   **Go through them** (one class at a time, with big **Attended**, **Watched** and
   **Missed** buttons; **Skip** leaves one for later, **Back** changes the one before), or
   **Leave them for now** (they stay under **Needs marking**).
7. **Get started** on Home lists what's left to set up, each a tap away: **Find class
   recordings** (Panopto in plain words, then its guide; or **My university doesn't use
   it**), **Turn on reminders** (the reminder settings in a sheet) and, without an
   account, **Sync your devices**. It goes away when everything is done or with ✕.

## Importing a timetable with a chatbot

A chatbot you already use (ChatGPT, Gemini, Claude or another) reads a picture of your
timetable and writes it in LecCheck's format; LecCheck never sees the picture. Start it
from **How do you want to add your courses?**, from **Import from a screenshot** on an
empty Today, or from **Settings → Import timetable with a chatbot**. A moving picture on
each step shows what to do (it stands still with "remove animations"). Four steps:

1. **Get a picture of your timetable**: a screenshot of the whole week, or a PDF, from your
   university's website or app, Google Calendar or anywhere else. Course numbers in it
   help LecCheck find Panopto recordings later.
2. **Send it to a chatbot**: tap **ChatGPT**, **Gemini** or **Claude**. LecCheck copies its
   instructions and opens that chatbot; paste them, attach the picture and send. For
   another chatbot, **Copy instructions** (or **Save as .md**). It talks to you in
   LecCheck's language, and may first ask about the semester's dates or which group is
   yours. You can skip the optional questions: course numbers, and whether attendance is
   required.
3. **Bring back its answer**: copy the chatbot's whole answer and come back; LecCheck is
   already on this step. Tap **Paste the answer** (or **Choose file**, or paste it in the
   box). If it can't be read, **Copy a message to the chatbot** copies what to tell it;
   paste that in the chat, then bring the new answer. The ✕ in the box's corner empties it,
   after a wrong paste.
4. **Check it**: the courses on a small week to compare with your picture. Tap a course to
   see everything the chatbot wrote: when and where, links, people and their emails, the
   website, required attendance. Then:
   - fill in whatever it left out (a name, a date, a day, a time);
   - choose which week an every-other-week class starts in, if it didn't say;
   - uncheck days off that do have classes;
   - turn **Add Jewish and Israeli holidays** on or off.

   **Add semester** adds a new semester and changes nothing else; from an empty semester's
   Today, **Add courses** adds them to that semester and keeps its name, dates and days off.

## Courses and meetings

**Add course** (**Courses → +**, the button on an empty Home screen, or Ctrl+N) asks one
question at a time, as in the first setup: the name, the course number, then when its
lectures, practices and labs meet, with your week filling in below. Once it's added,
**Edit details** opens the course editor below for the rest (color, short name,
contacts, requirement, links), and **That's all** goes back where you were. Adding a
course with no lecture, practice or lab asks first (**Save anyway** or **Add meeting**),
since it wouldn't show on Home or in Week; so does the editor. ✕ with a course half done
asks before dropping it. You can also tap an empty spot in **Week** (see below).

To change a course, open it and tap **Edit**:

- **Course info** — the name, with its color as a dot at the end of the name field (tap
  it for the palette). **Short name** and **Course code** wait behind
  **+** chips until you need them. The short name (e.g. "Calc 1") is shown in the Week
  view when the full name doesn't fit; for a long name, the chip suggests one
  (**Use "…"**).
- **Weekly schedule** — each meeting is one line ("Lecture · Sunday, 10:00–12:00 ·
  201"). Tap it, or **Add meeting**, to edit it in a sheet (a dialog on wide screens):
  the type (Lecture / Practice / Lab / Other), how it **repeats** (weekly, every other
  week from week 1 or from week 2, or once), the day, start and end time (the length
  shows under the end), room, and links (e.g. the Zoom link). A new meeting can be on
  several days at once (same time and room): LecCheck adds one meeting per day. A
  meeting is added only with **Add**; changes to an existing one apply as you make them.
- **One-time sessions** — a single date (a make-up class, an exam review). Add them from
  the editor, the Courses menu, a course page (the clock button), or Week.
- **A course's page** — its attendance with a square per class, the next class, classes that
  need marking and missed ones with a recording to watch (three of each, with **Show all**),
  then its schedule, contacts, notes and Panopto. **All classes** opens the whole list, with
  search and filters.
- **Attendance requirement** — set a minimum (50–100%) for all sessions or one type
  (e.g. 80% of practices). Choose whether watching a recording counts as attending.
- **Contacts** — the lecturer and teaching assistants, each with a name, a role and an
  email. The course page lists them with buttons to send an email or copy the address.
  A course's existing lecturer becomes its first contact.
- **Notes & links** — notes, the course website and extra links.

The requirement, contacts, and notes and links are rows with a summary that open when
tapped.
On wide windows, the editor shows two columns: the course on the left, its schedule on
the right.

Editing a meeting's time keeps all its marks and notes. If you move a meeting to another
**weekday** mid-semester, LecCheck asks whether the change applies to **all weeks** (each
session's marks and notes move to the new day of its week) or **from this week on** (past
weeks keep their old day and marks; every-other-week meetings keep their weeks).
Removing a meeting with marked sessions offers to **end it this week** instead, so its
past sessions stay in your stats. Changing a semester's dates warns when marked sessions
would fall outside them, and adds the holidays you chose for the new days.

Leaving the editor with unsaved changes asks first; deleting a course can be undone from
the snackbar.

## Marking attendance

Every session has a status:

| Status | Meaning | Counts in attendance % |
|---|---|---|
| Pending | Not marked yet | — |
| Attended | You were there | yes |
| Watched recording | You caught up from the recording | in "with recordings" |
| Read the summary | You caught up from the summary | in "with recordings" |
| Missed | You weren't there | yes (absent) |
| Skipped | Not relevant / skipped on purpose | not in %; counts as an absence for requirements |
| Canceled | The class didn't happen | no |

**Attendance %** = attended ÷ (attended + watched + read the summary + missed), over
sessions that have started. **With recordings** counts watched and read the summary as
well. Each course's attendance requirement decides for itself whether recordings count.

**Sessions that don't count**: when a course doesn't take attendance in a session (say,
the first lecture), open it and turn off **Counts toward attendance** (or right-click it).
It keeps its status, but is left out of the percentages and the requirement:
a requirement of 80% of 10 lectures becomes 80% of 9. Lists show it with a small ✓̸ icon.

Ways to mark:

- **Home → Now card**: the buttons under a session in progress.
- **Needs marking** list: tap ✓ / ✗, or **swipe right** for attended and **left** for
  missed (also in Hebrew). **Mark all attended** marks the whole queue.
- **Long-press** any session (list or week grid) for all statuses.
- **With a mouse** (desktop): hover a session that has started to get ✓ / ✗. **Right-click**
  a session for Counts toward attendance, Details, Open link, Show in Week and Go to
  course (statuses are in its details, or long-press).
- **Keyboard**: with session details open, press **1–6** for attended, missed, watched,
  read the summary, skipped, canceled.
- **Session details** (tap a session): pick a status — tap it again to clear it.
- **Notifications** and the **home-screen widget** (below).

Every mark shows an **Undo** button for a few seconds. Marking **Attended** on a session
that hasn't started yet asks first ("This class hasn't started yet"), since it's usually
the wrong day; every other status, and a session that has started, is marked right away.

## Session details

Tap any session to see its date, time, room and lecturer, and to:

- set the status,
- type its **subject**, one line on what it was about ("Chapter 3"; saved
  automatically). It shows on Home's card and under the course name in the lists of
  classes, and All sessions' search finds it,
- write **notes for this session** (saved automatically),
- paste a **recording link** (with an open button),
- open course and meeting links,
- **Show in Week** (at the end of the date line, also in the right-click menu): Week opens
  at the session's week and hour, and a ring pulses around it (on big windows it's also
  shown beside the week). Not offered inside Week, where the session already is,
- **This week only**: change the date, time or room of just this session (e.g. a room
  change), and undo that later,
- remove a one-time session.

## Panopto recordings (experimental)

LecCheck can fill in recording links by itself from your university's Panopto (HUJI's is
`huji.cloud.panopto.eu`), so missed classes show under **Stats → Catch up on recordings**.

Set it up once, on one device (a computer is easiest): **Settings → Panopto recordings →
Set up**, and follow the steps:

1. Open Panopto in the browser and sign in.
2. Open your picture or initials at the top → **User Settings** → **API Clients** →
   **Create a new API Client**.
3. Client Name `LecCheck`, Client Type **Mobile or Desktop Application**, and as the
   Redirect URL the address the app shows (Copy button), exactly. Leave the rest empty.
4. **Before you close Panopto's window**, copy the **Client ID** and **Client secret** it
   shows into LecCheck (each field has a Paste button): Panopto shows the secret only once.
   Closed it already? Open the client under **API Clients** and click **Generate** for a new
   secret. Then press **Connect**; you sign in to Panopto once more in the browser.

Then:

- LecCheck finds each course's Panopto folder by its **course number**. To pick another
  folder (or none), open the course: the **Panopto recordings** part has a **Change**
  button that searches folders or takes a pasted folder link.
- **Folders inside the course's folder are read too**, at every level (for example
  Lectures and Recitations, each with a folder per week). The course page says which:
  "Also reads: Lectures, Recitations".
- A class gets the recording that started closest to its time (moved sessions included),
  once the recording is finished. Canceled sessions get none.
- Lectures get lecture recordings and practices practice ones. LecCheck tells them apart by
  the closest clue: the recording's description, then its name ("תרגול 3", "Lecture 5"),
  then the folder it's in ("Recitations", "קבוצה 2"), then the folders above. A number
  after the type is the class's number, not a group.
- When several groups are recorded at your class's time (two practice groups, say), the
  course page asks **which group's recordings are yours**, with a suggestion from links you
  pasted before or from the room. The answer is remembered; **Change** next to it on the
  course page shows the groups recorded at that time and switches to another one (or
  **Choose group** before any question came). If at least two links you pasted into that
  class all point to one group, LecCheck takes that group without asking.
- **Find in Panopto** (the search button by a class's recording link) finds that class's
  recording right away. When several groups were recorded and you haven't said which is
  yours, it asks and remembers it. If you pasted a different link, it asks before replacing
  it. If nothing fits, it says why (not over yet, still processing, another group's
  recording…) and lets you **Pick a recording** from that day's.
- A lecture, practice or lab that's never recorded: edit the course, tap it and turn on
  **Never recorded**. LecCheck stops looking for its recordings; links it already has stay,
  and you can still paste one.
- Found links are marked **Found in Panopto** in the session. A link you paste always wins.
- Removing a link asks what to do next: for a link you pasted, whether Panopto may fill in
  the recording; for one Panopto found, whether it was the wrong recording (**Put it back**
  if not). A link you remove stays removed unless you say otherwise.
- With Developer mode on, **Matching details** (in Settings → Panopto recordings) shows why
  each session got a link or not, and can copy it all as text for a bug report.
- It looks when the app starts or comes back (at most every 3 hours), on Android once a day
  in the background, and when you tap **Look for recordings now**. These automatic looks
  ask Panopto only for recordings added since the last one, and skip a course whose
  finished classes all have a link. **Look for recordings now**, **Look now** on the
  course page, **Find in Panopto** and changing a folder or group read everything again.
- While it looks, a bar under **Look for recordings now** fills course by course and says
  what it's reading. Then "Found 3 new links" (or "Nothing new") opens **Found recently**:
  every link found in the last 7 days; tap one to open its class.
- **Look after each class** (on unless you turn it off, per device): while LecCheck is
  open, it looks for a class's recording 15 minutes after the class ends, and again after
  30 minutes, 1 hour and 2 hours if it isn't there yet.
- **Your other devices** (signed in to LecCheck) don't need the setup: Settings →
  Panopto recordings shows **Set up on …** with **Use it here**. Tap it, open LecCheck on
  the device you set it up on, check that both show the same 6-digit code, and tap
  **Allow** there. Every device then shares one Panopto sign-in and looks for recordings;
  the 3 hours between looks count for all of them. Devices you don't pair still get the
  links through sync.
- Your Panopto Client ID, secret and sign-in are encrypted on your devices. The LecCheck
  server keeps them for your other devices but can't read them. Without a LecCheck
  sign-in they stay on the device.
- **Disconnect** on one device or on all of them. "All my devices" asks Panopto to cancel
  the sign-in. Tick the box to also remove every link it found.

## Home

- Semester progress (week X of N).
- **Now / Next** card with a countdown and a link button.
- **Needs marking** — sessions that started and have no status, newest first.
- **Today's schedule** and **Coming up** (the next 6 days).
- **All sessions** — search by course, code, lecturer, room, subject or notes; filter by course,
  type or status; switch between past (newest first) and upcoming.

## Week

- Swipe left/right to change weeks (on tablets and desktop also the ‹ › buttons); the
  calendar button jumps to any date, the sun button back to today.
- Today's column is highlighted with a moving "now" line.
- Each session shows its course name first, over as many lines as fit, with long words
  shrunk a little to fit. When the full name doesn't fit, the course's short name is
  shown; without one, LecCheck shortens the name itself: small words go first ("to",
  "of"; "של", "על"), then long words are cut ("Infin. Calc. 1", "חשבון אינפי׳ 1"). Then come the room and the start time; the time is left out first in
  short sessions. A ✓ / ✗ shows how you marked it.
- **Add from the grid**: tap an empty spot for an hour there (from the half hour
  before the tap), or drag out the time: with the mouse on desktop, or long-press and
  drag on a phone (15-minute steps). **Quick add** opens beside it (a sheet on phones):
  pick a course, or **New course** and type its name right there; **Weekly** or
  **One-time**; the type; an optional room. **Save** adds it (with **Undo**), and **More
  options** opens the course editor with all of it filled in.
- **Move a session** (desktop): drag it to another time or day of the week, or drag its
  bottom edge to change when it ends; a ghost shows where it lands. A weekly meeting
  then asks **This week only** (like "Change date, time or room") or **Every week** (the
  meeting itself changes, and the sessions' marks move along with them). A snackbar
  offers **Undo** for a few seconds.
- The hours shown are at least 8:00–18:00, more when your schedule needs it; pinch with two fingers to zoom (desktop: Ctrl +
  mouse wheel or a trackpad pinch). The zoom is remembered on each device; on desktop the
  default fills the window.
- On large windows, a click shows the session's details in a panel beside the grid.
- Tap a day header to mark it as **no class** (holiday, strike, exam day — with an
  optional reason) or restore it. Sessions that day show as canceled; your own marks stay
  and come back if you restore the day. On desktop, hovering a holiday's header shows
  its name.

## Holidays

**Settings → Semester → Jewish and Israeli holidays** lists the holidays that fall in the
semester's dates, each with its days. Tick the ones without classes; the suggestion is
the usual days off at Israeli universities (Rosh Hashana, Yom Kippur, Sukkot, Purim,
Pesach, Yom HaAtzmaut and Shavuot, each with its eve). Hanukkah, Yom HaShoah,
Yom HaZikaron, Lag BaOmer, Yom Yerushalayim, Tisha B'Av and the minor fasts are there to
tick if your institution gives them off. **Dates as in Israel** can be turned off for
two-day festivals, as abroad.

A new semester can start with the suggested holidays (a switch in the semester form). A
single holiday day can be restored from the Week (tap its day header); saving the
holidays again keeps it restored unless you untick and tick that holiday. Holidays sync
to your other devices like any no-class day.

## Stats

- **This semester**: the week, the attendance ring (classes you attended), **with
  recordings** as a second number, and one bar of every class of the semester: attended,
  watched, read the summary, missed, skipped, not marked yet and still to come. Tap
  **Not marked** to go mark them on Home.
- **By course**: one row per type (lecture, practice, lab), one square per class in date
  order, colored by what happened; empty squares are classes still to come, faint ones
  don't count toward attendance. Tap a square to open that class (hover or long-press
  for its date and status). Under the rows: the requirement ("Can miss 1 more"), a note
  when recordings don't count toward it, and the course's numbers.
- **Catch up on recordings**: missed sessions that have a recording link.

## Reminders

**Settings → Notifications**:

- **Before class** — 5, 10, 15 or 30 minutes before each session, with the room and an
  **Open link** button when the course or meeting has a link.
- **After class: how was it?** — 0–30 minutes after a session ends, with **Attended**
  and **Watch later** buttons. Attended is recorded without opening the app (and syncs if
  you're signed in). Watch later only closes the reminder: nothing is marked, and the
  class waits under Needs marking. Only sessions still pending get this reminder, and
  marking a session in the app takes its reminder off the screen.
- **Send a test notification** to check it works. If nothing can be shown, it says why.
- **Per course**: a course page has **Reminders for this course**, to turn them off for
  one course (e.g. one you only watch as recordings) on this device.

Permission is requested when you switch a reminder on. If the phone blocks LecCheck's
notifications later, **Home** shows a warning with an **Allow** button (it opens the
system settings when Android won't ask again). On Android, **Settings → Notifications**
also points out what can delay or stop reminders: exact alarms, battery optimization,
restricted background use, and, on some phones, autostart.

Canceled sessions get no reminders, and a session marked **Skipped** ahead gets no
"class starts soon". Reminders are planned up to three weeks ahead (two on iPhone) and
kept up to date as you edit (also when you leave the app right after), when you open the
app, and once a day in the background. They follow every
semester running then, whichever semester you're looking at. On Linux they fire while
LecCheck is running (also right after the computer wakes up; ones that are no longer
useful, like "class starts soon" for a class already under way, are skipped). Windows has
no reminders yet.

## Updates

On Android, Linux and Windows, LecCheck checks for a new version every time it starts. When there is one,
the **update window** opens when you start LecCheck, with what's new in it, and
**LecCheck X is available** appears at the top of Settings (and on Home, until **Later**).
**Later** asks again the next time you start LecCheck.

- The window says how big the download is. **Update** shows each step there: the
  download (size and speed; **Cancel** stops it), the check that the file is exactly the
  one released (it's read back and its SHA-256 must match the signed list of releases),
  then the install. On Android, the system then asks you to confirm the update; the first
  time, allow LecCheck to install apps. Your data stays.
- **Linux (Flatpak)**: Flatpak downloads and installs the update. The first time, your
  desktop asks whether LecCheck may update itself: choose **Update**. Flatpak checks the
  repository's signature ("Verified by Flatpak"), and **Restart** starts the new version.
  If you chose **Deny**, or a new version needs new permissions, the window says so and
  gives the command to run instead; `flatpak update` and software centers update it too.
- **Windows**: after the download and the check, **Restart** closes LecCheck and runs the
  new setup, which shows its progress and opens the new version when it's done.
- When something goes wrong, the window says what (no connection, not enough space, a
  file that doesn't match) and **Retry** tries again.
- LecCheck only offers releases from a list signed by the release build, so a changed
  list or file is never installed.
- **Download** appears instead for releases before 2.0.0-beta.8, for Linux builds that
  aren't the Flatpak, and on Windows for a LecCheck its setup didn't install: it opens the
  release page.
- **What's new** opens the release notes, and **Skip this version** hides it until the
  next one.

### Windows: installing

LecCheck for Windows is experimental. Download `LecCheck-…-windows-setup.exe` from the
[release page](https://github.com/Emanuel4100/LecCheck2/releases) and run it: it installs
LecCheck for you only, without asking for admin rights (64-bit Windows 10 version 1903 or
later, or Windows 11). The setup isn't signed yet, so Windows may say **Windows protected
your PC**: choose **More info**, then **Run anyway**. Updates after that come from inside
the app. If LecCheck is open when you run the setup, the setup closes it for you. Uninstall
it in **Settings → Apps**: it asks whether to delete your data too. Choose **No** (the
default) and your data stays, and comes back if you install it again.

### Linux: moving to the Flatpak

Since 2.0.0-beta.15, LecCheck for Linux is a Flatpak (2.0.0-beta.15 was the last
`install.sh` version). An `install.sh` install shows **LecCheck is moving to Flatpak** on
Today and in Settings, and a window when it starts:

1. **Your data**: signed in, everything is synced first, and you sign in again in the
   Flatpak. Otherwise **Save a backup…**, then in the Flatpak **Continue without an
   account** and **Import backup**.
2. **Install the Flatpak** for your user (Flatpak itself must be installed:
   [flatpak.org/setup](https://flatpak.org/setup/)). The first time, its runtime downloads
   too (about 300 MB, shared with other Flatpak apps).
3. **Remove this version**: the old app goes; its data stays in
   `~/.local/share/com.leccheck.app` as one more backup (delete it once you're happy).
4. **Open LecCheck** starts the Flatpak.

Betas get betas and stable releases; stable versions get stable releases. Turn it off,
or check right away, in **Settings → About**. If you installed LecCheck with Obtainium,
Obtainium updates it instead. On iPhone, AltStore and SideStore handle updates.

## Reporting a problem

**Settings → About → Report a problem**: describe what happened, optionally add an email
for a reply, and choose whether to include diagnostics (app version, device, reminder and
sync state, and the recent log, which can mention course names). **See what's sent**
shows everything before you send. Reports go privately to the developer. Without a
connection they wait on the device and are sent later.

If the app hit an error last time, Today offers to report it (**Not now** dismisses it).

## Home-screen widget (Android)

Long-press your home screen → Widgets → **LecCheck**. The widget lists today's sessions
in your wallpaper colors; once a session starts, ✓ / ✗ buttons appear to mark it in one
tap (that session's "how was it?" reminder is then dropped). It holds a week, so it moves
on to the next day by itself; after a week without opening LecCheck it asks you to open
it. Tap the widget to open the app.

## Sync and accounts

**Settings → Account → Sign in with Google.** The sign-in opens in your browser.

- **Signing in on a new device** brings your account's data, then asks **Which
  semester?**: open one of your semesters, or **Start a new semester**. A brand-new
  account goes straight to setting up its first semester.
- **Data you created before signing in**: when your account is empty, it's added to the
  account. When the account has data too, you're asked: **Use my account's** (this
  device's data goes to an automatic backup first, see Settings → Data) or **Keep both**.
- If this device holds data from a *different* account, you're asked before it's replaced.
- If your account's cloud data was deleted in the last 30 days, signing in offers to
  **Bring back** it.
- The cloud icon in the top bar shows sync status (synced / syncing / offline). Click
  it, or **Sync now** under Account, to sync now: the icon turns, then says **Up to
  date** or that it couldn't sync. Right-click or long-press the icon for Settings.
  Changes made offline sync when you're back online.
- If LecCheck can't read your saved sign-in (on Linux, when the system keyring doesn't
  answer), Account and Today say so with **Retry**: you're still signed in.
- Changes the server refuses are kept on the device and listed under Account with a
  **Retry** button. If the sync server is busy (for example, it reached its free daily
  limit), Account shows **Sync paused until** a time; your changes wait on the device.
- **Sign out** — keep a copy on this device (unsynced changes sync when you sign back
  in), or remove it (an automatic backup is saved first).
- **Sign out on all devices** — revokes every session (it asks first, and does nothing
  if the server can't be reached).
- **Signed out on a device that keeps the account's data**: changes you make there wait,
  and **Home** says how many, with a **Sign in** button. Refused changes and "update
  LecCheck to keep syncing" also show on Home.
- **Delete cloud data** — asks you to type **DELETE** first, then removes your data from the server (this device keeps a copy;
  the server keeps a copy for 30 days in case it was a mistake). Other devices are signed
  out but keep their copy; if one of them signs in to the account again, its copy syncs
  back up.
- **Bring back deleted cloud data** — within those 30 days, Settings → Account shows when
  the data was deleted and brings it back to every device (signing in to the emptied
  account offers the same).

## Phones, tablets and desktop

The layout follows the window size, and the controls follow the device:

- **Phones**: bottom navigation; details and pickers open as bottom sheets.
- **Tablets and wide windows**: a navigation rail with an **Add** button (new course or
  one-time session; **Create** on desktop); Today and Stats in two columns; **Courses** shows the list and the
  selected course side by side; **Settings** has categories on the left.
- **Large desktop windows**: a sidebar with the logo, sync status, a **+ Create** button
  (new course or one-time session) and a month calendar: click a day to see its week in
  Week. The week you're looking at is highlighted, days with classes have a dot, and
  no-class days are dimmed (hover for the reason). Week gets a details panel.
- **iPhone**: iOS switches, alerts and date/time wheels.
- **Desktop**: a denser layout with smaller corners and one-line title bars, right-click
  menus, hover actions, keyboard shortcuts, time fields you can type into, and only one
  LecCheck window at a time (launching it again brings the window forward). Settings
  keeps the sidebar, so the tabs are one click away. On Linux the window opens at the size
  you left it (and maximized if it was).
- **Fast screens on Linux** (experimental): on a monitor faster than 60 Hz (100, 120,
  144 Hz…), turn on Settings → Appearance → **Smooth on fast screens** and LecCheck moves
  at the monitor's rate on Wayland desktops (GNOME, KDE, Hyprland, Sway…), as it does on
  Windows, from the next time it starts. It's off by default, at 60 frames a second. If
  LecCheck doesn't look right with it on and you can't reach Settings, this turns it off
  before LecCheck opens: `flatpak override --user --env=LECCHECK_FRAME_PACING=flutter
  com.leccheck.app` (undo with `--unset-env=LECCHECK_FRAME_PACING` in place of
  `--env=…`).

### Keyboard shortcuts

Ctrl on Linux and Windows (⌘ on a Mac). **F1** shows this list in the app.

| Keys | Action |
|---|---|
| Ctrl+1 … 4 | Today, Week, Courses, Stats |
| Ctrl+N / Ctrl+Shift+N | New course / one-time session |
| Ctrl+F | Search all sessions |
| Ctrl+R or F5 | Sync now |
| Ctrl+, | Settings |
| ← → or PgUp PgDn | Previous / next week (Week tab) |
| Shift+wheel, or the wheel over the day names | Previous / next week (Week tab) |
| T or Home | This week |
| Ctrl+Z | Undo the last change (Week tab) |
| Ctrl+= / Ctrl+− / Ctrl+0 | Zoom the week in / out / reset |
| 1 … 5 | Mark the open session |
| Ctrl+S | Save (course and semester editors) |
| Esc | Close / back |

## Appearance and settings

- **Color theme**: Wallpaper (Material You, Android 12+; on desktop "System accent"; not
  on iPhone), Ocean, Sunset, Forest, Grape, Rose, Mono. **Mode**: system / light / dark, plus **Pure black** for OLED screens.
- **Language**: system, English or Hebrew. **24-hour time** and **session numbering**
  (#1, #2… per course and type). **Week direction** (on this device). On Linux,
  **Smooth on fast screens** (experimental; see "Phones, tablets and desktop").
- **Semesters**: switch between semesters (tap), edit, delete (undoable), add another.
- **Holidays and no-class days**: add date ranges with a reason.
- **Data**: export a JSON backup of all semesters, or import one — including backups from
  the old LecCheck app. Importing first shows what will be removed, changed and added,
  course by course, with how many marks differ: **Add missing** (the default) never
  changes your data; **Replace** overwrites it, after an automatic backup.
  **Automatic backups** (daily, and before imports, restores, sign-out and account
  switches) can be restored, with the same page first; **Recently deleted** brings back semesters and courses
  deleted in the last 30 days.
- **This device**: Android — add the home-screen widget; desktop — keyboard shortcuts;
  iPhone — a reminder to refresh the app in AltStore/SideStore every week.
- **About**: version, license (GNU GPL v3 or later) and the source code.

### Developer mode

For testing on a real phone: tap **Settings → About → Version** 7 times, then open
**Settings → Developer → Developer tools**. It can show and schedule test notifications
(including an after-class reminder whose buttons you press with the app closed),
reschedule reminders, pretend the sync server is busy, check the database, update the
widget, and show device details: Android version, battery optimization and time zone.
It also keeps a **log** of errors and of what notification and widget buttons did in the
background. **Copy diagnostics** puts all of it on the clipboard to paste into a bug
report. Switch it off at the top of the same page.

## Moving from LecCheck v1

Export in the old app (**Settings → Data → Export schedule**), uninstall it (it was
signed with a different key), install LecCheck 2, then **Settings → Data → Import
backup**.

## Where your data lives

Each device keeps a SQLite database and its automatic backups (Linux:
`~/.var/app/com.leccheck.app/data/com.leccheck.app/`, or
`~/.local/share/com.leccheck.app/` for `install.sh` installs; Windows:
`%APPDATA%\LecCheck\`; backups in `snapshots/`). Android's backup to your
Google Drive and iPhone's iCloud backup include them, so a new phone gets them back
(sign in again after a restore). When signed in, the server stores your rows in your own
private storage unit; nobody else's data is ever mixed with yours.

### If LecCheck can't open your data

LecCheck checks its data file at every start. If the file is damaged or doesn't open, it
says so and offers, best first:

- **Repair**, when everything in the file can still be read: nothing is lost.
- **Restore the data from before the update**, when a new version couldn't change how your
  data is stored. LecCheck copies your data before every such change (the last two copies
  are in the `before-update` folder beside the database), and changes nothing without one.
- **Restore the backup** from the newest automatic backup, or **Choose a backup**. Changes
  made after it may be missing; with an account, what you synced comes back too.
- **Try again**, for example after freeing space on the device.
- **Start without a backup**, or **Save a copy of the file**.

The old file is always kept, in the `damaged` folder beside the database. If the file is
gone altogether, the welcome screen offers this device's automatic backups.
