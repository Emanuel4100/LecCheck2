# Future features

Every feature that isn't built yet has a folder here, from a one-line idea to a plan with
a target release. The roadmap ([ROADMAP.md](../ROADMAP.md)) keeps the decided plans for
the next releases and links here for the details.

## How it works

- **One folder per feature**, named in lowercase with dashes (`google-calendar`).
  - **PLAN.md:** what we'd build, the steps and the open questions. Its first line under
    the title says the status.
  - **RESEARCH.md:** what was found, with dates, measurements and sources. It's added once
    something has been looked into.
  - Anything else the feature needs: screenshots, prototypes, notes.
- **Statuses:**
  - **idea:** listed, not looked into yet;
  - **researched (date):** RESEARCH.md exists, nothing decided;
  - **planned (release):** the owner decided what to build and for which release;
  - **building;**
  - **shipped in X:** the folder stays as the record, with a link to the CHANGELOG
    section;
  - **on hold.**
- **Keep this table in step** with each PLAN.md's status line.
- Ask the owner before building anything here.

## The features

| Feature | Status | Release | In one line |
|---|---|---|---|
| [A better data structure and test suite](data-structure-and-tests/PLAN.md) | shipped in 2.4.0-beta | 2.4.0-beta | The older-app guard, a full download after a data-shape change, a test helper, the rules written down. |
| [A subject for each class](class-subject/PLAN.md) | shipped in 2.4.0-beta | 2.4.0-beta | One line on what a class was about, on Home's card and in the class lists, found by search. |
| [Asking before marking a class Attended early](early-mark-warning/PLAN.md) | shipped in 2.4.0-beta | 2.4.0-beta | Marking Attended on a class that hasn't started asks first. |
| [The open beta](open-beta/PLAN.md) | building | 2.5.0 to 2.7.0-beta | Safe data, room on the server, then open to everyone before March 7, 2027. |
| [Themes as full looks](theme-looks/PLAN.md) | shipped in 2.6.0-beta | 2.6.0-beta | Each theme with its own background, cards and accent; a grid of previews. |
| [Stats: the semester map](stats-map/PLAN.md) | planned | not decided | Every course by week in one grid; what goes under it is parked. |
| [A shorter course page](course-page/PLAN.md) | shipped in 2.6.0-beta | 2.6.0-beta | An overview; the full class list behind All classes. |
| [A better chatbot import](chatbot-import/PLAN.md) | shipped in 2.6.0-beta | 2.6.0-beta | Accepts more answers, asks for more details, and moving pictures of each step. |
| [A meeting without a recording](meeting-without-recording/PLAN.md) | shipped in 2.6.0-beta | 2.6.0-beta | A switch that makes the Panopto search skip it. |
| [Exams and assignments](exams-and-assignments/PLAN.md) | on hold | | Homework (and maybe exams) for each course: due this week, reminders. |
| [Count as attended](count-as-attended/PLAN.md) | on hold | | A switch on one Watched or Read the summary class the lecturer accepted; out of 2.4.0-beta. |
| [Automatic updates](auto-updates/PLAN.md) | researched 2026-12-21 | | Off / Ask me / Automatic; not now. |
| [Windows and Linux improvements](desktop-improvements/PLAN.md) | researched 2026-12-21 | | Reminders without the window, a tray, start at login, signing on Windows; not now. |
| [Google Calendar](google-calendar/PLAN.md) | researched 2026-12-11 | | Classes in Google Calendar: a direct connection, a calendar link, or the phone's calendar. |
| [Server hardening](server-hardening/PLAN.md) | researched 2026-12-12 | | What deploys keeping connections means, value checks, rate limits, a compatibility flag. |
| [Build a course from its syllabus](syllabus-upload/PLAN.md) | idea | | Upload a syllabus and start the course builder from it. |
| [Stable names for everything](bedrock-naming/PLAN.md) | idea | | "Bedrock naming". |
| [Panopto matching beyond HUJI](panopto-matching/PLAN.md) | idea | | Match recordings at universities with other naming conventions. |
| [Remove what's left from the first LecCheck](v1-leftovers/PLAN.md) | idea | | |
| [A donation page](donation-page/PLAN.md) | idea | | Off the app. |
| [A mascot and a better logo](mascot-and-logo/PLAN.md) | idea | | Off the app. |
| [A web version (WASM)](web-version/PLAN.md) | idea | | Off the app. |
| [A translation platform](translation-platform/PLAN.md) | idea | | Weblate reads the ARB files; worth it once others translate. |
| [A backup server](backup-server/PLAN.md) | idea | | |
| [A more desktop-like Linux layout](desktop-linux-layout/PLAN.md) | idea | | Beyond the sidebar; ask what feels mobile. |
| [Grades and GPA](grades-gpa/PLAN.md) | idea | | |
| [Holidays of other calendars](other-holidays/PLAN.md) | idea | | Muslim, Christian and Druze holidays. |
| [Partial no-class days](partial-no-class-days/PLAN.md) | idea | | "No classes after 13:00". |
| [Share a course with classmates](share-course/PLAN.md) | idea | | By a link or a QR code. |
| [Crash reporting](crash-reporting/PLAN.md) | on hold | | |
| [Linux frame pacing, part 2](linux-frame-pacing/PLAN.md) | on hold | | Busy screens lose about 1 frame in 11 at 100 Hz; taken out of 2.4.0-beta on 2026-12-21. |

The roadmap's "Later (M4)" list and Panopto's follow-ups (in [ROADMAP.md](../ROADMAP.md)
and [PANOPTO.md](../PANOPTO.md)) haven't moved here yet.

## Adding a feature

Make `docs/future/<name>/PLAN.md` from this outline, and add a row to the table above:

```markdown
# The feature's name

**Status:** idea. **Research:** none yet. Ask the owner before building.

## In simple words

A few plain sentences: what it is, why, and what it would take.

## The idea

## Open questions

## Steps

Once it's planned: the steps, the files, and how to test them.
```
