# The open beta

**Status:** building (opening March 1-4, 2027, before the semester starts on March 7).
**Research:** 2026-12-25, in [RESEARCH.md](RESEARCH.md).

## In simple words

Open LecCheck to everyone before the second semester. The core is sound; what's missing is
mostly what happens when something goes wrong for a stranger who can't ask the developer.

## Decided by the owner (2026-12-25)

- Safety first, then assignments (put on hold on 2026-12-26; 2.6.0-beta has the owner's
  note instead). What runs late waits until after the opening.
- Android from the website (the Play Store later, as its own step), Linux, and Windows as
  experimental. iPhone isn't offered.
- No paid domain: Google's sign-in window may show the server's address.

## Releases

| Target | What | Contents |
|---|---|---|
| January 20 (ready December 26) | **2.5.0-beta, safe data** ([CHANGELOG](../../../CHANGELOG.md#250-beta--2026-12-26)) | The steps below, all built |
| February 10 | **The server** | Measure real use (goal: 500 users in half of the free limits); a switch that pauses new accounts; limit abuse |
| February 14 | **2.6.0-beta, looks and the course page** | [ROADMAP](../../ROADMAP.md) "Next", schema v8. What isn't ready by February 18 waits until after the opening |
| February 28 | **2.7.0-beta, the open beta** | Fixes only: tried by 3-5 new students, semester A to B, large text and screen readers, real devices, Hebrew, the website's text |
| March 1-4 | **Opening** | The monitoring removed (ROADMAP "Still open"), the new privacy policy, one course first, everyone two days later |

## Steps for 2.5.0-beta (no schema change)

1. **A recovery page** when the database doesn't open. Built 2026-12-25.
2. **A check of the database** at every start (about 1 ms, so not once a day as first
   planned). Built 2026-12-25, with step 1.
3. **A copy before every database upgrade**, the last two kept; no copy, no upgrade; the
   recovery page goes back to the data from before a failed one. Built 2026-12-26.
4. **What a restore will change**, for imports and automatic backups: one page, by course.
   Built 2026-12-26.
5. **A random sync test**: 3-5 simulated devices, a printed seed. Built 2026-12-26
   (`scripts/random_sync_test.sh`). It found three ways a change could be lost on a device
   whose clock is more than 5 minutes fast, all fixed. Not in it: "Delete cloud data" and
   rolling the server back, two copies of the app writing at once, and changes refused
   for their size or a full account.

## Only the owner can do

- By January 20: a Google Play Console account ($25, ID, proof of address), and
  `com.leccheck.app` registered as an app distributed outside Play.
- By mid-February: a new `REPORTS_GITHUB_TOKEN` (it expires on March 7, 2027).
- Google's sign-in window, seen with an account that never used LecCheck.

## Open only if

- LecCheck is registered with Google, and an APK installs normally.
- A damaged database can be recovered on Android, Linux and Windows. Passed on all three
  on 2026-12-26 (commit 55441f4).
- The random sync test passes 1,000 runs. Passed on 2026-12-26.
- Testers had two weeks on the last schema with no lost data.
- The server has room, and the monitoring is gone.

If a safety line fails, open without new cloud accounts: LecCheck works fully on one
device.
