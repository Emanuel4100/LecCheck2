# Google Calendar

**Status:** researched 2026-12-11, no option chosen yet. **Research:**
[RESEARCH.md](RESEARCH.md) (free limits, Google's review, the three ways in detail,
sources). Ask the owner before building.

## In simple words

- LecCheck's classes could show up in Google Calendar, and the free Cloudflare plan
  isn't what stands in the way: none of the ways makes the server do real work.
- There are three ways. They differ in how fast changes show, which devices they work
  on, and whether Google has to review the app first.
- Google's review is free, but it needs a website on a domain we own (about $10 a year).
  Without it, people see a warning and only 100 can ever connect.

## The three options

1. **Connect Google Calendar.**
   - The app makes a "LecCheck" calendar in the user's Google account and keeps it up to
     date by talking to Google directly.
   - The server only helps with Google's sign-in.
   - Changes show in seconds, on every platform.
   - Needs Google's review for more than 100 users.
2. **A calendar link.**
   - The server keeps a copy of the schedule as an `.ics` file at a secret link, and the
     user subscribes to it in Google Calendar (or Apple Calendar, Outlook).
   - No review needed.
   - Google refreshes it only every several hours, sometimes once a day.
3. **The phone's own calendar.**
   - The app writes the classes into a calendar on the phone; if the user picks their
     Google calendar, the phone syncs it to Google.
   - No server and no review.
   - Android and iPhone only.

| | Cloudflare cost | Google review | Changes show in | Platforms | Work |
|---|---|---|---|---|---|
| 1. Connect Google Calendar | tiny (token refreshes) | needed for >100 users and no warning | seconds | all | large (about a release) |
| 2. Calendar link | small (Google's reads, a few % of the free limit for 1,000 users) | none | hours to a day | all, signed in | small to medium |
| 3. Phone calendar | none | none | minutes | Android, iPhone | medium |

The options can be combined, for example the link first and Connect later.

## What each option would need

### 1. Connect Google Calendar

**Google Cloud (the "LecCheck" project):**
- Turn on the Google Calendar API.
- Add `calendar.app.created` under Data Access, and check the tier the console shows
  for it.
- For more than 100 users and no warning:
  - a domain;
  - the domain verified in Search Console;
  - the home page and the privacy page moved there (they're served by the Worker
    today: `server/src/pages.ts`);
  - the brand check, then the scope check, with a YouTube demo video and a written
    reason.

**Server:**
- `/v1/gcal/start`, `/callback`, `/token` and `/refresh`, built like the sign-in broker
  in `server/src/auth.ts`: PKCE, `access_type=offline`, `include_granted_scopes`, and the
  calendar scope only.
- The refresh token goes back to the device and is never stored on the server.

**App:**
- The tokens go in `flutter_secure_storage`, the way the session is kept.
- The LecCheck calendar's id goes in a synced setting, so every device fills the same
  calendar.
- **A sync step:**
  - It compares the events that should exist (`ScheduleRepository.loadWindow`) with
    those already written (a local, non-synced table).
  - It sends the difference in batch requests of up to 50.
  - Event ids come from `sessionId` in base32hex, so two devices never make duplicates.
- **Errors:**
  - 401: refresh the token.
  - 403/429: back off.
  - 404/410: the user deleted the calendar, so offer to make it again.
  - A revoked grant: show Connect again.
- **Settings → Google Calendar:** Connect, the status, Sync now, and Disconnect
  (revokes access, and optionally deletes the calendar). Strings in EN and HE.

**Schema:** the new tables or settings follow the usual routine:
- `dart run drift_dev make-migrations`;
- a `stepByStep` step;
- a test in `test/drift`;
- defaults in `_Adapter.added` for synced columns.

**Tests:** domain tests for the comparison (moves, cancellations, holidays, a semester
ending), and the sync against a fake Google API.

### 2. A calendar link

**App:**
- `domain/ics.dart` builds the `.ics` from `loadWindow`:
  - `UID` is `sessionId`, with `TZID=Asia/Jerusalem`;
  - recurring events (`RRULE`, `EXDATE`, `RECURRENCE-ID`) keep it under the 64 KB row
    cap.
- After changes, a debounced upload.
- **Settings → Calendar link:** Copy link, Add to Google Calendar
  (`calendar.google.com/calendar/render?cid=webcal://…`) and Reset link.
- For guests, a one-time Save .ics file.
- Strings in EN and HE.

**Server:**
- A `feed` table in the user's Durable Object (the secret and the file).
- `PUT /v1/feed`, which needs the app's token.
- A public `GET /v1/feed/<secret>.ics`:
  - with `ETag` and `Last-Modified`;
  - with a secret-to-account mapping that doesn't reveal the Google id (an encrypted
    token, or a row in the directory object);
  - counted against the per-user limits that already exist.

**Docs:** the privacy page (`server/src/pages.ts`) mentions the link.

**Tests:** the ICS builder against known schedules (every N weeks, moved and canceled
classes, holidays); the server routes in `server/test`.

### 3. The phone's own calendar

**App:**
- `device_calendar_plus`, with calendar permission on Android and iOS.
- A per-device switch: this phone writes the classes into the calendar it picks.
- A local table linking each phone event to its `sessionId`.
- A sync step like option 1's, without the network.

**Prototype first:** check whether a calendar the app makes can reach Google; the
research says probably not.

**Tests:** the comparison step, shared with option 1 if both are built.

## Open questions

1. **Which option,** or which mix (for example the link first and Connect later)?
2. **Which direction:** classes into Google (assumed above), events from Google into
   LecCheck, or both? Events from Google need a read scope that sees everything.
3. **Is about $10 a year for a domain OK?** It would also fix the sign-in page showing
   "leccheck.workers.dev".
4. **What Google should show:**
   - Attendance (a ✓ in the title)?
   - Canceled classes removed, or shown as canceled?
   - Reception hours and one-time classes?
