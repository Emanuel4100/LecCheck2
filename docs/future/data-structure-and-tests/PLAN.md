# A better data structure and test suite

**Status:** shipped in 2.4.0-beta ([CHANGELOG](../../CHANGELOG.md#240-beta--2026-12-23)), decided 2026-12-21; every step done 2026-12-22. **Research:** 2026-12-21, in
[RESEARCH.md](RESEARCH.md). Ask the owner before building anything beyond the steps below.

## In simple words

The data structure is sound and stays. Before new kinds of data arrive (a subject for each
class in 2.4.0, assignments in 2.5.0), two things make adding them safe: an older LecCheck
refuses a newer database instead of risking it, and a device that dropped data it didn't
know yet downloads everything again once after updating. A test helper checks that every
per-class field survives moving a class, and the rules for adding data are written down.

## Steps (2.4.0-beta, in the roadmap's order)

1. The older-app guard (ROADMAP "Still open": an older LecCheck opening a newer database).
   Built 2026-12-21.
2. The full download after the schema grows (RESEARCH.md, option 1; the "data shape"
   number is the schema version). Built 2026-12-21.
3. The test helper for per-class fields and moves. Built 2026-12-22
   (`test/core/class_fields_test.dart`).
4. The rules in ARCHITECTURE.md (RESEARCH.md, "Adding things later"). Written
   2026-12-22 ("Adding data: the rules").

## Not now

- Keeping unknown fields in an extras column (RESEARCH.md, option 2).
- Moving links and contacts to a row per item.
- Removing old tombstones.
