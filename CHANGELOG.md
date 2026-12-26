# Changelog

## 2.6.0-beta — 2026-12-26

- **New themes**: Paper, Lagoon, Forest, Blossom and Grape, each with a background, cards
  and accent of its own, in light and dark. With Pure black on, the cards keep a tint of
  the theme. The system's color and your own color now tint the background and cards
  too. Your theme becomes the closest new one; Amber and Sunset become your own color, in
  the same shade.
- **Choosing a theme**: Settings → Appearance shows every theme at once, each as a small
  picture of LecCheck.
- **Course colors** are the same in every theme; the theme's color no longer shifts them.
- **Add course**: Next no longer turns gray when a class time is half filled in. It shows
  what's missing (a day, the start or the end), and a time you left empty is skipped.
- **After class**: the reminder has two buttons, Attended and Watch later. Watch later
  only closes it: nothing is marked, and the class waits under Needs marking.
- **Shorter course page**: attendance with a square per class, the next class, what needs
  marking or watching, then the course's details. **All classes** opens the full list, with
  search and filters.
- **Never recorded**: a switch on each lecture, practice or lab for ones that aren't
  recorded, so LecCheck stops looking for them in Panopto. Links already there stay, and
  you can still paste one. It shows once Panopto is in use.
- **The chatbot import shows what to do**: the picture on each step now moves. It takes a
  screenshot of the week; pastes, attaches and sends in the chat; and carries the copied
  answer onto the Paste button. Then your classes drop into the week, one by one. The
  pictures stand still when your device asks for less motion.
- **The chatbot import understands more answers**: names with quotation marks (חדו"א,
  ד"ר), course numbers without quotes, days in Hebrew, and small slips in the file no
  longer stop it. If an answer still can't be read, a button copies a message that tells
  the chatbot what to fix.
- **More from the chatbot**: lecturers and assistants with their emails, the course
  website, Zoom links, classes held in part of the semester, which week an every-other-week
  class starts in, days off, and required attendance. It talks to you in LecCheck's
  language.
- **Check everything before adding it**: tap a course to see all the chatbot wrote, leave
  out days off that aren't, and add the Jewish and Israeli holidays, as in a semester made
  by hand. Coming back from the chatbot goes straight to pasting its answer.
- **Messages on a computer** ("Marked as Attended", Undo) are a small box in the bottom
  corner, as wide as their text, instead of a bar across the window.
- **Undo goes after a few seconds**, on phones too. It used to stay until you pressed it.
- **Signing in with data already on the device** is safer when it's interrupted. Closing
  LecCheck while it asked about switching accounts could put the first account's data into
  the second, and closing it at one moment of signing in could leave this device's data
  out of the account. "Keep both" now saves an automatic backup first, too.
- **Bringing back deleted cloud data** no longer replaces what you marked since deleting
  it. When the connection drops on the way, LecCheck says so and you can try again.
- **Restoring a course you deleted before signing in** now brings it back on your other
  devices too, not only on this one.

## 2.5.0-beta — 2026-12-26

- **Getting your data back**: when the file with your data is damaged or doesn't open,
  LecCheck no longer stays on an empty screen. It says what happened, and repairs the file
  when everything in it can still be read, or goes back to an automatic backup; the old
  file is kept. LecCheck checks the file at every start. If the file is lost altogether,
  the welcome screen offers this device's automatic backups.
- **A copy before every update of your data's format**: when a new version has to change
  how your data is stored, LecCheck copies it first, and changes nothing if it can't. If
  the change fails, your data stays as it was, and you can go back to it from the same
  screen. The last two copies are kept.
- **See what a restore will change**: restoring an automatic backup or importing a backup
  file first shows a page with the semesters and courses that will be removed, changed or
  added, and how many marks and meetings differ in each course. For a file you can switch
  between **Add missing** and **Replace** and compare. A backup that can't be read, or that
  changes nothing, now says so.
- **Import backup on desktops that put windows side by side**: choosing the file no longer
  ends in nothing happening when the file window made LecCheck narrower.
- **Sync with a wrong clock**: on a device whose clock was more than 5 minutes fast, a
  change made while offline could come back over a newer one, and a new change could lose
  to an older one from another device. The newest change now wins.

## 2.4.0-beta — 2026-12-23

- **A subject for each class**: one line on what a class was about ("Chapter 3",
  "Midterm review"), typed in the class's details above the notes. It shows on Home's card,
  under the course name on the class cards (the course page, All sessions, Needs marking)
  and in Week's tooltip on desktop, and All sessions' search finds it.
- **Show in Week**: a class's details (at the end of its date line) and its right-click
  menu open Week at that class's week and hour, and a ring pulses around it three times
  (it stays still with "remove animations"); on big windows its details show beside the
  week.
- **A shorter right-click menu**: it no longer lists every status; it has Counts toward
  attendance, Details, Open link, Show in Week and Go to course. Mark with the ✓ / ✗ on
  hover, long-press, or the class's details.
- **Attended, before the class**: marking Attended on a class that hasn't started yet asks
  first ("This class hasn't started yet. Mark it as attended anyway?"), wherever you mark
  it: its details, a swipe, the ✓ button or long-press. Skipping or canceling a class ahead
  of time doesn't ask.
- **A smooth light/dark switch**: switching between light and dark, or to another color
  theme, no longer stutters (about half of its frames were lost on a 100 Hz screen). The
  new colors are drawn once and the old ones fade out. With "remove animations" it
  switches at once.
- **Days off in Week**: a day off, and a day with every class canceled, has a square box on
  top, like its column below; it has no holiday icon any more, only its name at the
  column's top; and a thin line separates the days on top, like the grid's lines.
- **The marks in Hebrew** say what you did: the buttons are נכחתי, פספסתי, צפיתי בהקלטה,
  קראתי סיכום, דילגתי and בוטל, and a marked class says נוכח, נעדר, נצפתה הקלטה, נקרא
  סיכום, דולג or בוטל; the sentences that name a mark follow.
- **Data from a newer LecCheck**: when an older LecCheck is installed over a newer one (an
  older APK, Flatpak or Windows setup), it no longer stays on an empty screen. It says the
  data is from a newer LecCheck, leaves it exactly as it is, and offers Update and the
  download page; after updating, the data opens as it was.
- **Nothing missing after an update**: a device that was on an older version while another
  one synced something it didn't know yet now gets it after updating. The first sync after
  an update that adds to the data downloads everything once.

## 2.3.0-beta — 2026-12-20

- **Stats, the honest record**: attending and catching up are never mixed. The big
  percentage counts only the classes you attended; **With recordings**, the classes you
  watched or read the summary of as well, is a second number, and the course rings on
  Courses and on each course count only attended too. One bar shows every class of the
  semester (attended, watched, read the summary, missed, skipped, not marked yet, still to
  come), and each course has a row of squares per type, one square per class: tap one to
  open that class. The streak, the weekly chart, By type and Past sessions are gone.

- **New icon**: a month of class days, one square per class, and the classes you attended
  draw a check. On the home screen and app list on every platform, the notification bar,
  the splash screen, the Windows setup, the website and inside the app.

- **Add course, a question at a time**: Add course opens the step-by-step course builder
  from the first setup (the full editor is for editing), and goes back where you were.
  Once a course is added, **Edit details** opens the editor for its color, contacts,
  requirement and links. Saving a course with no lecture, practice or lab asks first,
  in the builder and the editor, and closing the builder with a course half done asks
  before dropping it.

- **Classes that already happened, for every course**: Home asks what to do with the
  classes that happened before a course was added (mark them all attended, go through
  them, or leave them for now) whenever you add one late, in any semester, not only after
  the first setup.

- **What's new since your version**: when you're several versions behind, the update
  window shows what changed in every version since yours, newest first, each under its
  own heading, instead of only the newest. It works from your next update on.

- **Clear the chatbot's answer**: in the chatbot import, a ✕ in the corner of the box
  for the chatbot's answer empties it in one tap, after pasting the wrong thing.

- **Smooth on fast screens (experimental, Linux)**: LecCheck no longer sometimes makes two
  frames for one refresh of the screen, which was wasted work that the compositor threw
  away. Settings → Developer → Rendering no longer counts the ticks Flutter asks for after
  each mouse movement as frames made. Known: scrolling a busy page like Week still loses
  about 1 frame in 11 on a 100 Hz monitor; the fix is planned for 2.4.0-beta.

- **Server**: `MIN_APP_BUILD` now stops old Android apps (their per-ABI APKs report
  1000 × ABI + build, which always passed) and apps that were already connected when it was
  raised (live sync stays connected through deploys). The usage events record what the
  server refused and why, and the deep health check says when the bug-report token
  expires.

## 2.2.1-beta — 2026-12-08

- **Smooth on fast screens on Linux (experimental).** On a monitor faster than 60 Hz (100,
  120, 144 Hz…), LecCheck on Linux can now move at the monitor's rate, as it does on
  Windows, instead of 60 frames a second, which on a 100 Hz screen looks jerky when
  scrolling. Turn it on in Settings → Appearance → **Smooth on fast screens**; it applies
  the next time LecCheck starts. It works on Wayland desktops (GNOME, KDE, Hyprland,
  Sway…). If LecCheck doesn't look right with it on and you can't reach Settings,
  `flatpak override --user --env=LECCHECK_FRAME_PACING=flutter com.leccheck.app` turns it
  off before LecCheck opens.
- Settings → Developer → Rendering shows whether frames follow the screen, and how many of
  the frames LecCheck made really reached it.

## 2.2.0-beta — 2026-12-07

- **Choose which way Week runs.** Settings → Appearance → **Week direction**: Automatic
  follows the language as before, or pick **Left to right** or **Right to left** whatever
  the language is. The hours move to the side the week starts from, and the arrows, swipes
  and ←/→ keys go forward along the days. The month in the desktop sidebar and the round
  day buttons in forms follow it too; class names still read as your language does.
- **Report a problem works.** Reports now reach the developer. If they can't be sent
  right now, the page says so when you open it, before you write anything, and after
  **Send** it says what really happened: sent, saved to send later, switched off for now,
  or too many today. A long log no longer makes a report too big to send.
- **Course buttons that fit.** Under Needs marking, the buttons for each course go onto a
  second line when they don't fit, instead of running off the screen (on a computer they
  couldn't be reached at all). A long name ends with "…", and the whole name shows when
  you point at it or press and hold.

## 2.1.1-beta — 2026-12-06

- **Settings → Appearance is smooth again.** Choosing a color theme or switching light and
  dark no longer stutters, most noticeably on Windows: LecCheck now works out each theme's
  colors once instead of on every frame of the change.
- **Smoother window resizing on Windows and Linux.** Dragging the window's edge no longer
  redraws every screen at each step, only when the layout actually changes.
- **A friendlier Windows setup.** Fewer pages to click through, LecCheck's own colors and
  icon, and if LecCheck is open the setup closes it for you. Installed apps now shows the
  publisher as **LecCheck**. Uninstalling asks whether to delete your data too: **No** is
  the default and keeps it for a later install.
- **Updates install quietly, and say so.** After **Restart**, LecCheck shows "Updating
  LecCheck…" for a moment, closes, and opens again with the new version a few seconds later,
  with no setup window in between on Windows. It then says **Updated to …** once, with
  **What's new**, or that the update didn't install so you can try again. If the setup
  runs into a problem, its message still shows.

## 2.1.0-beta — 2026-12-05

- **New version numbers.** From this release, the version says what changed: the middle
  number goes up with new features and redesigns, the last one with fixes (2.1.0, then
  2.1.1 for a fix). It stays a beta until it's ready.
- **Today is now Home**, with a house icon: it shows more than today's classes.
- **Needs marking, one course at a time.** When classes wait in two or more courses,
  buttons above the list show one course's classes. **Mark all attended** asks first now,
  and marks only the classes shown.
- **Tapping "How was class?"** opens that class, to mark it or add a note.
- **The semester form**: "Week starts on" is a menu, and the days shown in the week are one
  row of round buttons, like the days of a meeting and of the course builder.
- **Deleting a semester** says which one, and how many courses go with it.
- **Find in Panopto** is in every class's recording field. Where this device can't look,
  it says why: Panopto isn't set up yet, it's set up on another device, or its sign-in
  expired, with the button that fixes it.
- **Fixes**: Home's **Open link** could open a course's email address instead of its class
  link; emails and phone numbers are skipped now, and an email address saved as a link
  opens your mail app. Pasting LecCheck's instructions into the chatbot import's reply box
  offered to add the example course; it now says to paste them into the chatbot. The new
  semester's name can always be changed before adding it, also when the chatbot wrote one,
  and stays when you go Back. Its list of courses showed the number of meetings beside the
  name when the name ended in a letter or digit of the other language ("חדו"א I").

## 2.0.0-beta.26 — 2026-12-02

- **Fix: on Linux, LecCheck opened no window** after Flathub's graphics update of November
  30 (Mesa 26.2.8 for the freedesktop 26.08 runtime). LecCheck now asks the new driver for
  its graphics settings in a way it answers, and keeps drawing with the graphics card. On
  a computer with no working OpenGL at all, it draws without the graphics card instead of
  showing nothing. A LecCheck without a window can't show its Update button: run
  "flatpak update com.leccheck.app" in a terminal (or update it in your software center)
  to get this version.

## 2.0.0-beta.25 — 2026-12-01

- **A new start: how do you want to add your courses?** After the welcome screen, a guest
  or a new account chooses: **Import from a screenshot** with a chatbot (recommended),
  **Add them myself**, or **Import backup**. The import makes the semester by itself.
- **The chatbot import, a step at a time.** Get a picture of your timetable; tap ChatGPT,
  Gemini or Claude to copy the instructions and open it; paste its answer with one button;
  then check the result on a small week before adding it. Each step has a picture.
- **Adding courses by hand, a question at a time.** After **Add them myself** and the
  semester, each course is a few short steps: its name, its number, then when its
  lectures, practices and labs meet (several days at once, every other week), with your
  week filling in below.
- **Started midway?** After setting up a semester that began before you did, Today asks
  once about the classes that already happened: mark them all attended, go through them
  one at a time with big buttons, or leave them for later.
- **Get started.** After the first setup, a card on Today lists what's left: class
  recordings from Panopto (explained in plain words first), reminders, and sync, each a
  tap away. Close it any time.
- **Tips instead of the tour.** No more eight-step tour on empty screens: Today, Week,
  Courses and Stats each show one short tip at their main action the first time (how to
  mark a class, with a little swipe animation; how to add one on Week). **Got it** puts it
  away; **Settings → About → Show the tips again** brings them back.
- **The Panopto guide keeps you from losing the secret.** Panopto shows a new client's
  secret only once: the guide now says to keep its window open and copy both before
  closing it, has Paste buttons in both fields, and says what to do if it's closed
  already (Generate makes a new secret).
- **Import into an empty semester.** While a semester has no courses, Today offers **Import
  from a screenshot** next to **Add course**; the courses go into that semester instead of
  a new one.
- **Fixes**: the chatbot import's button on the welcome screen did nothing for a new user
  (it went back to the welcome screen). Typing the semester's name in the import's "A few
  things are missing" put the rest of the letters into the chatbot's reply, and the fields
  there disappeared once filled in.

## 2.0.0-beta.24 — 2026-11-30

- **Panopto finds recordings in sub-folders.** A course whose recordings sit in folders
  inside its own (Lectures and Recitations, each with a folder per week) gets them now. The
  course page says which folders it reads.
- **Lecture or practice, from the closest clue.** Recordings named by hand ("Lecture 5",
  "תרגול 3") or kept in a "Recitations" or "קבוצה 2" folder go to the right class: the
  recording's description, then its name, then its folder, then the folders above.
  "תרגול 3" is practice number 3, not group 3.
- **Faster looks.** Your device remembers what it already read, so the automatic looks ask
  Panopto only for new recordings, and skip a course whose finished classes all have a
  link. **Look for recordings now** still reads everything.
- **See what it's doing.** While it looks, a bar fills course by course ("2 of 4 courses",
  "Algorithms · reading "Recitations › Week 5""). Then "Found 3 new links" opens **Found
  recently**, the links of the last 7 days; tap one to open its class.
- **Recordings right after class.** While LecCheck is open, it looks for a class's recording
  15 minutes after the class ends, and again later if it isn't there yet. Settings →
  Panopto recordings → **Look after each class** turns it off.
- **Fixes**: on a computer, LecCheck no longer flashes "Looking for recordings…" every time
  its window gets the focus, and **Find in Panopto**'s answer shows in the class's window
  instead of behind it.

## 2.0.0-beta.23 — 2026-11-29

- **LecCheck has a website**: https://emanuel4100.github.io/LecCheck2/ shows what
  LecCheck does, and its download button picks the right file for your device. Every
  platform's download is there too, with its size and checksum.
- **Cloud sync is in a closed beta**, by invitation. Signing in with an account that
  isn't on the list yet says so, instead of a connection error, and LecCheck keeps
  working on your device as before.

## 2.0.0-beta.22 — 2026-11-18

- **LecCheck for Windows is released.** The Windows build is out and ready on GitHub:
  download `LecCheck-2.0.0-beta.22-windows-setup.exe` from this release's files
  (https://github.com/Emanuel4100/LecCheck2/releases). The setup, for 64-bit Windows 10
  and 11, installs LecCheck for you without admin rights, and LecCheck then updates itself
  from inside the app. It's experimental and not signed yet, so Windows may say it
  protected your PC: choose **More info**, then **Run anyway**. Sign-in, sync, backups and Panopto work as on Linux; the
  window opens where you left it, and the title bar follows LecCheck's light or dark
  theme. No reminders on Windows yet. Uninstalling keeps your data.
- **More colors, and your own.** Settings → Appearance has Teal, Amber and Indigo, and
  **Custom**: slide to any color and LecCheck builds its theme from it. Each device keeps
  its own choice.
- **Find a class's recording in Panopto right away.** A search button by the recording
  link looks for that class now. When several groups were recorded, it asks which one is
  yours and remembers it; it asks before replacing a link you pasted; and when nothing
  fits it says why and lets you pick from that day's recordings. On the course page,
  **Change** switches a class to another group's recordings.

## 2.0.0-beta.21 — 2026-11-17

- **Panopto on all your devices, set up once.** Signed in to LecCheck, your Panopto setup
  and sign-in are kept encrypted for your devices: the LecCheck server stores them but
  can't read them. On another device, Settings → Panopto recordings shows **Set up on …**
  with **Use it here**: check that both devices show the same 6-digit code and tap
  **Allow** on the first one. No Client ID, secret or browser on the new device, and every
  device looks for recordings (at most every 3 hours for all of them together). A device
  connected in beta.20 moves its connection in by itself. **Disconnect** works on this
  device or on all of them.
- **Importing a timetable from a chatbot asks for what's missing.** The prompt has the
  chatbot ask first about the semester's dates, which group is yours when several are shown,
  course numbers and unreadable times. If its file still leaves something out, LecCheck asks
  you for it in the summary (dates, days, times, and optionally course numbers, which find
  Panopto recordings) instead of refusing the file.
- **A clearer Panopto setup guide**, in English and Hebrew.
- **"Couldn't reach Panopto" no longer sticks.** Android's daily look now waits for a
  connection, a look that failed without one tries again when you open the app instead
  of 3 hours later, and each read retries once after a dropped connection. Two rare ways
  to lose the Panopto sign-in during a refresh are fixed.

## 2.0.0-beta.20 — 2026-11-16

- **Panopto recordings, found by themselves (experimental).** Settings → Panopto recordings
  connects LecCheck to your university's Panopto with an API client you create there once.
  It finds each course's folder by the course number and fills in each finished class's
  recording link, so missed classes show under Catch up on recordings by themselves. When
  several groups are recorded at the same time, the course page asks once which group is
  yours, with a suggestion. Found links are marked "Found in Panopto", and your own links always
  win. One connected device is enough: the links reach
  your other devices through sync. Android also looks once a day in the background.
  A meeting learns its group by itself when the links you pasted into it all point to one
  group. Removing a link asks whether Panopto may fill it (or, for a link Panopto found,
  whether it was wrong). In Developer mode, **Matching details** shows why each session
  got a link or not, and why each recording wasn't used. The tour offers to set it up.
- **Removing a recording link** now keeps it removed (stored as an empty link) unless you let
  Panopto fill it, so a link found in Panopto doesn't take its place.

## 2.0.0-beta.19 — 2026-11-16

- **A change for one week only keeps following the meeting.** Changing only the room for a
  week used to fix that week's time too, so moving the class later for every week left that
  week behind. Now only what you changed is kept.
- **Today is up to date as soon as you open it**, instead of showing the time (or yesterday)
  from before the phone went to sleep for up to a minute.
- **"How was class?" for a late class** is no longer skipped when it's due just after midnight.
- **Changing the semester's dates warns about every marked session it hides**, including
  every-other-week classes whose weeks move when the start date does.
- **Sync is sturdier**: after the server's data was reset, this device's data is offered again
  even if the app closed halfway; long Hebrew notes no longer make a sync too big for the
  server; a sign-in that was revoked is noticed right away; and a first sync applies its
  rows faster.
- **Reminders and backups**: reminders are re-planned one at a time, so an older plan can't
  replace a newer one, and the daily automatic backup is written in the background without
  slowing the app.

## 2.0.0-beta.18 — 2026-11-13

- **Reception hours stay visible next to a class.** A class at the same time used to cover
  the reception box on Week; now the reception hour becomes a thin strip beside it, named
  in its tooltip.
- **See which sessions have a recording or a note.** Small icons show on session cards and,
  where there's room, on Week. The Today card has a Recording link button when one is saved.
- **All sessions filters and sorts.** Show only sessions with a recording or a note, and sort
  newest or oldest first, by course, or with recordings first. Search finds recording links too.
- **A new status: Read the summary.** Mark a session you caught up on by reading its summary.
  It counts like a watched recording: present in your stats, and toward a requirement when
  recordings count. On phones the status buttons now take two rows. Keys 1 to 6 mark a session
  on desktop. Older versions of the app show these sessions as unmarked until they update.
- **Days off are easier to spot.** The day's name at the top of Week is tinted with the day-off
  icon, and the month calendar on desktop gives a day off its own tinted circle instead of
  fading it like a day outside the semester.
- **Cancel all classes on one day** without making it a day off: tap the day's name on Week.
  The day gets the canceled stripes, and Undo or Restore classes brings them back.

## 2.0.0-beta.17 — 2026-10-31

- **A calmer way to mark a session.** One Attended button with a menu for the other
  statuses replaces the green and red buttons; the color only shows once it's marked.
- **Today is less crowded**: the session in the big card isn't listed again in the schedule.
- **Stats starts with your courses**: overall attendance, then each course with its
  requirements under it. On phones the charts fold under More details.
- **Settings on phones is a short list** of categories, each on its own page.
- **Days off stand out on Week**: the whole day is tinted with its name at the top, and a
  new icon replaces the umbrella. The date stays visible.
- **A saved recording is one tap away**: "Recording link" opens it, and Edit changes it.
- **Reception hours**: turn them on in Settings → Courses, add them to a course like a
  meeting, and they show on Week as an outline. They never count toward attendance.
- **Import a timetable with a chatbot**: copy LecCheck's prompt, give it to your own chatbot
  with a screenshot or file of your schedule, and bring back what it writes. It's checked
  and previewed, and only adds a new semester.
- **Clearer Hebrew**: statuses read as nouns, like נוכחות and היעדרות, and other awkward wording is fixed.

## 2.0.0-beta.16 — 2026-10-31

- **Typing on desktop no longer loses letters.** A key that's also a shortcut (T, the
  digits in a session's notes, Home, the arrows) was taken by the shortcut even in a text
  field, so the letter never appeared.
- **LecCheck looks for updates every time it starts**, not once a day.
- **The countdown on Today shows days** from 24 hours on, like "2d 3h".
- **Delete cloud data asks you to type DELETE** first.
- **A Today button on Week**, in words, takes you back to this week. The icon was easy to miss.
- **Ctrl+Z on Week** undoes your last change: a move, a quick add or a mark.
- **The mouse wheel changes the week**: Shift+wheel, a sideways scroll, or the wheel over
  the day names. The plain wheel still scrolls the hours and Ctrl+wheel still zooms.
- **Choose the tab LecCheck opens on**, for each device, in Settings.
- A keyring that doesn't answer can't stop a sign-out halfway.
- Linux releases are only the Flatpak now: the tarball and `install.sh` are gone. Installs
  from 2.0.0-beta.15 move from inside the app.

## 2.0.0-beta.15 — 2026-10-26

- **LecCheck for Linux is a Flatpak**, from its own repository (signed with its own key):
  `flatpak install --user https://emanuel4100.github.io/LecCheck2/leccheck.flatpakref`, or
  open that file in GNOME Software or Discover. It runs on the freedesktop runtime (about
  300 MB, shared with other Flatpak apps) and updates itself from then on. This is the last
  version for `install.sh`.
- **Move to the Flatpak**: LecCheck installed with `install.sh` offers the move on Today, in
  Settings and in a window when it starts. Signed in, everything syncs first and you sign
  in again in the Flatpak; otherwise save a backup and choose **Import backup** on the
  Flatpak's welcome screen. Then it installs the Flatpak, removes the old version (its
  data stays as one more backup) and opens the new one.
- **Updates through Flatpak**: the update window shows Flatpak's progress, then
  **Verified by Flatpak** (the repository is signed), and **Restart** starts the new
  version. The first time, your desktop asks whether LecCheck may update itself. If you
  chose Deny, or a new version needs new permissions, the window says what to run instead.
- **A clearer update window**: how big the download is before you start; a **Check the
  file** step you can watch, which reads the download back and checks it against the
  signed release, then checks itself off; What's new in its own box with a scrollbar,
  headings and bold, in English left to right in Hebrew too; and when something fails, what
  went wrong (no connection, not enough space, a file that doesn't match, Android's
  installer) instead of "Couldn't update".
- **Check now** opens the update window when there's a new version.

### Smaller things

- **Import backup** on the welcome screen, for a new device or the Flatpak.
- A sign-in kept by the keyring while the data folder was gone (a new install, or the
  Flatpak finding the old version's sign-in) looked signed in while nothing synced: an
  empty device now gets the account's data back, and one with data of its own stays
  signed out until you sign in.
- The update window that opens at startup no longer closes again by itself when LecCheck
  moves on from its splash screen.
- Linux no longer needs WebKitGTK or libsoup.
- Settings → Developer → **Copy diagnostics** says how LecCheck was installed on Linux.

## 2.0.0-beta.14 — 2026-10-26

- **Add on Week like in a calendar**: tap an empty spot for an hour there, drag out the
  time with the mouse, or on a phone long-press and drag (15-minute steps). **Quick add**
  opens beside it: pick a course or name a new one right there, weekly or one-time, the
  type and the room, then **Save** (with Undo). **More options** opens the course editor
  with everything filled in.
- **Move sessions by dragging** (desktop): drag a session to another time or day, or its
  bottom edge to change when it ends. A weekly meeting asks **This week only** or
  **Every week**, then **Undo** is offered for a few seconds. Every week moves the
  sessions' marks along to the new day.
- **Desktop sidebar like Google Calendar**: a raised **+ Create** button replaces Add,
  and a month calendar shows under the tabs: click a day to open its week; the week
  you're looking at is highlighted, class days have a dot, and no-class days are dimmed
  with their name on hover.
- The Week grid scrolls by itself when a drag nears its top or bottom.

## 2.0.0-beta.13 — 2026-10-26

- **Linux: no more surprise sign-outs.** On a keyring without a password (common with
  automatic login), GNOME Keyring emptied LecCheck's saved sign-in whenever it re-read
  its file, because the value contained backslashes, so you came back signed out. The
  sign-in is now saved in a form without any, and an older one is converted the first
  time it's read. If you were signed out, sign in once more.
- **A sign-in that can't be read isn't a sign-out**: when the system keyring doesn't
  answer, LecCheck asks it again, and if it still can't, Account and Today say so with
  **Retry** and **Sign in again** instead of showing you as signed out. Nothing is removed.
- **Canceling a session drops its reminder.** A canceled class could still announce
  itself: reminders were updated two seconds after a change, and leaving the app (home,
  Recents, swiping it away) in those seconds kept the old one. They're now updated at
  once when you leave.
- **Reminders on screen go away when they're out of date**: "class starts soon" for a
  session you canceled or skipped since, and "how was class?" for one you marked in the
  app (also last night's).
- **Skipped ahead, no reminder**: a session marked Skipped before it starts gets no
  "class starts soon".
- **Sync now shows what it did**: the icon turns while it syncs, then the cloud with its
  check pops in ("Up to date"), or it says it couldn't sync (your changes are kept). It
  also checks that the connection still works: before, pressing it while synced did
  nothing at all. With reduced motion the icons just change, and screen readers hear
  the result.
- **Click the cloud icon to sync**: in the title bar (or the sidebar on wide windows),
  clicking it syncs now, like Ctrl+R / F5; right-click or long-press opens Settings.
- **Linux remembers the window size** and whether it was maximized: it was never saved.

### Smaller things

- Settings → Developer's log notes each start's sign-in and why a sign-in was ever
  removed, and **Copy diagnostics** includes the sign-in state.
- Settings → Developer → **Sync now** says whether the server answered.
- Builds pointed at a local test server keep their own sign-in, so testing can't sign
  out the installed app.

## 2.0.0-beta.12 — 2026-10-15

- **Moving a meeting to another day** kept the session's mark and notes but dropped
  **Counts toward attendance** when the new day already had a record, so a session left
  out quietly counted again.
- A failed update no longer draws its steps as if everything had finished.
- Contact cards in the course editor line up in Hebrew.

## 2.0.0-beta.11 — 2026-10-15

- **Linux: updates no longer erase your data.** LecCheck kept its database and settings
  in the folder `install.sh` installs it to, so every update deleted them and you came
  back signed out with an empty schedule. Data now lives in
  `~/.local/share/com.leccheck.app`, and the next update moves it there first.
- **Android: opening LecCheck from the home-screen widget** no longer shows an error
  ("no routes for location").
- **Update window**: when a new version is out, a window opens at launch with what's new,
  and **Update** shows each step there: the download with its size and speed, the check
  that the file is exactly the released one, then the install and **Restart**. **Later**
  asks again next time; **Skip this version** waits for the next one. Updates are now
  signed: LecCheck only installs releases from a list signed by the release build.
- **Contacts**: a course has its lecturer and teaching assistants, each with a name, role
  and email, edited in a **Contacts** row of the course editor. The course page lists them
  with buttons to send an email or copy the address. A course's lecturer becomes its first
  contact.
- **Sessions that don't count**: turn off **Counts toward attendance** on a session (in
  its details, or right-click) when the course doesn't take attendance in it, like a first
  lecture. It keeps its status but is left out of the percentage, the streak and the
  requirement, so 80% of 10 lectures becomes 80% of 9.
- **Canceled sessions** keep their course color with diagonal stripes, instead of turning
  gray, and have their own color in status icons.
- **Desktop**: a denser layout with smaller corners, one-line title bars and a regular
  **Add** button; **Settings** keeps the sidebar, so the tabs are one click away. On Linux
  the window reopens at the size you left it, maximized if it was.

## 2.0.0-beta.10 — 2026-10-13

- **A roomier course editor**. Meetings are one line each ("Lecture · Sunday,
  10:00–12:00 · 201") and open in a sheet (a dialog on wide screens) where the type and
  how it repeats are menus, and the length shows under the end time. A new meeting can be
  on several days at once. Short name, code and lecturer wait behind **+** chips, the
  color is a dot in the name field, and the attendance requirement, notes and links fold
  into rows. Wide windows get two columns.
- **Add from Week**: tap an empty spot to add a new course, a meeting of a course, or a
  one-time session there, with the day and time filled in. The grid always shows at
  least 8:00–18:00 so there's room to tap.
- **Course page**: sessions are listed by type ("Lecture #3") instead of repeating the
  course name, and on phones **Add one-time session** moved to the app bar instead of
  covering the list. Meetings that start mid-semester or every other week from week 2
  now say so.
- **Today**: the class in progress is marked from the Now card only, not listed again
  under Needs marking. Session rows no longer break mid-detail: the type and day (and
  the time when it fits) come first, then the room after a pin. The swipe hint goes away
  once you've swiped, and classes that haven't started yet don't show the "to mark"
  circle.
- **Stats**: the weekly chart shows each week's percentage and labels its lines (0%,
  50%, 100%); the attendance card says it briefly, with the full rule behind an ⓘ
  button.
- **Welcome**: the language switch moved to the top corner.

## 2.0.0-beta.9 — 2026-10-12

- **No more empty semesters when signing in** (issue #2). Signing in on a new device
  sometimes opened the semester setup before the account's data arrived, and creating
  it added an empty semester to the account, again on every new device. Now LecCheck
  waits for your data (with **Retry** if it doesn't come), then asks **Which semester?**
  (or **Start a new semester**). A semester made before signing in no longer joins the
  account silently: when the account has data too, you choose **Use my account's** (the
  device's data is backed up first) or **Keep both**. An account whose data was deleted
  in the last 30 days offers to bring it back.
- **A quick tour of the app** (issue #1) after setting up the first semester: each step
  dims the app around one item (Today, Week, Courses, Stats, Settings) and explains it,
  and the last one opens **Add course**. Replay it from Settings → About → **Show the app
  tour**. Works on phones and wide windows, in English and Hebrew, and with the keyboard
  (arrows, Enter, Esc).
- **Long course names in Week**: when a name doesn't fit a tile and the course has no
  short name, LecCheck shortens it, dropping small words, then cutting long ones
  ("Infinitesimal Calculus 1" → "Infin. Calc. 1", "חשבון אינפיניטסימלי 1" → "חשבון
  אינפי׳ 1"), instead of cutting it off. The course editor suggests a short name for
  long names.
- **Respects "remove animations"**: with the system's reduced-motion setting on, LecCheck
  switches tabs, turns week pages and draws charts without animating.
- **What's new** on the update card now shows the release's changes (the release notes
  carry this CHANGELOG section), not just the download links.
- **Bring back deleted cloud data**: Settings → Account offers it for 30 days after
  **Delete cloud data** (until now only the server could).

## 2.0.0-beta.8 — 2026-10-12

Coming from beta.7 or older: install this version as before (Download, or
`./install.sh` on Linux). From the next release on, **Update** does it inside the app.

- **Update from inside the app** (Android, and Linux installed with `./install.sh`):
  **Update** on the update card downloads the new version with a progress bar, checks it
  against the release's SHA-256, then opens Android's installer (one tap to confirm) or,
  on Linux, installs it and offers **Restart**. Older releases still open the browser.
  Updating on Linux now swaps the app folder only after the copy succeeds.
- **Check now** (Settings → About) shows that it's checking, and a new version found there
  now says so right away, with **Update**. It used to appear only in the card at the top
  of Settings, scrolled out of sight.

## 2.0.0-beta.7 — 2026-10-11

- **Reminders follow the semester running now**: looking at last semester (its stats, say)
  stopped this semester's reminders and emptied the widget until you switched back. Both
  now cover every semester running then. A semester starting next week gets its first
  reminders in time.
- **Mute a course**: a course page has **Reminders for this course**, to turn them off for
  one course on this device (Settings → Notifications lists the muted ones).
- **Marks follow a meeting to its new day**: moving a weekly meeting to another weekday
  for **All weeks** hid every marked session (they stayed keyed to the old day). Now each
  session's marks, notes and moves go with it. **From this week on** also moves sessions
  marked ahead of time, and an every-other-week meeting keeps its weeks instead of
  restarting the cycle.
- **Removing a meeting** with marked sessions offers to **end it this week**, keeping its
  past sessions in your stats. Ended and split meetings show their dates.
- **Changing a semester's dates** warns when marked sessions would be hidden, and adds the
  holidays you chose for the new days.
- **Today** says when this device is signed out with changes waiting (with a **Sign in**
  button), when changes were refused, and when an update is needed to sync. The update
  notice and the "report the last error" card now also appear on phones (only the wide
  layout had them, the update notice twice).
- **Widget**: it holds a week of days, so it moves on to the next day at midnight without
  the app (after a week it asks to open LecCheck). Marking from the widget drops that
  session's "How was class?" reminder.
- **Linux**: reminders come on time after the computer wakes up (they came late by however
  long it slept), and stale ones are skipped. No more error at every start (the app then
  offered to report it each time). The daily backup no longer fails when two start at once.
- **Recently deleted** lists only what was deleted on or synced to this device recently:
  on a newly synced device it showed every old delete as new, and restoring a course could
  bring back things deleted separately.
- **Sturdier with odd data**: a row with a date that doesn't exist (from a file or
  another device) no longer hides its whole semester, and imports skip such rows and say
  how many. Marking a session whose record was deleted with its meeting works again.
- **Sign out on all devices** asks first, and does nothing if the server can't be
  reached (it used to sign this device out anyway). Errors from it and from **Delete cloud
  data** are shown.
- **Long notes**: notes stop at 10,000 characters; the server takes changes up to 32 KB
  (16 KB before, so a long pasted note was refused on every retry).

## 2.0.0-beta.6 — 2026-10-11

- **Sync keeps going after an error**: one change or message that failed to apply (a
  database error, a row it couldn't read) stopped sync until the app was restarted, while
  it still said "Syncing". Now it reconnects and carries on.
- **Retry no longer undoes newer edits**: retrying a change the server refused gave it a
  newer clock than edits made since, so an older value could win. Fields edited since are
  left to the newer edit.
- **Big pushes**: changes are sent in batches of at most 512 KB, so a lot of long notes at
  once (an import) no longer gets stuck resending a batch the server can't take.
- **Stays signed in**: an app left open for weeks (desktop) renews its sign-in, instead
  of being signed out when the token runs out after 60 days. Tapping "Sync now" while a
  connection is opening no longer opens a second one.
- **Safer links**: only web, mail and phone links open. Links to local files or other
  apps' screens (e.g. from an imported file) say "Can't open this link".
- **Android widget**: other apps can no longer mark sessions through the widget's
  buttons.
- **Update notice**: ignores an update whose links aren't https.
- **Sync server**:
  - per-account limits, so one account can't use up the free plan for everyone:
    10,000 rows written a day, 50,000 rows, 25 MB, 64 KB per row. Changes over a limit
    wait on the device;
  - a revoked session can no longer delete cloud data, sign out other devices or renew;
  - session tokens are only accepted in the `Authorization` header;
  - field names are validated;
  - oversized bug reports are refused before they're read;
  - a failed point-in-time restore reports the failure;
  - deleted cloud data is purged 30 days after each delete, not after the last one.

## 2.0.0-beta.5 — 2026-10-09

- **Reminders on Android**: when Android blocked LecCheck's notifications, nothing said
  so: the only warning was inside Settings, and the test button reported success. Today
  now warns while reminders are on but blocked, with an **Allow** button that opens the
  system settings when Android won't ask again. Both test buttons say why nothing appears.
- **Reminders keep coming**: they're no longer cancelled while the app starts up, and
  turning them off no longer dismisses notifications already on screen. After a force stop
  (or "swipe away" on some phones), missing alarms are found and scheduled again. Android
  plans three weeks ahead instead of two, and tops reminders up once a day in the
  background and after each notification button.
- **Holidays**: Settings → Semester → **Jewish and Israeli holidays** cancels classes on
  the holidays you tick, with the usual days off at Israeli universities suggested.
  Dates follow Israel by default, or two-day festivals as abroad. A new semester can
  start with them. Session details and the Week's day headers show the holiday's name.
- **Update notice** (Android and Linux): "LecCheck X is available" at the top of Settings
  and once on Today, with a download for your device. Checked once a day; turn it off in
  Settings → About. Obtainium installs and iPhone keep updating as before.
- **Report a problem** (Settings → About): sends a description and, if you leave it on,
  diagnostics you can read first; they go privately to the developer, and wait on the
  device while offline. After an error, Today offers to report it.
- **Week**: smoother swipes and zoom: changing weeks no longer rebuilds both visible
  weeks, tile layouts are measured once, and a tap or hover repaints only its day. On
  desktop and iPhone, taps show a plain ripple instead of Android's sparkle effect.
- **Settings → Developer → Rendering**: the display's refresh rate, frames per second while
  animating, and frame times, also included in bug reports. On Linux, Flutter draws at
  60 fps whatever the monitor's rate (an upstream limit).
- **Sync server**: health checks, and automatic deploys that are tested first, checked
  live, and rolled back by themselves if the new version fails. App releases wait until
  their server is live.
- **Settings → Notifications** points out what else can delay reminders on Android:
  exact alarms, battery optimization (one tap to turn it off), restricted background use,
  and autostart on phones that need it.
- **iPhone**: the AltStore / SideStore source now has a permanent address that always
  lists the newest build, betas included:
  `https://raw.githubusercontent.com/Emanuel4100/LecCheck2/altstore/altstore-source.json`.
  The old "latest" address didn't work while every release was a beta.

## 2.0.0-beta.4 — 2026-10-08

- **Reminders on Android**: in 2.0.0-beta.3 (and beta.2), release builds left out the
  status-bar icon, so notifications couldn't start: no reminders, and the test button
  did nothing. Fixed. The test button now asks for permission first and says why if
  nothing can be shown.
- **Week**: course names are easier to read on phones. The ✓ / ✗ moves out of the name's
  way, names wrap over more lines instead of "Calcu…", and long words shrink a little to
  fit. In short sessions the start time is left out before the room.
- **Short names**: a course can have an optional short name (e.g. "Calc 1"). The Week
  view shows it when the full name doesn't fit.
- **Developer mode** (tap Settings → About → Version 7 times): test notifications,
  including after-class buttons pressed with the app closed; sync tools, including
  pretending the server is busy; database checks and backup sizes; device details
  (Android version, battery optimization); a log of errors and background actions; and
  copying all of it for a bug report.
- **License**: LecCheck is now free software under the GNU GPL v3 or later. Settings →
  About shows the license.
- **Data safety**: database upgrades are tested from every earlier version. Courses
  synced or backed up by older versions load without the new field.

## 2.0.0-beta.3 — 2026-10-07

Each platform gets its own layout, input and options.

- **Desktop & tablets**: navigation rail with an Add button (extended sidebar on large
  windows); Today and Stats in two columns; Courses as list + details; a details panel
  beside the Week grid; Settings with categories; content no longer stretches across wide
  windows.
- **Desktop input**: right-click menus and hover ✓ / ✗ on sessions (no accidental mouse
  swipes), ‹ › week buttons, Ctrl + wheel / trackpad pinch zoom (remembered), hours that
  fill the window, keyboard shortcuts (F1 lists them), typed time entry, selectable
  session details.
- **Linux**: one window at a time (a second launch brings it forward), no GTK header bar
  outside GNOME (e.g. Hyprland), "LecCheck" title, minimum window size.
- **Android**: predictive back, edge-to-edge with transparent system bars on every
  version, "Add widget to home screen" in Settings, a warning when notifications are
  turned off for the app.
- **iPhone**: iOS switches, alerts and date/time wheels; no Wallpaper theme (iOS has no
  wallpaper colors); a reminder to refresh the app in AltStore/SideStore.

Data safety: nothing you enter should ever be overwritten, dropped or lost.

- **Signing back in** no longer overwrites newer edits from your other devices or brings
  back deleted items. Signing out with "Keep on this device" keeps unsynced edits, and
  they sync when you sign in again.
- **Editors** save only the fields you changed, so edits that synced in while a course or
  semester was open are kept, and meetings added elsewhere aren't deleted.
- **Sync** keeps changes the server refuses (shown in Account with a Retry button)
  instead of dropping them, corrects a wrong device clock from the server's time, and
  fixes this device's copy when one of its edits loses to a newer one.
- **Import** shows what a backup would change. "Add missing" (the default) never changes
  existing data; "Replace" saves an automatic backup first.
- **Automatic backups**: a daily one, plus one before imports, restores, removing data
  on sign-out, and switching accounts. Restore them from Settings → Data.
- **Recently deleted**: restore semesters and courses deleted in the last 30 days.
- **Backups off the device**: Android's backup to your Google Drive includes the database
  and the automatic backups, but not the sign-in (sign in again after a restore). On
  iPhone, iCloud backup already included them. Automatic backups are compressed.
- **Free plan**: if the sync server ever reaches Cloudflare's free daily limit, sync
  pauses until the limit resets (Account shows until when) instead of retrying, and
  your changes wait on the device. Several edits to the same item are saved on the
  server as one write.
- **Server**: "Delete cloud data" signs out every device and keeps a copy for 30 days
  in case it was a mistake (restored on request for now), and point-in-time restore is
  available. If the server's data is ever reset or restored, devices re-offer what
  they have.

## 2.0.0-beta.2 — 2026-10-05

First public beta of LecCheck 2 (Android, iPhone via AltStore/SideStore, Linux; beta.1
was never published because its Linux build failed), with
everything listed under 2.0.0 below plus:

- Live sync server with Google sign-in; homepage and privacy policy pages.
- Desktop keeps its sync connection while the window is hidden and reconnects by itself
  after sleep.
- After signing in, the app switches to the semester restored from your account.
- Clearer sign-out dialog: your data stays in your account.

Not yet verified on real devices: reminders and their buttons, the Android widget, the
iPhone build.

## 2.0.0 — 2026-10-04

Complete rebuild of LecCheck.

### New
- Local-first architecture: SQLite on every device, instant marking, works offline.
- Live sync between devices via a free Cloudflare Worker; per-field merges, so offline
  edits on two devices both survive. Optional Google sign-in (guest mode by default).
- Today screen with a Now/Next card, countdown, and a "needs marking" queue with swipe
  gestures, bulk marking and undo.
- Week grid: swipe between weeks, pinned headers, live "now" line, overlapping sessions
  side by side, pinch zoom, no-class days from the day header.
- Courses tab with attendance rings and **attendance requirements** ("can miss N more").
- Every-other-week meetings, valid date ranges, one-time sessions, and "this week only"
  changes of date/time/room.
- Stats: streaks, per-course and per-type breakdowns, weekly trend, catch-up list.
- **Reminders** before class and after class with Attended / Missed / Watched buttons
  that work without opening the app.
- **Android home-screen widget** with one-tap marking.
- Material 3 Expressive design: spring animations, 7 color themes + wallpaper colors,
  pure-black mode, custom icon set, new app icon and splash, Rubik font.
- Backups: JSON export/import; imports LecCheck v1 backups.
- Releases: signed Android APK, iPhone IPA for AltStore/SideStore, Linux installer.

### Fixed (compared with v1)
- Changing a meeting's time no longer erases its attendance history.
- Session types no longer turn into "Lecture" after switching language.
- No duplicate lectures around daylight-saving changes.
- Hiding weekdays no longer shifts dates in the week view.
- Destructive actions ask first and can be undone; signing in to another account never
  pushes the previous account's data into it.
- No network on startup; marking a session no longer rebuilds the whole app.
