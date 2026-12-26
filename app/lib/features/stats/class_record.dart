import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/format.dart';
import '../../app/labels.dart';
import '../../app/providers.dart';
import '../../app/theme/colors.dart';
import '../../domain/attendance_stats.dart';
import '../../domain/occurrence.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../session/session_sheet.dart';

/// How a session looks in the bar, the legend and a course's squares.
enum ClassMark {
  attended,
  watched,
  summary,
  missed,
  skipped,
  canceled,
  notMarked,
  toCome;

  static ClassMark of(Occurrence o, DateTime now) {
    if (o.isCanceled) return canceled;
    return switch (o.status) {
      AttendanceStatus.attended => attended,
      AttendanceStatus.watched => watched,
      AttendanceStatus.summary => summary,
      AttendanceStatus.missed => missed,
      AttendanceStatus.skipped => skipped,
      AttendanceStatus.canceled => canceled,
      AttendanceStatus.pending => o.hasStarted(now) ? notMarked : toCome,
    };
  }

  /// In the bar (canceled sessions aren't counted there).
  static const counted = [
    attended,
    watched,
    summary,
    missed,
    skipped,
    notMarked,
    toCome,
  ];

  /// In the legend, which also explains the canceled squares.
  static const legend = [...counted, canceled];

  int countIn(SemesterBar bar) => switch (this) {
    attended => bar.marked[AttendanceStatus.attended],
    watched => bar.marked[AttendanceStatus.watched],
    summary => bar.marked[AttendanceStatus.summary],
    missed => bar.marked[AttendanceStatus.missed],
    skipped => bar.marked[AttendanceStatus.skipped],
    canceled => bar.canceled,
    notMarked => bar.notMarked,
    toCome => bar.toCome,
  };

  String label(AppLocalizations l) => switch (this) {
    attended => l.statusAttended,
    watched => l.statusWatched,
    summary => l.statusSummary,
    missed => l.statusMissed,
    skipped => l.statusSkipped,
    canceled => l.statusCanceled,
    notMarked => l.statsNotMarked,
    toCome => l.statsToCome,
  };

  /// A filled box, or an outlined one for sessions waiting to be marked.
  BoxDecoration decoration(BuildContext context, {double radius = 3}) {
    final colors = StatusColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final shape = BorderRadius.circular(radius);
    return switch (this) {
      notMarked => BoxDecoration(
        borderRadius: shape,
        border: Border.all(color: scheme.outline, width: 1.5),
      ),
      toCome => BoxDecoration(
        borderRadius: shape,
        color: scheme.surfaceContainerHighest,
      ),
      // Faint, so it reads as "didn't happen" next to to-come squares in
      // both themes (the container tone is too close to them in dark).
      canceled => BoxDecoration(
        borderRadius: shape,
        color: colors[AttendanceStatus.canceled].accent.withValues(alpha: 0.4),
      ),
      _ => BoxDecoration(
        borderRadius: shape,
        color: colors[AttendanceStatus.values.byName(name)].accent,
      ),
    };
  }
}

/// What each square's color means, with how many there are.
class RecordLegend extends StatelessWidget {
  const RecordLegend({super.key, required this.bar, this.onNotMarked});

  final SemesterBar bar;

  /// Opens the list of classes waiting to be marked.
  final VoidCallback? onNotMarked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodySmall;
    return Wrap(
      spacing: 12,
      runSpacing: 2,
      children: [
        for (final m in ClassMark.legend)
          if (m.countIn(bar) case final n when n > 0)
            _LegendItem(
              mark: m,
              text: '${m.label(l)} $n',
              style: style,
              onTap: m == ClassMark.notMarked ? onNotMarked : null,
            ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.mark,
    required this.text,
    required this.style,
    this.onTap,
  });

  final ClassMark mark;
  final String text;
  final TextStyle? style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final item = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: mark.decoration(context),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: onTap == null
                ? style
                : style?.copyWith(decoration: TextDecoration.underline),
          ),
        ],
      ),
    );
    return onTap == null ? item : InkWell(onTap: onTap, child: item);
  }
}

/// "Lecture ■■■▒■□····": one square per class, in date order.
class RecordRow extends ConsumerWidget {
  const RecordRow({
    super.key,
    required this.type,
    required this.sessions,
    required this.now,
  });

  final SessionType type;
  final List<Occurrence> sessions;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final numbers = ref.watch(
      userPrefsProvider.select((p) => p.value?.meetingNumbers ?? true),
    );
    final marks = [for (final o in sessions) ClassMark.of(o, now)];
    // One sentence for screen readers instead of a stop per square.
    final counts = <ClassMark, int>{};
    for (final m in marks) {
      counts.update(m, (n) => n + 1, ifAbsent: () => 1);
    }
    final summary = [
      for (final m in ClassMark.values)
        if (counts[m] case final n?) '${m.label(l)} $n',
    ].join(', ');
    return Semantics(
      container: true,
      label: '${type.label(l)}: $summary',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 76,
                child: Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    type.label(l),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Wrap(
                  children: [
                    for (final (i, o) in sessions.indexed)
                      _RecordSquare(
                        mark: marks[i],
                        excluded: o.excluded,
                        tooltip: [
                          sessionTitle(o, l, numbers: numbers),
                          fmt.weekdayDayMonth(o.date),
                          switch (marks[i]) {
                            ClassMark.notMarked ||
                            ClassMark.toCome => marks[i].label(l),
                            _ => statusLabel(o, l),
                          },
                          if (o.excluded) l.notCountedLabel,
                        ].join(' · '),
                        onTap: () => showSessionSheet(context, o.id),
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

class _RecordSquare extends StatelessWidget {
  const _RecordSquare({
    required this.mark,
    required this.excluded,
    required this.tooltip,
    required this.onTap,
  });

  /// Drawn size; the tap target adds 2 px on every side.
  static const size = 14.0;

  final ClassMark mark;

  /// Doesn't count toward attendance: drawn faint.
  final bool excluded;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Opacity(
              opacity: excluded ? 0.35 : 1,
              child: Container(
                width: size,
                height: size,
                decoration: mark.decoration(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
