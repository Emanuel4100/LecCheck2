# Count as attended: research

Researched on 2026-12-22 (2.4.0-beta in progress, schema v6), from the app's code.

## In simple words

Sometimes a lecturer accepts one recording as attendance (you were sick, on reserve duty,
the class clashed with an exam). Today LecCheck can't record that honestly: you either
mark the class Attended, which loses the fact that you watched it, or turn on the
course's "Watched recordings and read summaries count as attended", which counts every
recording of the course. The fix is a switch on that one Watched or Read the summary
class.

## How LecCheck counts today

- **Stats' main number** counts only Attended, out of attended, watched, read the summary
  and missed (`StatusCounts.attendedProgress` in `domain/attendance_stats.dart`).
  **With recordings** is a second number that adds watched and read the summary
  (`progress`). The course rings on Courses and the course page use the main number. This
  is the "honest record" of 2.3.0-beta (decided 2026-12-07).
- **An attendance requirement** (`evaluateRequirement` in `domain/requirements.dart`)
  counts Watched and Read the summary as absences unless the course's requirement says
  recordings count (`recordingsCount`, off by default). Those absences are counted apart
  (`recordingAbsences`), so the course shows "Recordings don't count toward this
  requirement".
- **"Counts toward attendance"** (`session_overrides.excluded`, schema v4) leaves a class
  out of every count. It wins over everything else.
- **Stats draws each class** as a square in its status's color (`_Mark` in
  `features/stats/stats_page.dart`), 14 px, and the semester bar counts the classes by
  status.

## Decided earlier

- 2026-12-05: "Count as attended" is a switch on one Watched or Read the summary class,
  in a new column.
- 2026-12-07: the statuses stay as they are (no new status).

## The data

- One column, `session_overrides.countsAsAttended` (bool, default false), in schema v7,
  added in the same step as the subject ([class subject](../class-subject/RESEARCH.md)),
  so the database changes once.
- It counts only while the class is Watched or Read the summary. It's kept when the status
  changes (marking it Attended and then Watched again brings the switch back), so nothing
  the user set is lost, and it costs no extra writes.
- Moving a class: the merge in `_moveHistory` fills in only empty values, and `false` isn't
  empty, so it needs its own case, as `excluded` has. `class_fields_test.dart` fails
  until it's handled.
- A device still on 2.3.0-beta drops the field: it counts that class as watched (an
  absence for a requirement) until it updates, then downloads everything once and agrees.

## What the switch changes

| Where | Today, for a Watched class | With the switch on |
|---|---|---|
| Stats' main number and the course rings | not attended | attended |
| With recordings | counted | counted (no change) |
| A requirement where recordings don't count | an absence | attended |
| A requirement where recordings count | attended | attended (no change) |
| A class left out of attendance | not counted | not counted (no change) |

## The names

The class sheet already has **"Counts toward attendance"** (the left-out switch). A second
switch called "Count as attended" right under it would read almost the same. Its wording
should say why it's on, for example "The lecturer accepted it" with "Counts as attended"
under it.
