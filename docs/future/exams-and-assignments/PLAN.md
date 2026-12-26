# Exams and assignments

**Status:** on hold since 2026-12-26 (the owner: not for now); chosen on 2026-12-21. **Research:**
2026-12-21, below. Ask the owner the open questions before planning the steps.

## In simple words

LecCheck knows every course and class, but nothing about what's due. Assignments would
add homework (and maybe exams) to each course: Today shows what's due this week, each
course lists its assignments, Week marks the due day, and a reminder can come the day
before. They sync like everything else.

## The idea

- Today: "Due this week".
- Course: its assignments, done and not done.
- Week: a small mark on the due day.
- A reminder the day before, through the existing reminders.
- Data: a new synced table, one row per assignment (`SyncedRow` + `courseId`), loaded
  through its live course, so a course deleted by an older version hides its assignments.
  2.4.0's data-shape number and full download come first
  ([data structure](../data-structure-and-tests/PLAN.md)), so devices that were on an older
  version get the assignments after updating.

## Why it fits (2026-12-21)

General student planners are built around deadlines and exams; attendance apps around
"you can still miss N", which LecCheck already has. Israeli universities have two exam
dates per course (Moed A and B).

## Open questions

- Homework only, or exams too (Moed A and B)?
- Which details: title, course, due date, due time, done, notes, grade?
- A reminder the day before: on by default?
- Linked to a class (handed in at the practice session), or only to the course?

## Steps

Once it's planned.
