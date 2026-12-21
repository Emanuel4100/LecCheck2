# Automatic updates: research

Researched on 2026-12-21 (2.3.0-beta).

## Today

`UpdateController` (`app/lib/app/update_controller.dart`) checks at every start and at
most once a day on resume; `takePrompt()` opens the update window once per launch.
Settings → About has one switch (`update.check`). Ways in (`UpdateVia`): `apk` (Android:
download, SHA-256 against the signed manifest, then `ACTION_VIEW` on the APK, which always
shows Android's installer), `flatpak` (the portal's `Update`, then Restart spawns the new
version), `setup` (Windows: download and check the setup, Restart runs it with
`/VERYSILENT /NORESTART /RELAUNCH=1`), `browser`, `move`.

## Per platform

- **Flatpak.** The portal's `UpdateMonitor.Update` installs while the app keeps running;
  the running instance stays on its commit until restarted ("local-commit … Restarting
  the application will cause this commit to be used"), and `Spawn` with
  `FLATPAK_SPAWN_FLAGS_LATEST_VERSION` (2) starts the latest. The first `Update` shows a
  desktop dialog, and the answer is kept per app (CLAUDE.md; `flatpak permission-set
  flatpak updates com.leccheck.app yes|no|ask`). Limit: "updates are only allowed if the
  new version has the same permissions (or less) … If the new version requires a new
  permission then the operation will fail with … NotSupported."
- **Windows.** The setup already runs silently. Automatic: download and check quietly, run
  the setup when LecCheck closes (without `RELAUNCH`), or Restart now.
- **Android.** One tap: download and check quietly, then the existing installer intent.
  No tap: `PackageInstaller` with `SessionParams.setRequireUserAction(USER_ACTION_NOT_REQUIRED)`
  (API 31+). All must hold: the flag set; the app being installed targets at least API 29
  on Android 12, 30 on 13, 31 on 14, 33 on 15, 34 on 16 (35 on the next one) — LecCheck
  targets 36 (Flutter 3.47.6); the installer is the update owner, the installer of record,
  or the app updating itself; it declares `UPDATE_PACKAGES_WITHOUT_USER_ACTION`. "Session
  owners should always be prepared to handle STATUS_PENDING_USER_ACTION" (some phones
  still ask). Android stops the app while it replaces it, so install only after the user
  left LecCheck, and say "Updated" in a notification.
- **iPhone.** AltStore/SideStore update the app; no setting there.

## Sources

- [PackageInstaller.SessionParams](https://developer.android.com/reference/android/content/pm/PackageInstaller.SessionParams)
  (`setRequireUserAction`, `setRequestUpdateOwnership`).
- [The Flatpak portal's interface](https://github.com/flatpak/flatpak/blob/master/data/org.freedesktop.portal.Flatpak.xml).
- [Matthias Clasen, "More on Flatpak updates" (2019)](https://blogs.gnome.org/mclasen/2019/12/19/9100/).
