import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/labels.dart';
import '../../app/providers.dart';
import '../../app/theme/colors.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/progress_ring.dart';
import '../../app/widgets/tab_app_bar.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/attendance_stats.dart';
import '../../domain/occurrence.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/course_actions.dart';
import '../courses/requirement_chip.dart';
import '../onboarding/tips.dart';
import '../session/session_sheet.dart';
import '../session/session_tile.dart';

/// Stats is the semester's record: what happened in every class, with
/// attending and catching up (recordings, summaries) never mixed.
class _Stats {
  _Stats({
    required this.now,
    required this.overall,
    required this.bar,
    required this.courses,
    required this.catchUp,
  });

  final DateTime now;

  /// Started sessions: the percentages.
  final StatusCounts overall;

  /// The whole semester: the bar and its legend.
  final SemesterBar bar;

  /// In the Courses tab's order.
  final List<_CourseStats> courses;
  final List<Occurrence> catchUp;
}

class _CourseStats {
  _CourseStats(this.courseId, this.counts, this.record);

  final String courseId;

  /// Started sessions.
  final StatusCounts counts;
  final Map<SessionType, List<Occurrence>> record;
}

final _statsProvider = Provider<_Stats>((ref) {
  final index = ref.watch(occurrenceIndexProvider);
  final courses = ref.watch(coursesProvider).items;
  final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
  final started = AttendanceStats.started(index.all, now).toList();
  return _Stats(
    now: now,
    overall: StatusCounts.of(started),
    bar: AttendanceStats.semesterBar(index.all, now),
    courses: [
      for (final c in courses)
        if (index.forCourse(c.id) case final sessions when sessions.isNotEmpty)
          _CourseStats(
            c.id,
            StatusCounts.of(AttendanceStats.started(sessions, now)),
            AttendanceStats.record(sessions),
          ),
    ],
    catchUp: AttendanceStats.catchUp(started),
  );
});

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final stats = ref.watch(_statsProvider);
    final hasData = stats.overall.total > 0;
    final semester = [
      SliverToBoxAdapter(child: _SemesterCard(stats: stats)),
      // Only when there's something to catch up on.
      if (stats.catchUp.isNotEmpty) ...[
        SliverToBoxAdapter(child: SectionHeader(title: l.catchUp)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: stats.catchUp.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) =>
                SessionTile(sessionId: stats.catchUp[i].id, showDate: true),
          ),
        ),
      ],
    ];
    final coursesHeader = SliverToBoxAdapter(
      child: SectionHeader(title: l.byCourse),
    );
    final courses = SliverList.separated(
      itemCount: stats.courses.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) =>
          _CourseRecord(course: stats.courses[i], now: stats.now),
    );
    const bottom = SliverToBoxAdapter(child: SizedBox(height: 40));

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          TabAppBar(title: l.statsTitle),
          if (hasData)
            SliverCentered(
              maxWidth: 720,
              sliver: SliverToBoxAdapter(
                child: TipCard(
                  tip: Tip.stats,
                  text: l.tipStats,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                ),
              ),
            ),
          if (!hasData)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(icon: LecIcons.stats, title: l.noDataYet),
            )
          else if (WindowSize.of(context).isWide)
            // The semester and what to catch up on | every course's record.
            SliverCentered(
              maxWidth: 1400,
              sliver: SliverCrossAxisGroup(
                slivers: [
                  SliverCrossAxisExpanded(
                    flex: 2,
                    sliver: SliverMainAxisGroup(slivers: [...semester, bottom]),
                  ),
                  SliverCrossAxisExpanded(
                    flex: 3,
                    // Level with the semester card: no header.
                    sliver: SliverMainAxisGroup(slivers: [courses, bottom]),
                  ),
                ],
              ),
            )
          else
            SliverCentered(
              maxWidth: 720,
              sliver: SliverMainAxisGroup(
                slivers: [...semester, coursesHeader, courses, bottom],
              ),
            ),
        ],
      ),
    );
  }
}

/// How a session looks in the bar, the legend and a course's squares.
enum _Mark {
  attended,
  watched,
  summary,
  missed,
  skipped,
  canceled,
  notMarked,
  toCome;

  static _Mark of(Occurrence o, DateTime now) {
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

class _SemesterCard extends ConsumerWidget {
  const _SemesterCard({required this.stats});

  final _Stats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final calendar = ref.watch(calendarProvider);
    final week = calendar == null
        ? null
        : semesterWeekLabel(
            calendar,
            ref.watch(todayProvider),
            l,
            Fmt.of(context),
          );
    final overall = stats.overall;
    final attended = overall.attendedProgress;
    final withRecordings = overall.progress;
    final green = StatusColors.of(context)[AttendanceStatus.attended];
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      [l.statsThisSemester, ?week].join(' · '),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: l.attendanceHow,
                    icon: const Icon(LecIcons.info, size: 20),
                    onPressed: () => showChoiceDialog<void>(
                      context,
                      title: l.attendanceHow,
                      body: l.attendanceExplained,
                      choices: [DialogChoice(l.done, null, primary: true)],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Row(
                  children: [
                    ProgressRing(
                      value: attended,
                      size: 88,
                      stroke: 10,
                      color: green.accent,
                      child: Text(
                        attended == null ? '–' : '${(attended * 100).round()}%',
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.attendedOfTotal(
                              overall.attended,
                              overall.decided,
                            ),
                            style: theme.textTheme.titleMedium,
                          ),
                          if (withRecordings != null &&
                              overall.caughtUp > 0) ...[
                            const SizedBox(height: 2),
                            Text(
                              l.withRecordingsOfTotal(
                                overall.present,
                                overall.decided,
                                (withRecordings * 100).round(),
                              ),
                              style: muted,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: _Bar(bar: stats.bar),
              ),
              const SizedBox(height: 10),
              _Legend(bar: stats.bar),
            ],
          ),
        ),
      ),
    );
  }
}

/// Every counted class of the semester, in the legend's order.
class _Bar extends StatelessWidget {
  const _Bar({required this.bar});

  final SemesterBar bar;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 12,
        child: Row(
          children: [
            for (final m in _Mark.counted)
              if (m.countIn(bar) case final n when n > 0)
                Expanded(
                  flex: n,
                  child: Container(decoration: m.decoration(context)),
                ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.bar});

  final SemesterBar bar;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodySmall;
    return Wrap(
      spacing: 12,
      runSpacing: 2,
      children: [
        for (final m in _Mark.legend)
          if (m.countIn(bar) case final n when n > 0)
            _LegendItem(
              mark: m,
              text: '${m.label(l)} $n',
              style: style,
              // Not marked: Home's list to mark them.
              onTap: m == _Mark.notMarked ? () => context.go('/today') : null,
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

  final _Mark mark;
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

/// One course: a row of squares per type, its requirements and its numbers.
class _CourseRecord extends ConsumerWidget {
  const _CourseRecord({required this.course, required this.now});

  final _CourseStats course;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.watch(courseProvider(course.courseId));
    if (c == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tone = CourseColors.of(context).tone(c.colorKey);
    final requirements = ref
        .watch(courseSummaryProvider(c.id))
        .requirements
        .items;
    final counts = course.counts;
    final attended = counts.attendedProgress;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => openCourse(context, ref, c.id),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: tone.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Icon(
                      LecIcons.chevronEnd,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final MapEntry(key: type, value: sessions)
                      in course.record.entries)
                    _RecordRow(type: type, sessions: sessions, now: now),
                  if (requirements.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final r in requirements)
                          RequirementChip(progress: r, showType: true),
                      ],
                    ),
                    if (requirements.any((r) => r.recordingAbsences > 0))
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(l.recordingsDontCount, style: muted),
                      ),
                  ],
                  if (attended != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        [
                          l.courseAttendedLine(
                            (attended * 100).round(),
                            counts.attended,
                            counts.decided,
                          ),
                          if (counts.caughtUp > 0)
                            l.caughtUpCount(counts.caughtUp),
                        ].join(' · '),
                        style: muted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Lecture ■■■▒■□····": one square per class, in date order.
class _RecordRow extends ConsumerWidget {
  const _RecordRow({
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
    final marks = [for (final o in sessions) _Mark.of(o, now)];
    // One sentence for screen readers instead of a stop per square.
    final counts = <_Mark, int>{};
    for (final m in marks) {
      counts.update(m, (n) => n + 1, ifAbsent: () => 1);
    }
    final summary = [
      for (final m in _Mark.values)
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
                            _Mark.notMarked ||
                            _Mark.toCome => marks[i].label(l),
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

  final _Mark mark;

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
