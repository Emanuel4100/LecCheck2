import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/adaptive.dart';
import '../../app/format.dart';
import '../../app/labels.dart';
import '../../app/notification_controller.dart';
import '../../app/providers.dart';
import '../../app/shortcuts.dart';
import '../../app/theme/colors.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/tab_app_bar.dart';
import '../../app/widgets/progress_ring.dart';
import '../../core/icons/lec_icons.dart';
import '../../core/notifications/notification_service.dart';
import '../../domain/attendance_stats.dart';
import '../../domain/occurrence.dart';
import '../../domain/schedule_types.dart';
import '../../l10n/gen/app_localizations.dart';
import '../session/session_actions.dart';
import '../session/session_tile.dart';
import '../sessions/all_sessions_page.dart';
import '../stats/class_record.dart';
import 'meeting_summary.dart';
import 'panopto_course_section.dart';
import 'requirement_chip.dart';

/// A course on its own page (phones, or opened directly).
class CoursePage extends ConsumerWidget {
  const CoursePage({super.key, required this.courseId});

  final String courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(courseProvider(courseId)) == null) return const Scaffold();
    return PageShortcuts(
      child: Scaffold(body: CourseDetailView(courseId: courseId)),
    );
  }
}

/// A course at a glance: attendance, the next class, what needs marking or
/// watching, then its schedule and details. Every class is on its own page
/// ("All classes"). [embedded]:
/// shown beside the course list (wide Courses tab) with a compact header
/// instead of a large app bar. Splits into two columns when it has room.
class CourseDetailView extends ConsumerWidget {
  const CourseDetailView({
    super.key,
    required this.courseId,
    this.embedded = false,
  });

  final String courseId;
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = ref.watch(courseProvider(courseId));
    if (course == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final fmt = Fmt.of(context);
    final theme = Theme.of(context);
    final tone = CourseColors.of(context).tone(course.colorKey);
    final summary = ref.watch(courseSummaryProvider(courseId));
    final index = ref.watch(occurrenceIndexProvider);
    final sessions = index.forCourse(courseId);
    final now = ref.watch(minuteClockProvider).value ?? DateTime.now();
    final toMark = AttendanceStats.needsMarking(sessions, now);
    final toWatch = AttendanceStats.catchUp(
      AttendanceStats.started(sessions, now),
    );
    void openClasses(ClassFilter? only) => context.push(
      Uri(
        path: '/courses/$courseId/classes',
        queryParameters: only == null ? null : {'only': only.name},
      ).toString(),
    );
    final meetings = ref.watch(
      semesterDataProvider.select(
        (d) => EqList(d.value?.meetingsOf(courseId) ?? const <MeetingRule>[]),
      ),
    );
    final semester = ref.watch(
      semesterDataProvider.select((d) => d.value?.semester),
    );
    final reminders = ref.watch(reminderSettingsProvider);

    final links = <NamedLink>[
      if (course.website.isNotEmpty)
        NamedLink(title: l.courseWebsite, url: course.website),
      ...course.links,
    ];

    final header = embedded
        ? SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      course.name,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: l.edit,
                    icon: const Icon(LecIcons.edit),
                    onPressed: () =>
                        context.push('/course-editor?id=$courseId'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        context.push('/course-editor?id=$courseId&oneTime=1'),
                    icon: const Icon(LecIcons.add),
                    label: Text(l.addOneTimeSession),
                  ),
                ],
              ),
            ),
          )
        : AppIdiom.isDesktop
        ? DesktopAppBar(
            title: course.name,
            actions: [
              IconButton(
                tooltip: l.addOneTimeSession,
                icon: const Icon(LecIcons.addDate),
                onPressed: () =>
                    context.push('/course-editor?id=$courseId&oneTime=1'),
              ),
              IconButton(
                tooltip: l.edit,
                icon: const Icon(LecIcons.edit),
                onPressed: () => context.push('/course-editor?id=$courseId'),
              ),
              const SizedBox(width: 4),
            ],
          )
        : SliverAppBar.large(
            title: Text(course.name),
            actions: [
              IconButton(
                tooltip: l.addOneTimeSession,
                icon: const Icon(LecIcons.addDate),
                onPressed: () =>
                    context.push('/course-editor?id=$courseId&oneTime=1'),
              ),
              IconButton(
                tooltip: l.edit,
                icon: const Icon(LecIcons.edit),
                onPressed: () => context.push('/course-editor?id=$courseId'),
              ),
              const SizedBox(width: 4),
            ],
          );

    final current = <Widget>[
      SliverToBoxAdapter(
        child: _AttendanceCard(
          courseId: courseId,
          sessions: sessions,
          now: now,
          accent: tone.accent,
          onNotMarked: () => openClasses(ClassFilter.toMark),
        ),
      ),
      if (summary.nextSessionId case final next?) ...[
        SliverToBoxAdapter(child: SectionHeader(title: l.nextClass)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SessionTile(
              key: ValueKey(next),
              sessionId: next,
              showDate: true,
              showCourse: false,
            ),
          ),
        ),
      ],
      _ClassList(
        title: l.needsMarking,
        sessions: toMark,
        quickActions: true,
        onShowAll: () => openClasses(ClassFilter.toMark),
      ),
      _ClassList(
        title: l.catchUp,
        sessions: toWatch,
        onShowAll: () => openClasses(ClassFilter.toWatch),
      ),
    ];
    final details = <Widget>[
      SliverToBoxAdapter(child: SectionHeader(title: l.meetingsSection)),
      SliverList.list(
        children: [
          for (final m in meetings.items)
            ListTile(
              leading: Icon(m.type.icon, color: tone.accent),
              title: Text(meetingTitle(m, l, fmt)),
              subtitle: Text(meetingDetails(m, semester, l, fmt)),
            ),
        ],
      ),
      if (course.contacts.isNotEmpty) ...[
        SliverToBoxAdapter(child: SectionHeader(title: l.contactsSection)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 8, 0),
            child: Column(
              children: [
                for (final contact in course.contacts)
                  _ContactLine(contact: contact),
              ],
            ),
          ),
        ),
      ],
      if ((course.contacts.isEmpty && course.lecturer.isNotEmpty) ||
          course.code.isNotEmpty ||
          links.isNotEmpty ||
          course.notes.isNotEmpty) ...[
        SliverToBoxAdapter(child: SectionHeader(title: l.courseNotes)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Synced from a version before contacts: just the name.
                if (course.contacts.isEmpty && course.lecturer.isNotEmpty)
                  _Line(icon: LecIcons.lecturer, text: course.lecturer),
                if (course.code.isNotEmpty)
                  _Line(icon: LecIcons.numbers, text: course.code),
                if (course.notes.isNotEmpty)
                  _Line(icon: LecIcons.notes, text: course.notes),
                if (links.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final link in links)
                        ActionChip(
                          avatar: const Icon(LecIcons.link, size: 18),
                          label: Text(
                            link.title.isEmpty ? link.url : link.title,
                          ),
                          onPressed: () => openUrl(link.url, context: context),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
      SliverToBoxAdapter(
        child: PanoptoCourseSection(course: course, meetings: meetings.items),
      ),
      if (reminders.any && NotificationService.supported)
        SliverToBoxAdapter(
          child: SwitchListTile.adaptive(
            secondary: const Icon(LecIcons.notifications),
            title: Text(l.courseReminders),
            subtitle: Text(l.courseRemindersSubtitle),
            value: !reminders.isMuted(courseId),
            onChanged: (on) => ref
                .read(reminderSettingsProvider.notifier)
                .setMuted(courseId, !on),
          ),
        ),
    ];
    final allClasses = SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
        child: OutlinedButton.icon(
          key: const ValueKey('all-classes'),
          onPressed: () => openClasses(null),
          icon: const Icon(LecIcons.search),
          label: Text(l.allClasses),
        ),
      ),
    );

    return CustomScrollView(
      slivers: [
        header,
        SliverLayoutBuilder(
          builder: (context, constraints) => constraints.crossAxisExtent >= 760
              ? SliverCrossAxisGroup(
                  slivers: [
                    SliverCrossAxisExpanded(
                      flex: 1,
                      sliver: SliverMainAxisGroup(
                        slivers: [...current, allClasses],
                      ),
                    ),
                    SliverCrossAxisExpanded(
                      flex: 1,
                      sliver: SliverMainAxisGroup(slivers: details),
                    ),
                  ],
                )
              : SliverMainAxisGroup(
                  slivers: [...current, ...details, allClasses],
                ),
        ),
      ],
    );
  }
}

/// The course's percentage, a square per class and its requirements.
class _AttendanceCard extends ConsumerWidget {
  const _AttendanceCard({
    required this.courseId,
    required this.sessions,
    required this.now,
    required this.accent,
    required this.onNotMarked,
  });

  final String courseId;
  final List<Occurrence> sessions;
  final DateTime now;
  final Color accent;
  final VoidCallback onNotMarked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final counts = StatusCounts.of(AttendanceStats.started(sessions, now));
    final attended = counts.attendedProgress;
    final withRecordings = counts.progress;
    final requirements = ref
        .watch(courseSummaryProvider(courseId))
        .requirements
        .items;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ProgressRing(
                    value: attended,
                    size: 80,
                    stroke: 9,
                    color: accent,
                    child: Text(
                      attended == null ? '–' : '${(attended * 100).round()}%',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.attendance, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(
                          counts.decided == 0
                              ? l.courseNothingMarked
                              : l.attendedOfTotal(
                                  counts.attended,
                                  counts.decided,
                                ),
                          style: theme.textTheme.bodyMedium,
                        ),
                        if (withRecordings != null && counts.caughtUp > 0)
                          Text(
                            l.withRecordingsOfTotal(
                              counts.present,
                              counts.decided,
                              (withRecordings * 100).round(),
                            ),
                            style: muted,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (requirements.isNotEmpty) ...[
                const SizedBox(height: 12),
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
              if (sessions.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final MapEntry(key: type, value: ofType)
                    in AttendanceStats.record(sessions).entries)
                  RecordRow(type: type, sessions: ofType, now: now),
                const SizedBox(height: 6),
                RecordLegend(
                  bar: AttendanceStats.semesterBar(sessions, now),
                  onNotMarked: onNotMarked,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The first few of [sessions], and a button to the rest of them. Nothing
/// when there are none.
class _ClassList extends StatelessWidget {
  const _ClassList({
    required this.title,
    required this.sessions,
    required this.onShowAll,
    this.quickActions = false,
  });

  /// The page stays short however many classes wait.
  static const shown = 3;

  final String title;
  final List<Occurrence> sessions;
  final VoidCallback onShowAll;
  final bool quickActions;

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final l = AppLocalizations.of(context);
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: title,
            trailing: sessions.length > shown
                ? TextButton(
                    onPressed: onShowAll,
                    child: Text(l.showAllCount(sessions.length)),
                  )
                : null,
          ),
          for (final (i, o) in sessions.take(shown).indexed)
            Padding(
              key: ValueKey(o.id),
              padding: EdgeInsets.fromLTRB(16, i == 0 ? 0 : 8, 16, 0),
              child: SessionTile(
                sessionId: o.id,
                showDate: true,
                showCourse: false,
                quickActions: quickActions,
              ),
            ),
        ],
      ),
    );
  }
}

/// Name and role, with buttons to email or copy the address.
class _ContactLine extends StatelessWidget {
  const _ContactLine({required this.contact});

  final CourseContact contact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final email = contact.email;
    final name = contact.name.isEmpty ? email : contact.name;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            LecIcons.lecturer,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: theme.textTheme.bodyMedium),
                SelectableText(
                  [
                    contact.role.label(l),
                    if (email.isNotEmpty && email != name) email,
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (email.isNotEmpty) ...[
            IconButton(
              tooltip: l.copyEmail,
              color: theme.colorScheme.onSurfaceVariant,
              icon: const Icon(LecIcons.copy, size: 18),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: email));
                messenger.showSnackBar(SnackBar(content: Text(l.emailCopied)));
              },
            ),
            IconButton(
              tooltip: l.sendEmail,
              color: theme.colorScheme.primary,
              icon: const Icon(LecIcons.email, size: 20),
              onPressed: () => openUrl('mailto:$email', context: context),
            ),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: SelectableText(text, style: theme.textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
