# Count as attended

**Status:** on hold since 2026-12-22 (taken out of 2.4.0-beta at the owner's choice; what
to build was decided 2026-12-05 and 2026-12-22 and stays as it is). **Research:**
2026-12-22, in [RESEARCH.md](RESEARCH.md). [A subject for each
class](../class-subject/PLAN.md) went ahead alone as schema v7, so this column comes with a
later schema change.

## In simple words

When a lecturer accepts one recording as attendance, you turn on a switch on that
Watched (or Read the summary) class. It then counts as attended in your percentage and
in the course's attendance requirement, and Stats still shows it as a recording.

## Decided

- 2026-12-05: a switch on one Watched or Read the summary class (not a new status:
  statuses stay as they are, 2026-12-07).
- 2026-12-22 (the owner):
  - **The switch** is in the class's sheet, under the status buttons, and shows only
    while Watched or Read the summary is picked: "The lecturer accepted it", with "Counts
    as attended" under it.
  - **In Stats** the class keeps Watched's (or Read the summary's) color, in the semester
    bar and in its square, so you can still see it was a recording.

## How it counts

- **Counts as attended**: Stats' main number, the course rings, and every attendance
  requirement (no longer an absence, nor a "recording" absence).
- **No change**: With recordings (it already counted), a requirement where recordings
  count, and a class left out of attendance (it stays out; the switch is hidden then).
- Kept when the status changes, and counts only while the class is Watched or Read the
  summary (RESEARCH.md, "The data").

## Proposed, for the owner to check when it's built

- Since the bar keeps Watched's color while the main number counts the class as attended,
  the two can differ: under the main number, "Includes 2 recordings the lecturer
  accepted" when there are any.
- The square's tooltip: "Watched recording · counts as attended".
- The "How it counts" text under Stats (`attendanceExplained`) mentions accepted
  recordings.

## Steps

1. **The database** (the next schema version then): `session_overrides.countsAsAttended`
   (bool, default false), with the steps in [the subject's plan](../class-subject/PLAN.md),
   step 1. It also needs its own case in `_moveHistory`'s merge (a bool's `false` isn't
   empty), as `excluded` has.
2. **The domain**: `countsAsAttended` on `SessionOverride` and `Occurrence`, a getter for
   "counts as attended" (Watched or Read the summary with the switch on, and not left
   out), `ScheduleRepository.setCountsAsAttended`.
3. **The counting**: `StatusCounts` (the main number and the rings count accepted
   recordings as attended; the bar's counts by status stay), `evaluateRequirement`, with
   tests in `test/domain`.
4. **The sheet's switch**, then Stats (the line, the tooltip, the explanation).
5. **Strings** on the Hebrew review page.
6. **Screenshots**: the sheet with the switch, Stats with an accepted recording; the user
   guide; the changelog.
