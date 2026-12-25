# The open beta: research

2026-12-25, on 2.4.0-beta.

## Data

- **A damaged database left LecCheck on its empty splash forever.** Reproduced with a
  broken header, broken pages and a file cut in half: still on `/` after a minute.
- **An emptied database file looks like a new install**: Welcome, with no word about the
  automatic backups beside it.
- No copy is saved before a database upgrade (`snapshot_service.dart` saves one a day, and
  before imports, restores and sign-outs).
- Sync is tested with two devices and fixed steps only.
- `PRAGMA quick_check` on a PC: under 1 ms for 2,500 rows (1.2 MB, about a degree), 16 ms
  for 50,000 rows (23 MB).

## Android's developer verification

- Apps from developers not registered with Google need a one-day process on each phone
  (developer mode, a restart, a day's wait) to install, **and to update**. Four countries
  since 2026-09-30, worldwide in stages from January 2027. No date found for Israel.
- A Play Console account ($25 once) registers apps distributed outside Play too. The free
  limited account allows 50 devices.
- The Play Store: 12 testers for 14 days in a row (personal accounts made after
  2023-11-13), no self-updater, a web page for deleting an account, and the developer's
  legal name, country and email shown publicly.

## The server

- Free, a day, for everyone together: 100,000 Durable Object requests, 100,000 rows
  written, 5 million rows read; 5 GB in all. Over a limit, sync pauses until 00:00 UTC.
- "A few hundred requests a day" per user (`server/README.md`) was never measured; it
  would mean only a few hundred users.
- The paid plan starts at $5 a month and doesn't stop at a limit, so it can also cost
  more. Look at it again after measuring.

## Sources

- https://developer.android.com/developer-verification and its
  [FAQ](https://developer.android.com/developer-verification/guides/faq)
- https://developer.android.com/developer-verification/guides/google-play-console
- https://www.androidauthority.com/android-sideloading-rules-developer-verification-global-3737188/
- https://support.google.com/googleplay/android-developer/answer/14151465 (12 testers)
- https://support.google.com/googleplay/android-developer/answer/13628312 (public details)
- https://developers.cloudflare.com/durable-objects/platform/pricing/
- https://support.google.com/cloud/answer/15549049 (the sign-in window's branding)
