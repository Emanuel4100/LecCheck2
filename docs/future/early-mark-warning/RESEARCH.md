# Asking before marking a class Attended early: research

## Where a class is marked (2026-12-22)

Through `markSession` (`features/session/session_actions.dart`):

- the right-click menu on a class card or a Week tile (`session_menu.dart`);
- long-press: the status picker (`showStatusPicker` in `session_tile.dart`), on cards
  and Week tiles;
- a swipe on a class card (`confirmDismiss`) and its ✓ / ✗ buttons (`MarkButton`); the
  mouse's ✓ / ✗ show only on a class that has started;
- Home's Attended button with its menu (`today_page.dart`): only while the class is going
  on, so it never asks.

Not through `markSession`:

- the class's sheet: its status buttons and keys 1–6 call `repo.setStatus` directly
  (`session_sheet.dart`), and tapping the current status takes it away;
- Needs marking's swipe (`_swiped` in `today_page.dart`, then `markSession`) and Mark all
  (`markSessions`): only classes that already happened;
- the past classes question (`past_classes_page.dart`): only classes that already
  happened;
- notifications: the after-class reminder comes after the class;
- the Android widget: its Attended and Missed buttons show only once a class has started
  (`TodayWidget.kt`, `s.start <= now`).

`Occurrence.hasStarted(now)` is the check (`start` already follows a one-week move).
Skipped ahead of time is a feature: it drops the class's before-class reminder
(2.0.0-beta.13).
