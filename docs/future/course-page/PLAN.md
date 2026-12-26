# A shorter course page

**Status:** shipped in 2.6.0-beta
([CHANGELOG](../../../CHANGELOG.md#260-beta--2026-12-26)), built 2026-12-26. **Research:** none needed.

## In simple words

A course's page ends with every class of the semester, which is long and rarely useful.
It becomes a short overview, and the full list opens from "All classes".

## Decided (2026-12-26): what's on it, in order

1. Attendance: the percentage, a square per class (as in Stats) and "can miss N more".
2. The next class.
3. Classes that need marking, and missed ones still to watch. Hidden when there are none.
4. Weekly schedule, contacts, links and notes, Panopto, reminders.
5. **All classes**: the full list, on its own page.

Built with one addition: lists 3 show three classes each, and "Show all N" opens All
classes filtered to them, so a course with many unmarked classes stays short too.

## Steps

1. The overview, reusing Stats' squares and Home's class cards
   (`app/lib/features/courses/course_page.dart`).
2. All classes: the All sessions page opened on this course, if its filters fit;
   otherwise a page of its own.
3. The desktop layout: the list beside the course goes too; the overview uses the width.
4. Widget tests and goldens: English and Hebrew, phone and desktop, a new course with no
   past classes.
