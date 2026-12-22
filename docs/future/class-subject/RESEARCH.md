# A subject for each class: research

Researched on 2026-12-22 (2.4.0-beta in progress, schema v6), from the app's code and the
November version of this feature (below).

## In simple words

Each class gets one short line saying what it was about ("Hash tables", "Midterm
review"). You type it in the class's sheet, before or after the class, and it shows
wherever the class shows. Today the only place for that is the class's note, which is
hidden behind an icon and meant for longer text.

## What exists today

- **Notes** (`session_overrides.notes`): free text in the class's sheet ("Notes for this
  session"). Week shows a small note icon on the tile (since 2.0.0-beta.18), All sessions
  can filter to "with a note", and search reads notes. The note itself isn't shown on
  any card.
- **The class sheet** (`features/session/session_sheet.dart`): the course name and
  "Lecture #4", date and room, the six status buttons, the "Counts toward attendance"
  switch, Notes, Recording link, then "This week only".

## The November version (deleted)

Built on 2026-11-20 (commit 53ed8f9, "Sessions: a subject for each session (schema
v7)"), never pushed, and deleted at the owner's choice on 2026-11-29 along with that
week's other unpushed work. Git still holds the commit, but today's code has moved on
(Week's tile layout, Home, the sheet), so it gets rebuilt rather than revived. What it
did:

- A **Subject** field in the class's sheet, above Notes: "What was it about? e.g. Hash
  tables" (Hebrew: נושא, "על מה היה השיעור? למשל: טבלאות גיבוב"), one line of up to 120
  characters, saved 0.6 s after typing stops (like Notes).
- Shown under the course name on **Home's card** (up to 2 lines), on the **class cards**
  of the course page, All sessions and Stats (1 line), in **Week's tiles** after the room
  when there's space (the time gave way first), and in Week's desktop tooltip.
- **All sessions' search** found it.

## The data

- One column, `session_overrides.subject` (text, default `''`), in schema v7. The server
  needs no change (it stores rows as JSON).
- It follows the rules in ARCHITECTURE.md ("Adding data: the rules"): its default in the
  adapter's `added`, a `stepByStep` step and a test in `test/drift`, and two sample values
  in `test/core/class_fields_test.dart`. Moving a class onto another record fills in an
  empty subject by itself (the merge treats `''` as empty), so `_moveHistory` needs no
  change for it.
- A device on 2.3.0-beta drops the field from what it downloads; after updating to
  2.4.0-beta it downloads everything once (built 2026-12-21) and gets the subjects. Its
  own edits to a class never erase a subject, since it sends only the fields it changed.
- Backups carry it like any column; an older version importing a newer backup drops it.

## Where it could show, and the room there

| Place | Room | Note |
|---|---|---|
| The class's sheet | a field | where it's typed |
| Home's card for the class now or next | 2 lines | the biggest place |
| Class cards (course page, All sessions, Needs marking) | 1 line under the name | |
| Week's tiles | little: name, room, time | something has to give way on short tiles |
| Week's desktop tooltip and side panel | plenty | |
| Before-class reminder | the notification's text | "Data Structures · Hash tables, in Taub 2" |
| Android home-screen widget | 1 short line | `core/home_widget/today_widget.dart` |
| All sessions' search | none needed | |

## Later, not now

- Filling subjects from a syllabus ([syllabus upload](../syllabus-upload/PLAN.md)).
- Suggesting the next subject from the course's earlier ones.
