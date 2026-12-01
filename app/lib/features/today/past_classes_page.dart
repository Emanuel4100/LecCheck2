import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/labels.dart';
import '../../app/providers.dart';
import '../../app/theme/colors.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';

/// The classes still to mark, one at a time and oldest first, with a big
/// button for each answer: quicker than the Needs marking list when a
/// semester started before LecCheck did. Back changes the one before.
class PastClassesPage extends ConsumerStatefulWidget {
  const PastClassesPage({super.key, this.ids});

  /// The classes to go through, oldest first; else all still to mark.
  final List<String>? ids;

  @override
  ConsumerState<PastClassesPage> createState() => _PastClassesPageState();
}

/// The answers offered, in order.
const _answers = [
  AttendanceStatus.attended,
  AttendanceStatus.watched,
  AttendanceStatus.missed,
];

class _PastClassesPageState extends ConsumerState<PastClassesPage> {
  /// The classes as they were when the page opened, so marking one doesn't
  /// move the others.
  late final List<String> _ids =
      widget.ids ??
      [
        for (final id in ref.read(needsMarkingProvider).items.reversed)
          // Not the class going on now.
          if (id != ref.read(nowNextProvider)) id,
      ];
  int _at = 0;

  Future<void> _mark(AttendanceStatus? status) async {
    final session = ref.read(occurrenceIndexProvider).byId[_ids[_at]];
    if (status != null && session != null) {
      HapticFeedback.selectionClick();
      await ref.read(repositoryProvider).setStatus(session, status);
    }
    if (mounted) setState(() => _at++);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final total = _ids.length;
    final done = _at >= total;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.pastReviewTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(value: total == 0 ? 1 : _at / total),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: done
                ? [
                    Icon(
                      LecIcons.doneAll,
                      size: 48,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.pastReviewDone,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.pastReviewDoneBody,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => context.pop(),
                      child: Text(l.done),
                    ),
                  ]
                : [
                    Text(
                      l.pastReviewProgress(_at + 1, total),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _Session(id: _ids[_at]),
                    const SizedBox(height: 24),
                    for (final status in _answers) ...[
                      _AnswerButton(
                        status: status,
                        onPressed: () => _mark(status),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (_at > 0)
                          TextButton(
                            onPressed: () => setState(() => _at--),
                            child: Text(l.back),
                          ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => _mark(null),
                          child: Text(l.skip),
                        ),
                      ],
                    ),
                  ],
          ),
        ),
      ),
    );
  }
}

/// The class being asked about: course, type, date, hours and room.
class _Session extends ConsumerWidget {
  const _Session({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider(id));
    if (session == null) return const SizedBox.shrink();
    final course = ref.watch(courseProvider(session.courseId));
    final numbers = ref.watch(
      userPrefsProvider.select((p) => p.value?.meetingNumbers ?? true),
    );
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final tone = CourseColors.of(context).tone(course?.colorKey ?? 'ocean');
    return Card(
      margin: EdgeInsets.zero,
      color: tone.container,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              course?.name ?? '',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: tone.onContainer,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              joinDetails([
                sessionTitle(session, l, numbers: numbers),
                fmt.weekdayDayMonth(session.date),
                fmt.timeRange(session.startMin, session.endMin),
                session.location,
              ]),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: tone.onContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({required this.status, required this.onPressed});

  final AttendanceStatus status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tone = StatusColors.of(context)[status];
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 56),
        backgroundColor: tone.container,
        foregroundColor: tone.onContainer,
      ),
      onPressed: onPressed,
      icon: Icon(status.icon),
      label: Text(status.action(l)),
    );
  }
}
