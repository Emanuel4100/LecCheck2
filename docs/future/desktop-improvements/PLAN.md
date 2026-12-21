# Windows and Linux improvements

**Status:** researched 2026-12-21, in [RESEARCH.md](RESEARCH.md); not now (the owner's
choice, 2026-12-21). Ask the owner before building. Linux smoothness has its own folder
([linux-frame-pacing](../linux-frame-pacing/PLAN.md), on hold).

## In simple words

LecCheck on Linux isn't slow: it uses no CPU when idle and normal memory for a Flutter
app. What's missing is around it: on Linux reminders only fire while LecCheck is open; on
Windows there are no reminders, no tray and no start at login, and the setup isn't signed
(Windows warns before running it). Each has a fix, listed in RESEARCH.md.

## Open questions

- Which of RESEARCH.md's list, and in which release?
- A tray on Linux needs a new Flatpak permission, which the in-app update refuses: one
  release would update through `flatpak update`. Worth it, or the Background portal
  only?

## Steps

Once it's planned.
