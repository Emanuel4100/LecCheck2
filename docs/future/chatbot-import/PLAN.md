# A better chatbot import, and pictures that move

**Status:** shipped in 2.6.0-beta
([CHANGELOG](../../../CHANGELOG.md#260-beta--2026-12-26)), approved and built 2026-12-26,
with animation A. Still to do: a try with real chatbots.
**Research:** [RESEARCH.md](RESEARCH.md).

## In simple words

The import gets four improvements: it accepts answers it refuses today, it asks the
chatbot for more details, it shows everything it read before adding it, and it takes fewer
steps. The guide's pictures start moving, so it's clear what to do outside LecCheck.

## 1. Answers that work

Read what a chatbot really writes, when there's only one way to understand it:

- a quote mark inside a Hebrew word (חדו"א, ד"ר), which breaks the whole file today;
- a course number or room written as a number; commas and comments left at the end; curly
  quotes; the week starting on Saturday; the format or version line missing;
- "Sunday", "Sun" or a Hebrew day name; times like 10:00:00;
- a course without meetings is kept as a course without meetings.

Anything unclear stays a question on the check step. Nothing is guessed.

## 2. Ask for more

All optional. Files written for older versions keep working.

- **Lecturers and assistants with email**, the **course website**, a **link** for a meeting
  (Zoom).
- **When a class starts and ends inside the semester**: half-semester courses, and which
  week an every-other-week class starts in (today it's always counted from the first week).
- **Days off** the schedule shows, such as a break between semesters or an exam week.
- **Required attendance**: one optional question, "is attendance required in any course?"
- **Never recorded**, only if the student says so.
- The chatbot is told to **talk in the app's language**. Today the instructions are in
  English and the student never writes a word, so a Hebrew speaker is answered in English.
- Adding to a semester that exists: its name and dates go in the instructions, so the
  chatbot doesn't ask for them.

## 3. Check everything before adding

- Each course opens to show what was read: when and where, people, website, attendance.
- Days off are listed, with a way to leave each one out.
- A new semester gets the same **Add Jewish and Israeli holidays** switch as one made by
  hand. Today an imported semester gets no holidays at all.

## 4. Fewer steps

- Coming back after opening a chatbot goes straight to "Bring back its answer".
- When an answer can't be read, a button copies a ready message for the chatbot saying
  what to fix, instead of a sentence to retype.

## 5. Pictures that move

The owner picked **A, every step shows its own move** (2026-12-26): take the picture; paste,
attach, send; copy, come back, paste; the classes land in the week, once. Still pictures
when the system asks for less motion, mirrored in Hebrew, the theme's colors, and nothing
plays while off screen.

Not picked: B, a short film on the first choice screen, and C, one picture that travels
between three stops. All three are drawn at
https://claude.ai/artifact/8UoEHKNdK3JM8eySazH7iq (private).

## Not now

- Opening the chatbot with the instructions already typed in: not reliable (RESEARCH.md).
- Sharing the picture and the instructions together to the chatbot's app: worth trying
  later on a real phone; each app treats the text differently.

## Steps

1. Reading: `app/lib/core/backup/timetable_import.dart`, with the file's own slips put right
   in `loose_json.dart`, and a test per kind of answer in
   `test/backup/timetable_import_test.dart`.
2. The instructions and the new fields, saved through `saveCourse` and
   `saveNoClassRange`; the example in the instructions stays tested against the reader.
3. The check step and the holidays switch: `timetable_check.dart`.
4. Fewer steps, with widget tests.
5. The animations (built first, 2026-12-26): `timetable_sketches.dart`, and the classes
   landing in `mini_week.dart`. Tests that settle the import page must turn animations
   off, since the pictures never stop.
6. Goldens in English and Hebrew, `docs/USER_GUIDE.md`, CHANGELOG, Hebrew for review.
   The import's older Hebrew speaks to several students; the texts touched here speak to one.

No database change: every detail already has a place.

## What stays a question, or is refused

- Days written as numbers (1 is Sunday to some, Monday to others) and dates like 01/12
  are asked about on the check step, never guessed.
- Links and emails that aren't one, days off without dates, and attendance rules without a
  number are left out: they're optional, and the student sees what was read.
- Another app's file, a newer version of the format, or no courses at all: refused, with a
  message to copy to the chatbot.
