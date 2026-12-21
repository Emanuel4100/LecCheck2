# A better data structure: research

Reviewed on 2026-12-21 (2.3.0-beta, schema v6): the tables (`app/lib/core/db/tables.dart`),
the repository's adapters, the sync engine (`app/lib/core/sync/sync_engine.dart`) and the
server's store (`server/src/user-store.ts`, `merge.ts`, `protocol.ts`), with numbers from
a read-only copy of the owner's own database.

## In simple words

The structure is sound and doesn't need a rebuild. It needed one fix before new kinds of
data are added (a device on an older version drops what it doesn't know, and didn't get
it back after updating), and a few rules written down. Speed and size don't matter at
this scale for years.

## The owner's data (2026-12-21)

| Table | Rows | Of them deleted |
|---|---|---|
| semesters | 13 | 12 |
| courses | 29 | 25 |
| meetings | 73 | 55 |
| session_overrides | 307 | 208 |
| no_class_ranges | 16 | 8 |
| requirements | 1 | 0 |
| user_settings | 1 | 0 |

460 rows, a 212 KB file (53 pages of 4 KB). Of the 99 live per-class rows, 91 have a
status, 21 a note, none a move; 2 courses have links and 3 have contacts; no meeting has
links. The longest course row is about 500 bytes. A whole degree would be about 2,500
rows; the server allows 50,000 rows and 25 MB per account (`protocol.ts`).

## What works (keep)

- **A typed table per kind of thing**, with an index on each parent id: SQLite checks the
  types, and every load is by parent (live semester → courses → meetings → overrides), so
  rows whose parent was deleted are never shown.
- **Per-field last-writer-wins** on the server (`merge.ts`, hybrid logical clocks per
  field): two devices editing different fields of a row both keep their change.
- **The server doesn't know the columns**: rows are stored as JSON (`rows(tbl, id, data,
  clocks, version)`), so a new field needs no server change. A new table is one line in
  `SYNCED_TABLES`, deployed before the app.
- **Step-by-step migrations** tested from every earlier schema (`test/drift`), and
  `_Adapter.added` defaults so rows from older versions load.
- **Tombstones** (`deleted`) so deletions sync and Recently deleted can restore.
- **Stable keys** for enums, `yyyy-MM-dd` dates, minutes after midnight: no translated
  labels, no daylight-saving bugs.

## The gap: data a version doesn't know is lost on that device

`ScheduleRepository.applyRemoteRows` skips rows of a table it has no adapter for, and the
adapter's `fromJson` ignores fields it doesn't know. The sync cursor (`lastVersion`)
still moves past those rows. After the device updates to a version that knows them,
nothing downloads them again: a new table's rows, or a new field's values, are missing on
that device until each row changes again. The server keeps everything, and an older
app's edits are patches of the fields it changed, so it never erases them there.

Options:

1. **Download everything again after a data-shape change (chosen for 2.4.0).** A number
   in the app that grows whenever a release adds a synced table or field; when it's
   higher than the stored one, the next sync starts from cursor 0, as the first sync
   does: pending patches are re-applied on top (`applyServerRows`). Cost: one full
   download per device per such release (about 460 rows for the owner). Small.
2. **Keep what isn't understood**: an extras JSON column in every synced table and a
   table for rows of unknown tables, lifted into real columns by a later migration. Also
   keeps them in backups made by the older version. Touches every table; medium to large.

## Smaller weak spots

- **Lists stored as one value** (`courses.links`, `contacts`, `panoptoFolders`,
  `meetings.links`): two devices adding to one before they sync keep only one list. Rare
  for these (see the numbers). Leave them; anything new that's added many times
  (assignments, materials) gets a row per item.
- **One row per class keyed by its original date** (`{meetingId}_{yyyymmdd}`): every
  per-class feature shares it, and moves rely on `HistoryMove`. The planned test helper
  (2.4.0) checks each field survives moves. New features with their own lifetime
  (assignments) get their own table.
- **Older app, newer database**: no guard against `from > to` (ROADMAP "Still open");
  first in 2.4.0.
- **Tombstones are never removed**: 308 of 460 rows. Harmless at this size; removing them
  could bring a deleted row back from a device offline for long. Leave it.
- **No rule for which settings sync**: write it down (looks and per-device behavior stay
  on the device; the schedule and its data sync). Synced settings are columns of the
  single `user_settings` row.

## Adding things later

- **A field**: a column with a default, a `stepByStep` step, the default in
  `_Adapter.added`, a test in `test/drift`, and the data-shape number raised. No server
  change.
- **A kind of thing**: a table with `SyncedRow` and its parent id, an adapter, the
  server's `SYNCED_TABLES` (deployed first), the data-shape number raised; loaded through
  its live parent.
- **Avoid**: JSON lists for things added many times, and a generic "custom fields" box
  (a whole-value conflict again, and no type checks).
