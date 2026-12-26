import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/courses/course_builder_page.dart';
import '../features/courses/course_editor_page.dart';
import '../features/courses/course_page.dart';
import '../features/courses/courses_page.dart';
import '../features/courses/meeting_sheet.dart';
import '../features/developer/developer_page.dart';
import '../features/onboarding/setup_choice_page.dart';
import '../features/onboarding/welcome_page.dart';
import '../features/semester/semester_choice_page.dart';
import '../features/semester/semester_form_page.dart';
import '../features/sessions/all_sessions_page.dart';
import '../features/developer/panopto_debug_page.dart';
import '../features/settings/data_recovery_page.dart';
import '../features/settings/newer_data_page.dart';
import '../features/settings/panopto_found_page.dart';
import '../features/settings/panopto_section.dart';
import '../features/settings/report_page.dart';
import '../features/settings/settings_page.dart';
import '../features/settings/timetable_import_page.dart';
import '../features/stats/stats_page.dart';
import '../features/today/past_classes_page.dart';
import '../features/today/today_page.dart';
import '../features/week/week_page.dart';
import 'adaptive.dart';
import 'data_recovery.dart';
import 'providers.dart';
import 'shell.dart';

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects when the semester list loads or changes.
  final refresh = ValueNotifier(0);
  ref.listen(semestersProvider, (_, _) => refresh.value++);
  ref.listen(databaseCheckProvider, (_, _) => refresh.value++);
  ref.listen(dataRecoveryProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/',
    refreshListenable: refresh,
    // A location no route matches (e.g. from an intent) starts the app
    // normally instead of showing go_router's error page.
    onException: (_, _, router) => router.go('/'),
    redirect: (context, state) {
      // Data from a newer LecCheck: only the page that asks to update.
      final check = ref.read(databaseCheckProvider).value;
      if (check == DatabaseCheck.newer) {
        return state.matchedLocation == '/newer-data' ? null : '/newer-data';
      }
      // Data that doesn't open: getting it back, or reporting it. It stays
      // there until the new database is filled.
      final recovering =
          state.matchedLocation == '/data-recovery' &&
          ref.read(dataRecoveryProvider);
      if (check == DatabaseCheck.damaged ||
          check == DatabaseCheck.failed ||
          recovering) {
        return const {
              '/data-recovery',
              '/report',
            }.contains(state.matchedLocation)
            ? null
            : '/data-recovery';
      }
      final semesters = ref.read(semestersProvider);
      if (!semesters.hasValue) return null;
      final location = state.matchedLocation;
      // Without a semester: the welcome screen and the ways to make one.
      final onboarding =
          location == '/welcome' ||
          location == '/setup' ||
          location == '/timetable-import' ||
          location.startsWith('/semester');
      final hasSemester = semesters.value!.isNotEmpty;
      if (location == '/data-recovery') {
        return hasSemester ? tabPaths[ref.read(startTabProvider)] : '/welcome';
      }
      if (!hasSemester && !onboarding) return '/welcome';
      if (hasSemester && location == '/') {
        return tabPaths[ref.read(startTabProvider)];
      }
      if (hasSemester && location == '/welcome') return '/today';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const _Splash()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomePage()),
      GoRoute(path: '/newer-data', builder: (_, _) => const NewerDataPage()),
      GoRoute(
        path: '/data-recovery',
        builder: (_, _) => const DataRecoveryPage(),
      ),
      GoRoute(
        path: '/setup',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const SetupChoicePage(),
      ),
      GoRoute(
        path: '/choose-semester',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const SemesterChoicePage(),
      ),
      GoRoute(
        path: '/timetable-import',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => TimetableImportPage(
          semesterId: state.uri.queryParameters['semester'],
        ),
      ),
      GoRoute(
        path: '/panopto-setup',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const PanoptoSetupPage(),
      ),
      GoRoute(
        path: '/panopto-debug',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const PanoptoDebugPage(),
      ),
      GoRoute(
        path: '/panopto-found',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const PanoptoFoundPage(),
      ),
      GoRoute(
        path: '/semester',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => SemesterFormPage(
          semesterId: state.uri.queryParameters['id'],
          thenCourses: state.uri.queryParameters['then'] == 'courses',
        ),
      ),
      GoRoute(
        path: '/past-classes',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            PastClassesPage(ids: state.extra as List<String>?),
      ),
      GoRoute(
        path: '/course-builder',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const CourseBuilderPage(),
      ),
      StatefulShellRoute(
        builder: (_, _, shell) => shell,
        navigatorContainerBuilder: (_, shell, children) =>
            AppShell(shell: shell, children: children),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (_, _) => const TodayPage(),
                routes: [
                  GoRoute(
                    path: 'sessions',
                    builder: (_, _) => const AllSessionsPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/week', builder: (_, _) => const WeekPage()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/courses',
                builder: (_, _) => const CoursesPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (_, state) =>
                        CoursePage(courseId: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'classes',
                        builder: (_, state) => AllSessionsPage(
                          courseId: state.pathParameters['id'],
                          only: ClassFilter.values
                              .asNameMap()[state.uri.queryParameters['only']],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/stats', builder: (_, _) => const StatsPage()),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootKey,
        // Desktop: Settings keeps the sidebar, so it switches in place like
        // a tab instead of sliding in.
        pageBuilder: (_, state) => AppIdiom.isDesktop
            ? NoTransitionPage(key: state.pageKey, child: const SettingsPage())
            : MaterialPage(key: state.pageKey, child: const SettingsPage()),
      ),
      GoRoute(
        path: '/report',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            ReportPage(lastError: state.uri.queryParameters['error']),
      ),
      GoRoute(
        path: '/developer',
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const DeveloperPage(),
      ),
      GoRoute(
        path: '/course-editor',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => CourseEditorPage(
          courseId: state.uri.queryParameters['id'],
          startWithOneTime: state.uri.queryParameters['oneTime'] == '1',
          seed: MeetingSeed.fromQuery(state.uri.queryParameters),
          name: state.uri.queryParameters['name'] ?? '',
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) =>
      Scaffold(backgroundColor: Theme.of(context).colorScheme.surface);
}

/// Waits (up to 15 s) until the router has left the splash route for Today
/// or Welcome: a window opened on the splash went away with it.
Future<void> pastSplash(GoRouter router) async {
  bool past() => router.routerDelegate.currentConfiguration.uri.path != '/';
  if (!past()) {
    final left = Completer<void>();
    void check() {
      if (past() && !left.isCompleted) left.complete();
    }

    router.routerDelegate.addListener(check);
    try {
      await left.future.timeout(const Duration(seconds: 15), onTimeout: () {});
    } finally {
      router.routerDelegate.removeListener(check);
    }
  }
  await SchedulerBinding.instance.endOfFrame;
}
