import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../onboarding/first_run.dart';
import '../session/session_actions.dart';

/// On Today after courses were added whose classes already happened (a
/// semester that started earlier, a course added late): what to do with
/// them. Asked once.
class PastClassesCard extends ConsumerWidget {
  const PastClassesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(pastClassesToAskProvider);
    if (ids.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final semester = ref.read(currentSemesterIdProvider);
    void done() {
      if (semester != null) {
        ref.read(pastClassesProvider.notifier).done(semester);
      }
    }

    final index = ref.read(occurrenceIndexProvider);
    final courses = {for (final id in ids) ?index.byId[id]?.courseId};
    final course = courses.length == 1
        ? ref.watch(courseProvider(courses.single))
        : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListTile(
                leading: const Icon(LecIcons.history),
                title: Text(l.pastClassesTitle(ids.length)),
                subtitle: Text(
                  course == null
                      ? l.pastClassesBody
                      : l.pastClassesBodyCourse(course.name),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                // One under the other when they don't fit side by side.
                child: OverflowBar(
                  alignment: MainAxisAlignment.end,
                  overflowAlignment: OverflowBarAlignment.end,
                  // Stacked: Mark all attended on top.
                  overflowDirection: VerticalDirection.up,
                  spacing: 4,
                  overflowSpacing: 4,
                  children: [
                    TextButton(
                      onPressed: done,
                      child: Text(l.pastClassesLater),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        // Oldest first.
                        context.push(
                          '/past-classes',
                          extra: ids.reversed.toList(),
                        );
                        done();
                      },
                      child: Text(l.pastClassesGoThrough),
                    ),
                    FilledButton(
                      onPressed: () {
                        markSessions(context, ref, [
                          for (final id in ids) ?index.byId[id],
                        ], AttendanceStatus.attended);
                        done();
                      },
                      child: Text(l.markAllAttended),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
