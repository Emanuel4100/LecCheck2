# Windows and Linux improvements: research

Researched on 2026-12-21 (2.3.0-beta).

## Measured on the owner's PC (Linux, Hyprland, the Flatpak)

- Idle CPU: 0 ticks in 10 s, 8 context switches of the main thread; 35 threads.
- Memory: 218 MB resident (115 MB anonymous, 108 MB file-backed), after 42 minutes open.
- Startup does only local work before the first frame (`main.dart`: preferences, then
  `runApp`; notifications, updates and Panopto after it).
- Installed size 35.4 MB on the freedesktop 26.08 runtime. Release 2.3.0-beta: Windows
  setup 13 MB, arm64 APK 27 MB, universal APK 77 MB, IPA 11 MB.

## The list

| | Today | Fix |
|---|---|---|
| Linux smoothness | Week loses about 1 frame in 11 at 100 Hz | [linux-frame-pacing](../linux-frame-pacing/PLAN.md), then on by default after GNOME and KDE tries |
| Linux reminders | Only while LecCheck runs | Keep running when the window closes and start hidden at login. A tray (StatusNotifierItem) needs `--talk-name=org.kde.StatusNotifierWatcher`: the portal's `Update` refuses a version with new permissions (NotSupported), so that release updates through `flatpak update`. The Background portal needs no permission; check what Hyprland's portals offer |
| Windows reminders | None | `flutter_local_notifications` schedules them on Windows; without MSIX a shown one can't be taken back, and actions with the app closed need a COM activator from the setup (ROADMAP "Later") |
| Windows tray, start at login | None | As for Linux |
| Windows signing | Unsigned: SmartScreen's warning | SignPath Foundation (free for open source; the publisher shown is "SignPath Foundation") |
| Windows speed | Only CI's smoke test | A test build on the owner's Windows PC with Developer → Rendering's counts |
| Desktop layout | Phone-like in places | [desktop-linux-layout](../desktop-linux-layout/PLAN.md): ask what feels mobile |
