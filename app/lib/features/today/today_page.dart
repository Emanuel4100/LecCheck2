import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/labels.dart';
import '../../app/providers.dart';
import '../../app/theme/colors.dart';
import '../../app/theme/motion.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/tab_app_bar.dart';
import '../../core/icons/lec_icons.dart';
import '../../domain/local_date.dart';
import '../../domain/occurrence.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../courses/course_actions.dart';
import '../session/session_actions.dart';
import '../settings/move_dialog.dart';
import '../settings/reminder_access.dart';
import '../settings/report_page.dart';
import '../settings/update_card.dart';
import '../session/session_menu.dart';
import '../session/session_sheet.dart';
import '../session/session_tile.dart';
import '../session/status_buttons.dart';
import '../onboarding/tips.dart';
import 'get_started_card.dart';
import 'past_classes_card.dart';
import 'sync_notice_card.dart';

class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final today = ref.watch(todayProvider);
    final hasCourses = ref.watch(
      coursesProvider.select((c) => c.items.isNotEmpty),
    );
    final loaded = ref.watch(semesterDataProvider.select((d) => d.hasValue));
    final allSessions = SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: OutlinedButton.icon(
          onPressed: () => context.push('/today/sessions'),
          icon: const Icon(LecIcons.search),
          label: Text(l.allSessions),
        ),
      ),
    );

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          TabAppBar(title: fmt.longDate(today)),
          if (!loaded)
            const SliverToBoxAdapter(child: SizedBox.shrink())
          else if (!hasCourses)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: LecIcons.courses,
                title: l.noCoursesYet,
                subtitle: l.addCourseFirst,
                action: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => addCourse(context),
                      icon: const Icon(LecIcons.add),
                      label: Text(l.addCourse),
                    ),
                    // Fills this semester instead of adding another.
                    OutlinedButton.icon(
                      onPressed: () => context.push(
                        Uri(
                          path: '/timetable-import',
                          queryParameters: {
                            'semester': ?ref.read(currentSemesterIdProvider),
                          },
                        ).toString(),
                      ),
                      icon: const Icon(LecIcons.chatbot),
                      label: Text(l.setupChoiceImport),
                    ),
                  ],
                ),
              ),
            )
          else if (WindowSize.of(context).isWide)
            // Two columns: what to do now | the schedule.
            SliverCentered(
              maxWidth: 1400,
              sliver: SliverCrossAxisGroup(
                slivers: [
                  SliverCrossAxisExpanded(
                    flex: 5,
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        ..._notices,
                        const SliverToBoxAdapter(child: _WeekProgress()),
                        const SliverToBoxAdapter(child: _NowNextCard()),
                        const _NeedsMarkingSection(),
                        allSessions,
                      ],
                    ),
                  ),
                  const SliverCrossAxisExpanded(
                    flex: 4,
                    sliver: SliverMainAxisGroup(
                      slivers: [
                        _TodayTimeline(),
                        _ComingUp(),
                        SliverToBoxAdapter(child: SizedBox(height: 32)),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            SliverCentered(
              maxWidth: 720,
              sliver: SliverMainAxisGroup(
                slivers: [
                  ..._notices,
                  const SliverToBoxAdapter(child: _WeekProgress()),
                  const SliverToBoxAdapter(child: _NowNextCard()),
                  const _NeedsMarkingSection(),
                  const _TodayTimeline(),
                  const _ComingUp(),
                  allSessions,
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// What needs attention, at the top of Today in both layouts (each is
/// empty when there's nothing to say).
const _notices = <Widget>[
  SliverToBoxAdapter(child: RemindersBlockedCard()),
  SliverToBoxAdapter(child: SyncNoticeCard()),
  SliverToBoxAdapter(child: UpdateCard(onToday: true)),
  SliverToBoxAdapter(child: MoveCard(onToday: true)),
  SliverToBoxAdapter(child: LastErrorCard()),
  SliverToBoxAdapter(child: PastClassesCard()),
  SliverToBoxAdapter(child: GetStartedCard()),
];

class _WeekProgress extends ConsumerWidget {
  const _WeekProgress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendar = ref.watch(calendarProvider);
    if (calendar == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final label = semesterWeekLabel(calendar, today, l, fmt);
    final progress = calendar.progressAt(today);
    final motion = AppMotion.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Side by side; a long label or name moves to its own line.
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  calendar.semester.name,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress),
            duration: motion.slow,
            curve: motion.spatialSlow,
            builder: (context, value, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: value, minHeight: 8),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hero card: the session in progress or the next one, with a countdown.
class _NowNextCard extends ConsumerWidget {
  const _NowNextCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(nowNextProvider);
    final session = id == null ? null : ref.watch(sessionProvider(id));
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final motion = AppMotion.of(context);

    return AnimatedSwitcher(
      duration: motion.medium,
      switchInCurve: motion.spatial,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.95, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: session == null
          ? Padding(
              key: const ValueKey('none'),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(
                        LecIcons.celebrate,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          l.noUpcoming,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : _HeroSession(key: ValueKey(session.id), session: session),
    );
  }
}

class _HeroSession extends ConsumerWidget {
  const _HeroSession({super.key, required this.session});

  final Occurrence session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final course = ref.watch(courseProvider(session.courseId));
    final meeting = ref.watch(meetingProvider(session.meetingId));
    final numbers = ref.watch(
      userPrefsProvider.select((p) => p.value?.meetingNumbers ?? true),
    );
    final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
    final today = ref.watch(todayProvider);
    final tone = CourseColors.of(context).tone(course?.colorKey ?? 'ocean');
    final inProgress = session.isInProgress(now);
    final countdown = inProgress
        ? l.endsIn(formatCountdown(session.end.difference(now), l))
        : l.startsIn(formatCountdown(session.start.difference(now), l));
    final link = classLink(meeting, course);
    final recording = (session.recordingUrl?.trim().isEmpty ?? true)
        ? null
        : session.recordingUrl!.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Card(
        color: tone.container,
        child: InkWell(
          onTap: () => showSessionSheet(context, session.id),
          onSecondaryTapUp: (d) =>
              showSessionMenu(context, ref, session, d.globalPosition),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: tone.accent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        inProgress ? l.nowLabel : l.nextLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.brightness == Brightness.dark
                              ? Colors.black
                              : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        countdown,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: tone.onContainer,
                        ),
                      ),
                    ),
                    Icon(session.type.icon, color: tone.onContainer),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  course?.name ?? '',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tone.onContainer,
                  ),
                ),
                if (session.subject.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    session.subject,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tone.onContainer,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  joinDetails([
                    sessionTitle(session, l, numbers: numbers),
                    if (session.date != today)
                      fmt.relativeDay(session.date, today, l),
                    fmt.timeRange(session.startMin, session.endMin),
                    session.location,
                  ]),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: tone.onContainer,
                  ),
                ),
                if (inProgress || link != null || recording != null) ...[
                  const SizedBox(height: 12),
                  if (inProgress)
                    MarkButton(
                      selected: session.explicitStatus,
                      background: tone.onContainer.withValues(alpha: 0.08),
                      foreground: tone.onContainer,
                      onSelected: (s) => markSession(context, ref, session, s),
                      onClear: () =>
                          ref.read(repositoryProvider).setStatus(session, null),
                    ),
                  if (link != null || recording != null)
                    Padding(
                      padding: EdgeInsets.only(top: inProgress ? 8 : 0),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (link != null)
                            FilledButton.tonalIcon(
                              onPressed: () => openUrl(link, context: context),
                              icon: const Icon(LecIcons.openLink),
                              label: Text(l.openLink),
                            ),
                          if (recording != null)
                            FilledButton.tonalIcon(
                              onPressed: () =>
                                  openUrl(recording, context: context),
                              icon: const Icon(LecIcons.recording),
                              label: Text(l.recordingLink),
                            ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NeedsMarkingSection extends ConsumerStatefulWidget {
  const _NeedsMarkingSection();

  @override
  ConsumerState<_NeedsMarkingSection> createState() =>
      _NeedsMarkingSectionState();
}

class _NeedsMarkingSectionState extends ConsumerState<_NeedsMarkingSection> {
  /// Tiles swiped away but not yet confirmed by the database.
  final _hidden = <String>{};

  /// The course whose classes are shown (null: every course).
  String? _course;

  /// After a yes, marks [sessions] attended ("Mark all attended" marks only
  /// what's shown: one course's classes, or every course's).
  Future<void> _markAll(List<Occurrence> sessions, CourseInfo? course) async {
    final l = AppLocalizations.of(context);
    final ok = await confirmDialog(
      context,
      title: l.markAllConfirmTitle(sessions.length),
      body: course == null
          ? l.markAllConfirmBody
          : l.markAllConfirmCourseBody(course.name),
      confirmLabel: l.markAllAttended,
    );
    if (!ok || !mounted) return;
    await markSessions(context, ref, sessions, AttendanceStatus.attended);
  }

  Future<void> _swiped(Occurrence session, AttendanceStatus status) async {
    setState(() => _hidden.add(session.id));
    final marked = await markSession(
      context,
      ref,
      session,
      status,
      onUndo: () => setState(() => _hidden.remove(session.id)),
    );
    if (!marked && mounted) setState(() => _hidden.remove(session.id));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(needsMarkingProvider, (_, next) {
      final stale = _hidden.where((id) => !next.items.contains(id)).toList();
      if (stale.isNotEmpty) setState(() => _hidden.removeAll(stale));
    });
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // The class in progress is marked from the Now card above.
    final now = ref.watch(nowNextProvider);
    final pending = ref.watch(needsMarkingProvider).items;
    final all = [
      for (final id in pending)
        if (!_hidden.contains(id) && id != now) id,
    ];
    // Not "all caught up" right under a class still to mark.
    if (all.isEmpty && pending.contains(now)) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    // A chip per course with classes waiting, in the courses' order, when
    // there are two or more; a chosen course that has none left goes back
    // to all of them.
    final index = ref.watch(occurrenceIndexProvider);
    String? courseOf(String id) => index.byId[id]?.courseId;
    final waiting = {for (final id in all) ?courseOf(id)};
    final courses = [
      for (final c in ref.watch(coursesProvider).items)
        if (waiting.contains(c.id)) c,
    ];
    final course = courses.length < 2
        ? null
        : courses.where((c) => c.id == _course).firstOrNull;
    final ids = course == null
        ? all
        : [
            for (final id in all)
              if (courseOf(id) == course.id) id,
          ];
    final hintKey = AppIdiom.isDesktop ? rightClickHintKey : swipeHintKey;
    // The tip says it, under the first class, until Got it.
    final tip = ref.watch(tipsProvider.select((t) => t.contains(Tip.today)));
    final showHint =
        !tip && ref.read(sharedPrefsProvider).getBool(hintKey) != true;

    if (ids.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Card(
            color: StatusColors.of(
              context,
            )[AttendanceStatus.attended].container,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              leading: Icon(
                LecIcons.doneAll,
                color: StatusColors.of(
                  context,
                )[AttendanceStatus.attended].accent,
              ),
              title: Text(l.allCaughtUp),
              subtitle: Text(l.allCaughtUpSubtitle),
            ),
          ),
        ),
      );
    }

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: SectionHeader(
            title: l.needsMarking,
            subtitle: l.needsMarkingCount(ids.length),
            trailing: ids.length > 1
                ? TextButton.icon(
                    onPressed: () => _markAll([
                      for (final id in ids) ?index.byId[id],
                    ], course),
                    icon: const Icon(LecIcons.doneAll),
                    label: Text(l.markAllAttended),
                  )
                : null,
          ),
        ),
        if (courses.length > 1)
          SliverToBoxAdapter(
            // Lines rather than a sideways row: every course stays in
            // sight, and a mouse can't scroll a row sideways.
            child: Padding(
              key: const ValueKey('needs-marking-courses'),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final c in [null, ...courses])
                    _CourseChip(
                      label: c == null
                          ? l.allCourses
                          : c.shortName.isNotEmpty
                          ? c.shortName
                          : c.name,
                      fullName: c?.name,
                      selected: c?.id == course?.id,
                      onSelected: () => setState(() => _course = c?.id),
                    ),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: ids.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final tile = SessionTile(
                sessionId: ids[i],
                showDate: true,
                quickActions: true,
                onSwipeMarked: _swiped,
              );
              return AppearIn(
                key: ValueKey(ids[i]),
                index: i,
                child: i > 0 || !tip
                    ? tile
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          tile,
                          TipCard(
                            tip: Tip.today,
                            text: AppIdiom.isDesktop
                                ? l.tipTodayDesktop
                                : l.tipToday,
                            picture: AppIdiom.isDesktop
                                ? null
                                : const SwipeDemo(),
                            pointsUp: true,
                            margin: const EdgeInsets.only(top: 6, bottom: 4),
                          ),
                        ],
                      ),
              );
            },
          ),
        ),
        if (showHint)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 0),
              child: Text(
                AppIdiom.isDesktop ? l.rightClickHint : l.swipeHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// One course's button above Needs marking. A long name ends with "…" so
/// the buttons fit; the whole name is then the tooltip (hover or
/// long-press).
class _CourseChip extends StatelessWidget {
  const _CourseChip({
    required this.label,
    required this.fullName,
    required this.selected,
    required this.onSelected,
  });

  static const maxLabelWidth = 180.0;

  final String label;

  /// The course's name, or null for "All courses".
  final String? fullName;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chip = ChoiceChip(
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxLabelWidth),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      showCheckmark: false,
      selected: selected,
      onSelected: (_) => onSelected(),
    );
    final name = fullName;
    if (name == null) return chip;
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: theme.chipTheme.labelStyle ?? theme.textTheme.labelLarge,
      ),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final cut = painter.width > maxLabelWidth;
    painter.dispose();
    return name != label || cut ? Tooltip(message: name, child: chip) : chip;
  }
}

class _TodayTimeline extends ConsumerWidget {
  const _TodayTimeline();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final today = ref.watch(todayProvider);
    final all = ref.watch(dayIdsProvider(today)).items;
    final nowNext = ref.watch(nowNextProvider);
    if (all.isEmpty) {
      return SliverToBoxAdapter(
        child: SectionHeader(
          title: l.todaySchedule,
          subtitle: l.noClassesToday,
        ),
      );
    }
    // The session in the big card isn't listed a second time.
    final ids = [
      for (final id in all)
        if (id != nowNext) id,
    ];
    if (ids.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: SectionHeader(title: l.todaySchedule)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: ids.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) => SessionTile(sessionId: ids[i]),
          ),
        ),
      ],
    );
  }
}

class _ComingUp extends ConsumerWidget {
  const _ComingUp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final today = ref.watch(todayProvider);
    final days = <(LocalDate, List<String>)>[];
    for (var i = 1; i <= 6; i++) {
      final day = today.addDays(i);
      final ids = ref.watch(dayIdsProvider(day)).items;
      if (ids.isNotEmpty) days.add((day, ids));
    }
    if (days.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: SectionHeader(title: l.comingUp)),
        for (final (day, ids) in days)
          SliverMainAxisGroup(
            slivers: [
              PinnedHeaderSliver(
                child: Container(
                  color: theme.colorScheme.surface,
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
                  child: Text(
                    fmt.relativeDay(day, today, l),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: ids.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => SessionTile(sessionId: ids[i]),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
