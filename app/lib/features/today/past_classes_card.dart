import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../onboarding/first_run.dart';
import '../session/session_actions.dart';

/// On Today after a first setup in a semester that started earlier: what to
/// do with the classes that already happened. Asked once.
class PastClassesCard extends ConsumerWidget {
  const PastClassesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asked = ref.watch(pastClassesProvider);
    final current = ref.watch(currentSemesterIdProvider);
    // Not the class going on now: it hasn't happened yet.
    final now = ref.watch(nowNextProvider);
    final ids = [
      for (final id in ref.watch(needsMarkingProvider).items)
        if (id != now) id,
    ];
    if (asked == null || asked != current || ids.isEmpty) {
      return const SizedBox.shrink();
    }
    final l = AppLocalizations.of(context);
    final done = ref.read(pastClassesProvider.notifier).done;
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
                subtitle: Text(l.pastClassesBody),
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
                        done();
                        context.push('/past-classes');
                      },
                      child: Text(l.pastClassesGoThrough),
                    ),
                    FilledButton(
                      onPressed: () {
                        final index = ref.read(occurrenceIndexProvider);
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
