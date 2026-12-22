# Asking before marking a class Attended early

**Status:** shipped in 2.4.0-beta ([CHANGELOG](../../CHANGELOG.md#240-beta--2026-12-23)), decided 2026-12-22. **Research:** 2026-12-22, in
[RESEARCH.md](RESEARCH.md).

## In simple words

Tapping Attended on a class that hasn't started yet is almost always a mistake: the
wrong day in Week, or a later class on the course's page. LecCheck will ask
first: "This class hasn't started yet. Mark it as attended anyway?" Nothing changes
unless you say yes. Every other mark (Missed, Watched, Read the summary, Skipped,
Canceled) works as today, so skipping or canceling a class ahead of time doesn't ask.

## Decided (the owner, 2026-12-22)

- **Only Attended** asks. The other marks stay silent.
- **Before the class starts**: once it has started (also while it's still going on),
  marking it Attended doesn't ask.
- **Ask first**: a dialog with Cancel and Mark attended. Cancel leaves the class as it
  was.

## Proposed, for the owner to check when it's built

- The dialog: **This class hasn't started yet** / "{Course}'s lecture starts tomorrow at
  10:00. Mark it as attended anyway?" (the day as Home says it: today, tomorrow, or the
  weekday and date) / **Cancel** · **Mark attended**.
- No "don't ask again": it only comes up by mistake, so it shouldn't need turning off.
- Taking a mark away (tapping Attended again in the class's sheet), Undo, and marking
  several classes at once never ask.

## Steps

1. **One check** in `session_actions.dart`: `confirmEarlyAttended(context, session,
   status)`, true unless the status is Attended, the class hasn't started (the minute
   clock), and the owner cancels the dialog.
2. **Every way in** uses it: `markSession` (the right-click menu, long-press, a swipe and
   the ✓ on a class card or a Week tile), and the class's sheet (its status buttons and
   keys 1–6), which marks through `repo.setStatus` directly. A swipe that is canceled puts
   the card back.
3. **Strings** (`earlyAttendedTitle`, `earlyAttendedBody`, `earlyAttendedConfirm`): the
   Hebrew reviewed by the owner on 2026-12-22 ("סמן כנוכחות" for the button).
4. **Tests**: a class that hasn't started asks, Cancel changes nothing, Mark attended
   marks it; a started class, and Skipped or Missed on one that hasn't started, don't ask;
   from the sheet, the card's menu and a swipe.
5. **The user guide and the changelog.**
