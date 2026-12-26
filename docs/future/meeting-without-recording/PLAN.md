# A meeting without a recording

**Status:** shipped in 2.6.0-beta
([CHANGELOG](../../../CHANGELOG.md#260-beta--2026-12-26)), built 2026-12-26 (`meetings.notRecorded`). **Research:** none needed.

## In simple words

Some meetings are never recorded. A switch on the meeting says so, and the Panopto search
skips its classes.

## Steps

1. Schema v8: a column on `meetings`, off by default, following ARCHITECTURE.md "Adding
   data: the rules" (`stepByStep` step, `test/drift`, the adapter's `added`). The server
   needs no change. Devices download everything once after updating.
2. The switch in the meeting sheet, shown when Panopto is set up.
3. The search and "Find in Panopto" skip these meetings, and Matching details says why.
   Links already there stay; pasting one by hand still works.
4. Tests: the matcher, both directions of sync, a backup from an older version, and the
   random sync test (1,000 runs, `JOBS=2`).
