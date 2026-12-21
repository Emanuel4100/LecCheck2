import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/adaptive.dart';
import 'app/after_class_looks.dart';
import 'app/app.dart';
import 'app/background_reminders.dart';
import 'app/move_controller.dart';
import 'app/notification_controller.dart';
import 'app/providers.dart';
import 'app/recordings_controller.dart';
import 'app/router.dart';
import 'app/sync_providers.dart';
import 'app/update_controller.dart';
import 'app/widget_controller.dart';
import 'core/dev/dev_log.dart';
import 'core/dev/frame_stats.dart';
import 'core/recordings/panopto_connection.dart';
import 'domain/local_date.dart';
import 'core/report/report_sender.dart';
import 'features/settings/move_dialog.dart';
import 'features/settings/panopto_pairing.dart';
import 'features/settings/report_page.dart';
import 'features/settings/update_dialog.dart';
import 'features/settings/update_notices.dart';

/// Startup does only local work: read preferences, then show UI. The
/// database opens on its own isolate; notifications are set up after the
/// first frame; nothing waits on the network.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DevLog.start();
  FrameStats.instance.start();
  if (AppIdiom.isAndroid) {
    // Draw behind the status and navigation bars on every Android version
    // (15+ enforces it); the theme makes the bars transparent.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['LecCheck'], _license);
    final ofl = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Rubik'], ofl);
  });
  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
  final container = ProviderContainer(
    overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
  );
  runApp(
    UncontrolledProviderScope(container: container, child: const LecCheckApp()),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    // Needs no database: with data from a newer LecCheck, its page updates.
    _updateChecks(container);
    _whenDatabaseOpens(container, () {
      NotificationController(container).start();
      scheduleDailyTopUp();
      WidgetController(container).start();
      _dailySnapshots(container);
      _recordingLinks(container);
      _afterClassLooks(container);
      _panoptoPairing(container);
    });
  });
}

/// Runs [start] once the database opened ([databaseCheckProvider]): not with
/// data from a newer LecCheck, where every read fails (and an unawaited one
/// would be logged as an error to report).
void _whenDatabaseOpens(ProviderContainer container, void Function() start) {
  var done = false;
  ProviderSubscription<AsyncValue<DatabaseCheck>>? subscription;
  void check(AsyncValue<DatabaseCheck> value) {
    if (done || !(value.hasValue || value.hasError)) return;
    done = true;
    subscription?.close();
    if (value.value == DatabaseCheck.ok) {
      start();
    } else {
      debugPrint('Startup tasks not started: the database did not open');
    }
  }

  subscription = container.listen(
    databaseCheckProvider,
    (_, next) => check(next),
    fireImmediately: true,
  );
  if (done) subscription.close();
}

/// Panopto recordings (experimental): a look at startup and when the app
/// comes back, at most every 3 hours (the linker keeps the time).
void _recordingLinks(ProviderContainer container) {
  void look() => container.read(panoptoProvider.notifier).lookIfDue();
  look();
  AppLifecycleListener(onResume: look);
}

/// Panopto recordings: a look at a course's new recordings 15 minutes after
/// each of its classes, then again while the class has no link. Planned at
/// start, on return to the app, when the schedule or the connection
/// changes, and when the switch in Settings does.
void _afterClassLooks(ProviderContainer container) {
  final looks = AfterClassLooks(
    sessions: () async {
      final repo = container.read(repositoryProvider);
      final today = LocalDate.today();
      final window = await repo.loadWindow(today.addDays(-1), today);
      final folders = await repo.panoptoFolders();
      final codes = {
        for (final data in window.semesters)
          for (final c in data.courses) c.id: c.code.trim(),
      };
      return [
        for (final s in window.index.all)
          // A folder set, or one to find by the course number; not "none".
          if (switch (folders[s.courseId]) {
            null => (codes[s.courseId] ?? '').isNotEmpty,
            final refs => refs.isNotEmpty,
          })
            s,
      ];
    },
    look: (courseId) =>
        container.read(panoptoProvider.notifier).lookAfterClass(courseId),
    enabled: () =>
        container.read(panoptoProvider).status == PanoptoStatus.connected &&
        container.read(panoptoAfterClassProvider),
  );
  void plan() => unawaited(looks.tick());
  plan();
  AppLifecycleListener(onResume: plan);
  container
    ..listen(occurrenceIndexProvider, (_, _) => plan())
    ..listen(panoptoProvider.select((v) => v.status), (_, _) => plan())
    ..listen(panoptoAfterClassProvider, (_, _) => plan());
}

/// On a device holding the Panopto vault key: answers the account's new
/// devices asking for it, and shows "Allow" with the code to compare. At
/// start, when the app comes back, and when live sync says a request or
/// the vault changed.
void _panoptoPairing(ProviderContainer container) {
  var running = false;
  var again = false;
  Future<void> check() async {
    if (running) {
      again = true;
      return;
    }
    running = true;
    try {
      do {
        again = false;
        final controller = container.read(panoptoProvider.notifier);
        final prompts = await controller.pairPrompts();
        if (prompts.isEmpty) continue;
        final router = container.read(routerProvider);
        await pastSplash(router);
        for (final prompt in prompts) {
          final context = router.routerDelegate.navigatorKey.currentContext;
          if (context == null || !context.mounted) break;
          await showAllowPairing(context, controller, prompt);
        }
      } while (again);
    } finally {
      running = false;
    }
  }

  check();
  AppLifecycleListener(onResume: check);
  container.read(panoptoNudgesProvider).stream.listen((_) {
    check();
    container.read(panoptoProvider.notifier).reload();
  });
}

/// Saves the day's automatic backup at startup, and when the app comes back
/// after a day in the background.
void _dailySnapshots(ProviderContainer container) {
  void take() => container
      .read(snapshotServiceProvider)
      .takeDailyIfDue()
      .catchError((Object e) => debugPrint('Daily snapshot failed: $e'));
  take();
  AppLifecycleListener(onResume: take);
}

/// Looks for a new release (at every start, and at most once a day when the
/// app comes back), and sends bug reports that waited for a connection. Offers
/// to report an error the previous session ended with. Linux installs made
/// by install.sh are asked to move to the Flatpak instead.
void _updateChecks(ProviderContainer container) {
  final moving = container.read(moveProvider.notifier).init();
  void check({bool startup = false}) {
    final updates = container.read(updateProvider.notifier);
    final move = container.read(moveProvider.notifier);
    // Whether the update Restart was installing is this LecCheck now.
    final installed = startup
        ? updates.takeInstalled()
        : Future<InstalledUpdate?>.value();
    (updates.check(startup: startup), moving, installed).wait.then((
      results,
    ) async {
      // Once per launch: the move window, or while an update waits, the
      // update window.
      final router = container.read(routerProvider);
      await pastSplash(router);
      final context = router.routerDelegate.navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      if (results.$3 case final result?) showInstalledNotice(context, result);
      if (container.read(moveProvider).offered) {
        if (move.takePrompt()) showMoveDialog(context);
      } else if (updates.takePrompt()) {
        showUpdateDialog(context);
      }
    });
    if (ReportSender.available) {
      container.read(reportSenderProvider).flush().catchError((Object e) {
        debugPrint('Queued reports not sent: $e');
        return 0;
      });
    }
  }

  check(startup: true);
  AppLifecycleListener(onResume: check);
  container.read(lastErrorProvider.notifier).load();
}

/// The app's own license notice (full text: LICENSE in the repository).
const _license = '''Copyright (C) 2026 Emanuel

LecCheck is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

LecCheck is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

You should have received a copy of the GNU General Public License along with LecCheck. If not, see <https://www.gnu.org/licenses/>.''';
