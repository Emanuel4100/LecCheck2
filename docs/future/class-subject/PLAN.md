# A subject for each class

**Status:** shipped in 2.4.0-beta ([CHANGELOG](../../CHANGELOG.md#240-beta--2026-12-23)), decided 2026-12-22. **Research:** 2026-12-22, in
[RESEARCH.md](RESEARCH.md). Schema v7 is this column alone: [Count as
attended](../count-as-attended/PLAN.md), first planned in the same change, was taken out of
2.4.0-beta on 2026-12-22.

## In simple words

Each class gets one short line saying what it was about ("Chapter 3", "Midterm
review"). You type it in the class's sheet, before or after the class. It shows on Home's
card and in the lists of classes, and All sessions' search finds it.

## Decided (the owner, 2026-12-22)

- **Typed** in the class's sheet, in a **Subject** field above Notes: "What was it about?
  e.g. Chapter 3" (generic, so it fits any course: the owner's change of 2026-12-22 to
  the November "e.g. Hash tables"). One line, up to 120 characters, saved as you type (0.6 s after
  typing stops, and when the sheet closes), like Notes. On desktop the side panel is the
  same sheet.
- **Shown** under the course name on **Home's card** for the class now or next (up to 2
  lines), on the **class cards** of the course page, All sessions and Needs marking (1
  line), and in **Week's desktop tooltip**. **All sessions' search** finds it.
- **Not shown** on Week's tiles, in reminders or on the Android widget.

## Steps

1. **The database (schema v7)**: `session_overrides.subject` (text, default `''`):
   `make-migrations`, the `from6To7` step, a test in `test/drift`, the default in the
   adapter's `added`, two sample values in `class_fields_test.dart`, and the data model in
   ARCHITECTURE.md.
2. **The domain**: `subject` on `SessionOverride` and `Occurrence`, and
   `ScheduleRepository.setSessionSubject` (trimmed).
3. **The sheet's field**, then Home's card, the class cards, Week's tooltip and search.
4. **Strings** (`sessionSubject`, `sessionSubjectHint`) on the Hebrew review page.
   Reviewed by the owner on 2026-12-22: נושא, "על מה היה השיעור?" (the Hebrew hint has no
   example).
5. **Screenshots**: the class sheet and Home with a subject; the user guide; the changelog.

## Not now

- Filling subjects from a syllabus, or suggesting them from earlier classes (RESEARCH.md,
  "Later").
