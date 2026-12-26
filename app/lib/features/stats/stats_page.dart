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
import '../session/session_tile.dart';
import 'class_record.dart';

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
              RecordLegend(
                bar: stats.bar,
                // Home's list to mark them.
                onNotMarked: () => context.go('/today'),
              ),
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
            for (final m in ClassMark.counted)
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
                    RecordRow(type: type, sessions: sessions, now: now),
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
